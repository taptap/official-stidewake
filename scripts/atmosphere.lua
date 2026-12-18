-- Time of day, weather and all global lighting: Zone (deferred effects, fog,
-- volumetric fog, IBL), sun/moon light, procedural sky, rain particles,
-- wet-surface GBuffer post-process, sea mist and lightning.
local Parts = require("parts")
local World = {}
function World.Volumetric(light,k,shadow)
    light.affectVolumetricFog=true
    light.volumetricFogIntensity=k
    light.volumetricFogShadows=shadow
end

local Atmos = {}

local lerp, lerpC, ss = Parts.Lerp, Parts.LerpColor, Parts.Smoothstep

Atmos.tod = 16.5          -- hours
Atmos.dayLength = 240.0   -- real seconds per in-game day
Atmos.timeRunning = true
Atmos.weather = 0.0       -- 0 clear .. 1 storm (smoothed)
Atmos.weatherTarget = 0.0
Atmos.autoWeather = true
Atmos.wet = 0.0
Atmos.state = {}

local zone, zoneNode, celestial, celestialNode, flashLight, flashNode
---@type Vector3|nil
local shadowDir
---@type Texture2D, Texture
local surfaceVignette, diveVignette
local seaLens, portraitLens = .50, .67
local lensStrength = seaLens
local lensWidth, lensHeight = 0, 0
local lensWeight = 16^2 / (16^2 + 9^2)
local hdrLens, lensActive = false, false
local lensAbove
local skyMaterial, wetMaterial, wetHandle = nil, nil, 0
local skyCapture
local rainNode, rainInstance, rainMaterial
local mist
local envCube = ""
local weatherTimer = 50.0
local lightningTimer = 6.0
local flashT, flashLevel = 99.0, 0.0
local clock = 0.0

-- Sky palettes
local ZEN_DAY, HOR_DAY = Color(.007,.089,.256), Color(.265,.564,.753)
local ZEN_SET, HOR_SET = Color(.023,.054,.186), Color(.94,.358,.116)
local ZEN_NIGHT, HOR_NIGHT = Color(0.012, 0.036, 0.102), Color(0.041, 0.18, 0.26)

local function resetLens()
    lensWidth, lensHeight, lensWeight = 0, 0, -1.0
end

local function createZone(scene)
    -- Baseline from the Daytime light group: it carries the ambient SH, which has no
    -- Lua setter. Its sun is removed; the celestial light below replaces it.
    zoneNode = scene:CreateChild("LightGroup")
    zoneNode:LoadXML(cache:GetResource("XMLFile", "LightGroup/Daytime.xml"):GetRoot())
    local presetSun = zoneNode:GetChild("Directional Light", true)
    if presetSun then presetSun:Remove() end
    zone = zoneNode:GetComponent("Zone")
    zone.boundingBox = BoundingBox(-100000, 100000)

    -- Distance and height fog (colour and range are animated every frame).
    zone.fogColor = HOR_DAY
    zone.depthFogEnable = true
    zone.depthFogDensity = 1.0
    zone.depthFogStart = 250
    zone.depthFogEnd = 1400
    zone.heightFogEnable = true
    zone.heightFogDensity = .0012
    zone.heightFogFalloff = .092
    zone.heightFogHeight = 3

    -- Image-based lighting comes from the sky itself: SkyLightCapture renders Sky.shader into a
    -- prefiltered cube plus diffuse SH and hands both to this Zone, recapturing whenever the sky's
    -- parameters change. The prebaked cube below only lights the first frames (and devices that
    -- cannot capture, where it is swapped per time of day instead).
    zone.envSpecTexture = cache:GetResource("TextureCube", "Cube/Day/DaySpecularHDR.dds")
    skyCapture = zoneNode:CreateComponent("SkyLightCapture")
    -- Publish a complete sky at a time. A sliced capture can outlive a shot cut.
    skyCapture.timeSliced = false
    skyCapture.minCaptureInterval = .10
    zone.envCubeAngle = 0
    zone.envCubeFollowAngle = 0     -- the preset adds its own rotation on top of envCubeAngle
    zone.envTextureDiffIntensity = 0.3
    zone.envTextureSpecIntensity = 0.3

    -- Froxel volumetric fog: thin media reaching high enough for the lighthouse beams.
    zone.volumetricFogEnabled = true
    zone.volumetricFogDensity = 0.004
    zone.volumetricFogHeight = 0
    zone.volumetricFogHeightFalloff = .034
    zone.volumetricFogViewDistance = 425
    zone.volumetricFogPhaseG = .46
    zone.volumetricFogScatteringColor = Color(1, 1, 1)
    zone.volumetricFogAbsorptionIntensity = 0
    zone.volumetricFogStartDistance = 0
    zone.volumetricFogMaxOpacity = 1
    zone.skyLightVolumetricScatteringIntensity = 0.6

    -- Fixed exposure: brightness is driven by the script, so no adaptation "breathing".
    zone.autoExposureEnabled = true
    zone.autoExposurePlusEnabled = true
    zone.autoExposureMinBrightness = 1
    zone.autoExposureMaxBrightness = 1
    zone.autoExposureBias = .23
    zone.autoExposureForceTarget = true

    -- Deferred screen-space stack: SSR + SSGI + GTAO + UE bloom + ACES + motion blur.
    zone:SetSSREnabled(true)
    zone:SetSSRUsePrevFrameColor(true)
    zone:SetSSGIEnabled(true)
    zone:SetSSGIQuality(2)
    zone:SetSSGIIntensity(1.0)
    zone:SetSSAORadius(0.8)
    zone:SetSSAOIntensity(1.6)
    zone:SetTonemapMode(TONEMAP_MODE_ACES)
    zone:SetBloomMode(BLOOM_MODE_MULTISCALE)
    zone:SetBloomMultiScaleIntensity(0.34)
    zone:SetBloomMultiScaleThreshold(1.2)
    diveVignette = zone:GetVignetteTexture()
    surfaceVignette = cache:GetResource("Texture2D", "Surface/Falloff.png")
    -- A texture-quality change or device reset can reload the packaged plate.
    SubscribeToEvent(surfaceVignette, "ReloadFinished", resetLens)
    SubscribeToEvent("DeviceReset", resetLens)
    zone:SetMotionBlurEnabled(true)
    zone:SetMotionBlurAmount(0.18)

    wetMaterial = Material:new()
    if wetMaterial:SetSurfaceShader("Shaders/BLGL/Wetness.shader") then
        wetHandle = zone:AddGBufferPostProcess(wetMaterial)
        zone:SetGBufferPostProcessEnabled(wetHandle, true)
    else
        print("[Tidewake] Wetness.shader failed to load")
        wetMaterial = nil
    end
end

-- The packaged plate is the 16:9 sea lens. Fit the cos^4 curve to the
-- physical diagonal on a lens or aspect change, not on every frame.
local function fitLens(width, height)
    if width == lensWidth and height == lensHeight then return end
    lensWidth, lensHeight = width, height
    if width <= 0 or height <= 0 then return end
    local weight = width^2 / (width^2 + height^2)
    if math.abs(weight - lensWeight) < 1/512 then return end
    local slope = 2*lensStrength^2
    local image = Image()
    local w, h = surfaceVignette.width, surfaceVignette.height
    image:SetSize(w, h, 3)
    for y = 0, h-1 do
        local dy = ((2*y+1)/h-1)^2 * (1-weight)
        for x = 0, w-1 do
            local r2 = ((2*x+1)/w-1)^2 * weight + dy
            local gain = (1 + slope*r2)^-2
            image:SetPixelInt(x, y, math.floor(255*gain+.5) * 0x010101)
        end
    end
    if surfaceVignette:SetData(image) then lensWeight = weight end
end

-- The portrait stage can open or close after the world's last tick on a cut.
function Atmos.SetPortraitLens(enabled)
    local strength = enabled and portraitLens or seaLens
    if lensStrength == strength then return end
    lensStrength = strength
    resetLens()
    fitLens(graphics.width, graphics.height)
end

-- Apply the same multiplier to both HDR inputs before the bloom combine.
---@param viewport Viewport
function Atmos.ConfigureLens(viewport)
    hdrLens, lensActive, lensAbove = false, false, nil
    if GetPlatform() ~= "Windows" or graphics:GetApiName() ~= "D3D11"
        or not renderer:GetHDRRendering() then return end
    local path = viewport:GetRenderPath()
    local deferred = false
    for i = 0, path:GetNumCommands()-1 do
        local cmd = path:GetCommand(i)
        if cmd.pass == "deferred" and cmd.enabled then deferred = true end
        if deferred and cmd.enabled and cmd.tag == "BloomHDRMultiScale" and cmd.metadata == "combine"
            and cmd:GetTextureName(TU_DIFFUSE) == "viewport"
            and cmd:GetTextureName(TU_NORMAL) == "BloomMultiScaleDown2" then
            local xml = cache:GetResource("XMLFile", "Surface/LensPass.xml")
            local pass = RenderPathCommand()
            pass:Load(xml:GetRoot():GetChild("command"))
            local copy = path:Clone()
            copy:InsertCommand(i, pass)
            pass:SetOutputName(0, "BloomMultiScaleDown2")
            copy:InsertCommand(i, pass)
            viewport:SetRenderPath(copy)
            hdrLens = true
            return
        end
    end
end

local function updateLens(above)
    if above then fitLens(graphics.width, graphics.height) end
    local hdr = above and hdrLens and renderer:GetMaterialQuality() >= QUALITY_HIGH
        and renderer:GetTextureQuality() >= QUALITY_HIGH
        and renderer:GetHDRRendering() and zone:GetBloomMode() == BLOOM_MODE_MULTISCALE
    if lensAbove == above and hdr == lensActive then return end
    if hdrLens then renderer:GetViewport(0):GetRenderPath():SetEnabled("Lens falloff", hdr) end
    lensActive, lensAbove = hdr, above
    -- Mobile, Web and lower quality profiles use the existing final combine.
    zone:SetVignetteEnabled(not hdr)
    zone:SetVignetteTexture(above and surfaceVignette or diveVignette)
    zone:SetVignetteIntensity(above and 1 or .24)
end

local function createLights(scene)
    celestialNode = scene:CreateChild("Celestial")
    celestial = celestialNode:CreateComponent("Light")
    celestial.lightType = LIGHT_DIRECTIONAL
    celestial.castShadows = true
    celestial.temporalShadows=true
    celestial.shadowCascade = CascadeParameters(18.0, 64.0, 180.0, 490.0, 0.8)
    celestial.shadowBias = BiasParameters(0.00025, 0.5)
    World.Volumetric(celestial, 2.0, true)

    flashNode = scene:CreateChild("Lightning")
    flashLight = flashNode:CreateComponent("Light")
    flashLight.lightType = LIGHT_DIRECTIONAL
    flashLight.color = Color(0.75, 0.82, 1.0)
    flashLight.brightness = 0
    flashLight.castShadows = false
    World.Volumetric(flashLight, 1.0, false)
end

local function createSky(scene)
    local node = scene:CreateChild("Sky")
    Parts.LoadHarbour(node,"Sky",{"Sky"})
    node:SetScale(500)
    local sky = node:GetComponent("Skybox")
    skyMaterial = assert(sky:GetMaterial(0))
    Atmos.dome=sky
    local air=scene:CreateChild("Rayleigh"):CreateComponent("SkyAtmosphere")
    air.enabled=false;air.sunLight=celestial;Atmos.air=air
    local layer=scene:CreateChild("Cumulus"):CreateComponent("VolumetricCloud")
    layer.enabled=false;layer.layerBottomAltitude=1500;layer.layerHeight=3000
    layer.windVelocity=Vector2(12,4);layer.cloudShadowEnabled=true
    layer.cloudGlobalCoverage=.64;layer.tracingMaxDistance=30000
    Atmos.layer=layer;Atmos.capture=skyCapture;Atmos.sunLamp=celestial
end

local function createRain(scene)
    local rainSystem = cache:GetResource("CascadeParticleSystem", "Effects/Rain/Rain.effect")
    rainMaterial = cache:GetResource("Material", "Effects/Rain/Rain.material")
    if not rainSystem or not rainMaterial then
        print("[Tidewake] Rain resources failed to load")
        return
    end
    rainInstance = CascadeParticle.SpawnEmitterAtLocation(scene, rainSystem, Vector3.ZERO, Quaternion(), Vector3.ONE)
    if not rainInstance then
        print("[Tidewake] Rain instance failed to spawn")
        return
    end
    rainNode = rainInstance:GetNode()
end

local function createMist(scene)
    local node = scene:CreateChild("SeaMist")
    node.position = Vector3(0, 0.5, 0)
    node.scale = Vector3(320, 10, 320)
    mist = node:CreateComponent("LocalFogVolume")
    mist.albedo = Color(0.9, 0.93, 1.0)
    mist.radialExtinction = 0.0
    mist.heightExtinction = 0.0
    mist.heightFalloff = 4.0
    mist.radialFalloff = 0.6
end

function Atmos.Create(scene)
    shadowDir=nil
    createZone(scene)
    createLights(scene)
    createSky(scene)
    createRain(scene)
    createMist(scene)
    Atmos.zone=zone
end

function Atmos.physical(active,clouds)
    local hasCloud=active and clouds
    if Atmos.air.enabled==active and Atmos.layer.enabled==hasCloud then return end
    Atmos.dome.enabled=not active;Atmos.air.enabled=active;Atmos.layer.enabled=hasCloud
    skyCapture.captureSource=active and SKY_CAPTURE_ATMOSPHERE or SKY_CAPTURE_SKYBOX
    skyCapture.includeClouds=hasCloud
    if skyCapture.supported then skyCapture:RequestCapture() end
end
local function sunDirection(tod)
    local a = (tod - 6.0) / 12.0 * math.pi
    local tilt = math.rad(32)
    local d = Vector3(-math.cos(a)*0.255, math.sin(a)*math.cos(tilt), -math.cos(a)*0.967)
    return d:Normalized()
end

local function setEnvCube(name)
    if envCube == name then return end
    envCube = name
    zone.envSpecTexture = cache:GetResource("TextureCube", name)
end

function Atmos.strike()
    lightningTimer=0
end
local function updateLightning(dt, w)
    flashT = flashT + dt
    lightningTimer = lightningTimer - dt
    if w > 0.68 and lightningTimer <= 0 then
        flashT = 0
        lightningTimer = 5 + math.random() * 9
        local a = math.random() * math.pi * 2
        flashNode.direction = Vector3(math.cos(a), -0.8, math.sin(a))
    end
    -- Double-strike envelope over ~0.45 s.
    local f = 0
    if flashT < 0.45 then
        f = math.exp(-flashT * 18) + 0.8 * math.exp(-math.abs(flashT - 0.22) * 30)
        if math.random() < 0.25 then f = f * 0.5 end
    end
    flashLevel = f
end

--- Advance time and weather and apply everything to the scene.
function Atmos.Update(dt, camPos)
    updateLens(camPos.y >= 0)
    clock = clock + dt
    if Atmos.timeRunning then
        Atmos.tod = (Atmos.tod + dt * 24.0 / Atmos.dayLength) % 24.0
    end
    if Atmos.autoWeather then
        weatherTimer = weatherTimer - dt
        if weatherTimer <= 0 then
            Atmos.weatherTarget = (Atmos.weatherTarget > 0.5) and 0.0 or 1.0
            weatherTimer = (Atmos.weatherTarget > 0.5) and (35 + math.random() * 25) or (55 + math.random() * 35)
        end
    end
    local rate = dt / 10.0
    Atmos.weather = Atmos.weather + math.max(-rate, math.min(rate, Atmos.weatherTarget - Atmos.weather))
    local w = ss(0, 1, Atmos.weather)
    if w > Atmos.wet then
        Atmos.wet = math.min(w, Atmos.wet + dt * 0.08)
    else
        Atmos.wet = math.max(w, Atmos.wet - dt * 0.02)
    end
    updateLightning(dt, w)

    local sun = sunDirection(Atmos.tod)
    local moon = (sun * -1 + Vector3(0.25, 0.15, 0.3)):Normalized()
    local h = sun.y
    local dayMix = ss(-0.06, 0.30, h)
    local golden = math.exp(-((h - 0.04) / 0.13) ^ 2)
    local nightMix = 1 - ss(-0.20, -0.02, h)

    -- Sky gradient, blended towards overcast grey by the weather.
    local zen = lerpC(ZEN_NIGHT, ZEN_DAY, dayMix)
    zen = lerpC(zen, ZEN_SET, golden * 0.45)
    local hor = lerpC(HOR_NIGHT, HOR_DAY, dayMix)
    hor = lerpC(hor, HOR_SET, golden * 0.5)
    local grey = 0.015 + 0.42 * dayMix + 0.05 * golden
    zen = lerpC(zen, Color(0.50 * grey, 0.54 * grey, 0.60 * grey), w * 0.92)
    hor = lerpC(hor, Color(0.66 * grey, 0.70 * grey, 0.75 * grey), w * 0.92)

    local sunCol = lerpC(Color(1.0, .355, .089), Color(1.0, .956, .898), ss(.018, .48, h))
    local sunInt = (5.71+1.02*golden) * ss(-0.03, 0.10, h) * (1 - 0.85 * w)
    local moonInt = 1.68 * ss(.07,-.084,h) * (1 - 0.52*w)
    zone.autoExposureBias=.31+ss(.12,-.085,h)*1.13
    local mainDir, mainCol, mainInt
    if sunInt >= moonInt then
        mainDir, mainCol, mainInt = sun, sunCol, sunInt
    else
        mainDir, mainCol, mainInt = moon, Color(0.40, 0.72, 1.0), moonInt
    end
    -- Rotating the light invalidates every far cascade. Limit the drift from
    -- the last applied direction to 0.0001 rad (~0.006 degrees), even at high FPS.
    if not shadowDir or (mainDir-shadowDir):LengthSquared() >= .0001^2 then
        shadowDir = mainDir
        celestialNode.direction = mainDir * -1
    end
    celestial.color = mainCol
    celestial.brightness = mainInt
    celestial.volumetricFogIntensity = lerp(.64, .38, nightMix)
    flashLight.brightness = flashLevel * 5.0

    -- Zone: fog, IBL, volumetric media
    -- Cool extinction separates the skyline from the forward-scattered light in Veil.
    local fog=lerpC(hor,Color(.092,.306,.49),math.min(1,.93*golden+.49*dayMix)*(1-w))
    zone:SetFogColor(lerpC(fog, Color(0.6, 0.65, 0.75), flashLevel * 0.5))
    zone:SetDepthFogStart(lerp(64, 32, w))
    zone:SetDepthFogEnd(lerp(1370-110*golden, 465, w))
    zone:SetAmbientColor(lerpC(zen, hor, 0.5))
    local ibl
    if skyCapture.supported then
        -- The captured sky already carries time of day, weather and lightning.
        ibl = 1.02+.28*nightMix
    else
        if h > 0.16 then
            setEnvCube("Cube/Day/DaySpecularHDR.dds")
        elseif h > -0.10 then
            setEnvCube("Cube/Dusk/DuskSpecularHDR.dds")
        else
            setEnvCube("Cube/Night/NightSpecularHDR.dds")
        end
        ibl = (0.025 + 0.34 * dayMix + 0.08 * golden) * (1 - 0.45 * w) + flashLevel * 0.6
    end
    zone.envTextureDiffIntensity = ibl
    zone.envTextureSpecIntensity = ibl*(1.23+.21*golden)
    zone.volumetricFogDensity = .00051 + .00037 * golden + .00087 * nightMix + .0026 * w
    zone:SetVolumetricFogDirectionalInscatteringColor(Color(mainCol.r * 0.05, mainCol.g * 0.05, mainCol.b * 0.05))

    -- Morning / storm sea mist
    local morning = math.exp(-((Atmos.tod - 6.5) / 1.5) ^ 2)
    mist.radialExtinction = 0.004 * morning + 0.003 * w
    mist.heightExtinction = 0.08 * morning + 0.05 * w

    -- Sky shader parameters (re-applied every frame: async shader reloads reset overrides).
    if skyMaterial then
        local sunGlow = sunCol * (ss(-0.1, 0.05, h) * (1 - 0.7 * w))
        skyMaterial:SetShaderParameter("zenith_color", Variant(Vector3(zen.r, zen.g, zen.b)))
        skyMaterial:SetShaderParameter("horizon_color", Variant(Vector3(hor.r, hor.g, hor.b)))
        skyMaterial:SetShaderParameter("sun_direction", Variant(sun))
        skyMaterial:SetShaderParameter("sun_color", Variant(Vector3(sunGlow.r, sunGlow.g, sunGlow.b)))
        skyMaterial:SetShaderParameter("moon_direction", Variant(moon))
        local lit = hor * 1.25 + sunCol * ((0.35 * dayMix + 0.7 * golden) * (1 - w))
        local shade = lerpC(zen,hor,.089) * lerp(.6,.25,w)
        skyMaterial:SetShaderParameter("cloud_lit", Variant(Vector3(lit.r, lit.g, lit.b)))
        skyMaterial:SetShaderParameter("cloud_shade", Variant(Vector3(shade.r, shade.g, shade.b)))
        skyMaterial:SetShaderParameter("night", Variant(nightMix))
        skyMaterial:SetShaderParameter("cloud_cover", Variant(lerp(0.38, 1.0, w)))
        skyMaterial:SetShaderParameter("sky_time", Variant(clock))
        skyMaterial:SetShaderParameter("flash", Variant(flashLevel))
    end
    if wetMaterial then
        wetMaterial:SetShaderParameter("wetness", Variant(Atmos.dry and 0 or Atmos.wet))
        wetMaterial:SetShaderParameter("puddles", Variant(Atmos.dry and 0 or ss(0.3, 1.0, Atmos.wet)))
    end

    -- Stop emission and hide the last airborne streaks during a dive.
    if rainInstance then
        local rain = camPos.y >= 0 and w or 0.0
        rainInstance:SetFloatParameter("Rain", (rain > 0.02) and rain or 0.0)
        rainNode.position = camPos + Vector3(-3, 14, 0)
        local rainLevel = (0.05 + 0.35 * dayMix + 0.3 * flashLevel) * math.min(1, rain * 1.5)
        rainMaterial:SetShaderParameter("rain_level", Variant(rainLevel))
    end

    local s = Atmos.state
    s.sun, s.moon, s.h = sun, moon, h
    s.mainDir = mainDir
    s.mainRadiance = Vector3(mainCol.r * mainInt, mainCol.g * mainInt, mainCol.b * mainInt)
    s.dayMix, s.nightMix, s.golden, s.weather, s.flash = dayMix, nightMix, golden, w, flashLevel
    -- Artificial lights come on at dusk and in heavy rain.
    s.lamps = math.max(ss(0.10, -0.04, h), ss(0.5, 0.9, w) * 0.8)
    return s
end

return Atmos
