-- The engine owns the four FFT bands, their clock, motion vectors and waterline.
-- Shared long waves and the two local bands add displacement and crest history.
local Bands = require("seabands")
local longGain,midGain=0,0
local previousStrike,strikeRate,settling
local spectrum = require("spectrum")
local Wake = require("wake")
local Ocean = {compact=false, time=0.0, heightScale=0.0, windSpeed=9, windAngle=66}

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
-- Both the FFT and compact surfaces need the distance since the pumps started.
local runX,runZ,runLength,runTime,runSign,tail
local trail,trailClock
local function clearRun()
    trail,trailClock={},0
    runX,runZ,runLength,runTime,runSign,tail=nil,nil,0,0,1,0
end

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
        if surface then surface:Remove() end
        Ocean.body:ClearGround()
    end
    Ocean.compact=true
    node:CreateComponent("PlaneWaterSurface"):SetHeight(0)
    -- Stay below the 16-bit index limit on older phones.
    createSurface(node,"Swell",224,10)
end

function Ocean.Create(scene)
    clearRun()
    lastEye,waves,previousStrike,strikeRate,surface=nil,nil,nil,0,nil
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
    fft:SetWindSpeed(Ocean.windSpeed)
    fft:SetWindAngle(Ocean.windAngle) -- toward +X, +Z, matching the rain and foam drift
    fft:SetFetch(34)
    fft:SetSwell(.035)
    fft:SetSeed(7183)
    fft:SetChoppiness(1.43)
    fft:SetEnergyScale(MAX_ENERGY)
    local reach=fft:GetDisplacementBound()+2.0
    body:SetBounds(Vector3(-1500,-65,-1500),Vector3(1500,reach,1700))
    -- Use a uniform 40 m shelf as the attenuation reference. Changing spectral
    -- energy on every weather tick rebuilds all bands and resets foam history.
    body:SetGroundHeights(Rect(Vector2(-1500,-1500),Vector2(1500,1700)),2,2,{-40,-40,-40,-40})
    local ok,reason=pcall(createSurface,node,"Ocean",512,reach+1)
    if not ok then return compact("water material unavailable: "..tostring(reason)) end
    Bands.create(material)
    Wake.create()
end

-- The compact water and the intertidal material must use the same spectrum.
function Ocean.bindWaves(mat)
    spectrum.bind(mat,Ocean.time,longGain,midGain,Ocean.compact)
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
    end
    longGain=Ocean.heightScale*(waves and .31 or .74)
    if waves then
        local ready=Bands.update(time)
        midGain=ready and Ocean.heightScale*.83 or 0
        material:SetShaderParameter("band_gain",Variant(ready and midGain or -1.0))
    else
        midGain=Ocean.heightScale*1.36
    end
    Ocean.time=time
    Ocean.bindWaves(material)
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
function Ocean.contact(dt,pos,strike,speed,enabled,depth)
    -- Use the rate of immersion at the leading end, not raw heave.
    if not enabled or not runX or (pos.x-runX)^2+(pos.y-runZ)^2>36
        or dt>.15 or (speed<0)~=(runSign<0) then
        previousStrike,strikeRate,settling=nil,0,nil
    end
    -- Take up the loss of support promptly, then let buoyancy recover more
    -- slowly. Avoid a sharp kick as one stem passes through a short trough.
    local target=math.min(.39,math.max(0,.27-depth)*.86)
    local rate=target>(settling or 0) and 21 or 9
    settling=target+((settling or target)-target)*math.exp(-rate*dt)
    if dt>0 then
        local v=previousStrike and (strike-previousStrike)/dt or 0
        strikeRate=strikeRate+(v-strikeRate)*(1-math.exp(-14*dt))
        previousStrike=strike
    end
    local slam=math.max(0,math.min(1,(strikeRate-.4)/3.2))
    return math.max(.52,math.min(1.65,.92+strike*1.65+.62*slam)),settling
end

-- Compact renderers cannot store an image history. Record the two jets'
-- centreline at fixed distance intervals, keeping shed water in world space.
local function compactTrail(dt,pos,dir,speed,power,travel)
    if travel==0 and speed~=0 and dt>0 then
        for _,q in ipairs(trail) do
            q.x,q.z=q.x-dir.x*speed*dt,q.z-dir.y*speed*dt
        end
    end
    local x,z=pos.x-dir.x*4.9*runSign,pos.y-dir.y*4.9*runSign
    trailClock=trailClock+dt
    for _,q in ipairs(trail) do q.age=q.age+dt end
    while #trail>0 and trail[#trail].age>=5 do table.remove(trail) end
    local head=trail[1]
    if power>0 and dt>0 and (not head or (x-head.x)^2+(z-head.z)^2>=6.25 or trailClock>.35) then
        table.insert(trail,1,{x=x,z=z,strength=power,age=0})
        trail[17]=nil
        trailClock=0
    end
    material:SetShaderParameter("track0",Variant(Vector4(x,z,power,0)))
    for i=1,16 do
        local q=trail[i]
        material:SetShaderParameter("track"..i,Variant(q and Vector4(q.x,q.z,q.strength,q.age) or Vector4(0,0,0,-1)))
    end
end

function Ocean.wake(dt,pos,dir,speed,impact,enabled)
    local travel=runX and math.sqrt((pos.x-runX)^2+(pos.y-runZ)^2) or 0
    local reset=not runX or travel>6
    if not enabled or travel>6 then clearRun();travel=0 end
    local v=math.abs(speed)
    if enabled and dt>0 then
        if v>.18 then
            local sign=speed<0 and -1 or 1
            if sign~=runSign or runTime==0 then runLength,tail=0,0 end
            runSign=sign
            -- Fixed photo rigs also move water past the hull.
            local step=travel>0 and math.min(travel,v*dt) or v*dt
            runLength=math.min(48,runLength+step)
            runTime=math.min(1,runTime+dt)
        else
            runTime=0
        end
        runX,runZ=pos.x,pos.y
    end
    local u=math.min(1,runTime/.58)
    local rise=u*u*(3-2*u)
    local power=math.min(1,v*.073)*rise
    -- The analytic path has no stored foam. Let its aeration settle after braking.
    tail=math.max(power,tail*math.exp(-dt*1.9))
    if tail<.001 then tail=0 end
    -- A short pressure pulse leads the speed-based trail. Its footprint
    -- expands only as far as the new jet has had time to travel.
    local ramp=math.min(1,runTime/.29)
    local release=math.min(1,math.max(0,(runTime-.32)/.64))
    local kick=ramp*ramp*(3-2*ramp)*(1-release*release*(3-2*release))
    material:SetShaderParameter("jet_wash",Variant(Vector2(speed>0 and kick or 0,math.min(1,runTime*3.2))))
    material:SetShaderParameter("wake_run",Variant(Vector2(runLength,tail)))
    material:SetShaderParameter("throttle",Variant(power))
    material:SetShaderParameter("bow_load",Variant(impact))
    material:SetShaderParameter("astern",Variant(runSign<0 and 1.0 or 0.0))
    if Ocean.compact then
        compactTrail(dt,pos,dir,speed,power,travel)
    else
        Wake.update(material,dt,Ocean.time,pos,dir,speed*rise,impact,enabled)
    end
    return runTime,kick,reset
end

function Ocean.height(x,z)
    local h=spectrum.height(x,z,Ocean.time,longGain,midGain,Ocean.compact)
    if Ocean.compact then return h end
    local sample=Ocean.world:SampleSurface(Vector3(x,0,z),Ocean.time)
    return h+(sample:IsValid() and sample.position.y or 0)
end

-- Cross-section in boat space: the keel carries twice the weight of a chine.
function Ocean.section(x,z,fx,fz,halfBeam)
    local dx,dz=fz*halfBeam,-fx*halfBeam
    local left,right=Ocean.height(x-dx,z-dz),Ocean.height(x+dx,z+dz)
    return (left+2*Ocean.height(x,z)+right)/4,(right-left)/(2*halfBeam),left,right
end

function Ocean.hull(x,z,fx,fz)
    -- Nine transverse sections with three samples each. Fit pitch and roll
    -- over the whole waterline instead of following individual short crests.
    local h,pitch,roll=0,0,0
    local spacing=.975
    local bow,stern,port,starboard,midL,midR,aftL,aftR
    for i=-4,4 do
        local along=i*spacing
        local y,slope,left,right=Ocean.section(x+fx*along,z+fz*along,fx,fz,1.55)
        if i==4 then bow=y elseif i==-4 then stern=y
        elseif i==2 then port,starboard=left,right
        elseif i==0 then midL,midR=left,right
        elseif i==-2 then aftL,aftR=left,right end
        h,pitch,roll=h+y,pitch+i*y,roll+slope
    end
    -- Two extra probes under the forefeet. Keep both sides separate as the
    -- tunnel between them may be riding over a completely different crest.
    local bx,bz=x+fx*4.62,z+fz*4.62
    local left=Ocean.height(bx-fz*1.01,bz+fx*1.01)
    local right=Ocean.height(bx+fz*1.01,bz-fx*1.01)
    local mean=h/9
    return mean,pitch/(60*spacing),roll/9,bow,stern,
        Vector4(left-mean,right-mean,port-mean,starboard-mean),
        Vector4(midL-mean,midR-mean,aftL-mean,aftR-mean)
end
return Ocean
