-- The engine owns the four FFT bands, their clock, motion vectors and waterline.
-- Only the low-end PBR material needs our analytic swell.
local spectrum = require("spectrum")
local Wake = require("wake")
local Ocean = {compact=false, time=0.0, heightScale=0.0}

---@type FFTWaterSurface|nil
local waves
---@type Material
local material
---@type StaticModel
local surface
---@type Vector3|nil
local lastEye
local lastTime = 0.0
local MAX_ENERGY = 2.25

---@param node Node
local function createSurface(node,kind,segments,reach)
    local xml=assert(cache:GetResource("XMLFile","Prefabs/"..kind..".xml"))
    local raw=xml:ToString("")
    local uri=raw:match('Material;(uuid://[^"]+)')
    if uri and not cache:Exists(uri) then
        xml=XMLFile:new()
        assert(xml:FromString((raw:gsub('Material;uuid://[^"]+','Material;Materials/'..kind..'.xml'))))
    end
    -- WaterBody only queries a drawable on its own node. Loading the whole
    -- prefab onto that node would also replace the domain on a fallback.
    local prefab=Node()
    assert(prefab:LoadXML(xml:GetRoot()))
    surface=node:CloneComponent(prefab:GetComponent("StaticModel")) --[[@as StaticModel]]
    local model = PlaneGeometry(1, 1, segments, segments):ToModel()
    model.boundingBox = BoundingBox(Vector3(-5000, -reach, -5000), Vector3(5000, reach, 5000))
    surface.model = model
    material=assert(surface:GetMaterial(0),kind)
    surface.castShadows = false
    surface:SetOccludee(false)
end

local function compact(reason)
    print("[Tidewake] PBR swell: "..tostring(reason))
    local node=Ocean.body.node
    if waves then
        node:RemoveComponent(waves)
        waves=nil
        surface:Remove()
        Ocean.body:ClearGround()
    end
    Ocean.compact=true
    node:CreateComponent("PlaneWaterSurface"):SetHeight(0)
    spectrum.swell()
    -- Stay below the 16-bit index limit on older phones.
    createSurface(node,"Swell",224,10)
end

function Ocean.Create(scene)
    lastEye,waves=nil,nil
    Ocean.compact=false
    Ocean.world=scene:GetWaterWorld()
    local node=scene:CreateChild("Ocean")
    local body=node:CreateComponent("WaterBody")
    body:SetPriority(2)
    body:SetMediumEnabled(true)
    body:SetMediumAbsorption(Vector3(.031,.01,.005))
    body:SetMediumScattering(Vector3(.007,.021,.028))
    body:SetMediumPhaseG(.35)
    local caustic=assert(cache:GetResource("Material","Materials/Littoral/Irradiance.xml"))
    Ocean.caustic=caustic
    body:SetCausticsMaterial(caustic)
    body:SetCausticsExtent(82)
    local underwater=Material:new()
    underwater:SetShaderParameter("UnderwaterAbsorption",Variant(Vector4(6,2,1,96)))
    underwater:SetShaderParameter("UnderwaterFog",Variant(Vector4(150,.026,.18,.002)))
    body:SetUnderwaterMaterial(underwater)
    Ocean.body=body
    if require("touch").mobile or not graphics:GetComputeShaderSupport() then
        body:SetBounds(Vector3(-1500,-65,-1500),Vector3(1500,10,1700))
        compact(GetNativePlatform())
        return
    end

    local fft=node:CreateComponent("FFTWaterSurface")
    waves=fft
    fft:SetHeight(0)
    fft:SetPatchLength(512)
    fft:SetWindSpeed(9)
    fft:SetWindAngle(66) -- toward +X, +Z, matching the rain and foam drift
    fft:SetFetch(34)
    fft:SetSwell(.035)
    fft:SetSeed(7183)
    fft:SetChoppiness(1.43)
    fft:SetEnergyScale(MAX_ENERGY)
    local reach=fft:GetDisplacementBound()+.5
    body:SetBounds(Vector3(-1500,-65,-1500),Vector3(1500,reach,1700))
    -- Use a uniform 40 m shelf as the attenuation reference. Changing spectral
    -- energy on every weather tick rebuilds all bands and resets foam history.
    body:SetGroundHeights(Rect(Vector2(-1500,-1500),Vector2(1500,1700)),2,2,{-40,-40,-40,-40})
    createSurface(node,"Ocean",512,reach+1)
    Wake.create()
end

---@param time number
---@param camPos Vector3
---@param params table
function Ocean.Update(time, camPos, params)
    local state=renderer:GetViewport(0):GetWaterState()
    if waves and state and not state:IsSupported() then compact(state:GetLastError()) end
    if waves then
        local energy=Ocean.heightScale==0 and 0 or MAX_ENERGY
        if waves:GetEnergyScale()~=energy then waves:SetEnergyScale(energy) end
        -- Invert 1-exp(-2*depth/attenuation) for the desired wave-height ratio.
        local ratio=Ocean.heightScale/1.23
        waves:SetWaveAttenuationDepth(ratio>0 and ratio<1 and -80/math.log(1-ratio) or 0)
        time=Ocean.world:GetTime()
    else
        for i,w in ipairs(spectrum.waves) do
            material:SetShaderParameter("wave"..(i-1),Variant(Vector4(w[1],w[2],(w[3]*time+w[4])%(2*math.pi),w[5]*Ocean.heightScale)))
        end
    end
    Ocean.time=time
    Ocean.caustic:SetShaderParameter("clock_s",Variant(time))
    -- Filter over camera travel, not boat speed: a stationary photo of a
    -- moving boat should retain the fine ripples.
    local travel = 0.0
    local dt = time - lastTime
    if lastEye and dt > 0 and dt <= .1 then
        local distance = (camPos - lastEye):Length()
        if distance < 5 then travel = math.min(.25, distance / (200 * dt)) end
    end
    lastEye, lastTime = camPos, time
    material:SetShaderParameter("shutter_travel", Variant(travel))
    local cx = math.floor(camPos.x*2+.5)*.5
    local cz = math.floor(camPos.z*2+.5)*.5
    material:SetShaderParameter("ocean_center", Variant(Vector3(cx,0,cz)))
    material:SetShaderParameter("time_s", Variant(time))
    for name, value in pairs(params) do
        material:SetShaderParameter(name, Variant(value))
    end
end

-- The surface query deliberately excludes our local disturbance. Feeding the
-- boat its own wake would amplify every pitch correction at the next frame.
function Ocean.wake(dt,pos,dir,speed,impact,enabled)
    material:SetShaderParameter("bow_load",Variant(impact))
    material:SetShaderParameter("astern",Variant(speed<0 and 1.0 or 0.0))
    if not Ocean.compact then Wake.update(material,dt,Ocean.time,pos,dir,speed,impact,enabled) end
end

function Ocean.height(x,z)
    if Ocean.compact then return spectrum.height(x,z,Ocean.time,Ocean.heightScale) end
    local sample=Ocean.world:SampleSurface(Vector3(x,0,z),Ocean.time)
    return sample:IsValid() and sample.position.y or 0
end

-- Cross-section in boat space: the keel carries twice the weight of a chine.
function Ocean.section(x,z,fx,fz,halfBeam)
    local dx,dz=fz*halfBeam,-fx*halfBeam
    local left,right=Ocean.height(x-dx,z-dz),Ocean.height(x+dx,z+dz)
    return (left+2*Ocean.height(x,z)+right)/4,(right-left)/(2*halfBeam)
end

function Ocean.hull(x,z,fx,fz)
    if Ocean.compact then
        local h,dx,dz=spectrum.sample(x,z,Ocean.time,Ocean.heightScale)
        local slope=dx*fx+dz*fz
        return h,slope,dx*fz-dz*fx,h+3.9*slope,h-3.9*slope
    end
    -- Fit a plane over the waterline, tapering the ends. Spatial averaging
    -- rejects short waves without adding time lag at speed or on camera cuts.
    local h,pitch,roll=0.0,0.0,0.0
    local spacing=1.3
    local bow,stern
    for i=-3,3 do
        local along=i*spacing
        local y,slope=Ocean.section(x+fx*along,z+fz*along,fx,fz,1.55)
        if i==3 then bow=y elseif i==-3 then stern=y end
        local weight=4-math.abs(i)
        h=h+weight*y
        pitch=pitch+weight*i*y
        roll=roll+weight*slope
    end
    -- Sum of weights = 16; sum of weighted squared station indices = 40.
    return h/16,pitch/(40*spacing),roll/16,bow,stern
end
return Ocean
