local P=require("parts")
---@type table<string, string[]|number[][]>
local C=require("catalog")
for k,v in pairs(require("depths")) do C[k]=v end
for k,v in pairs(require("breakwater")) do C[k]=v end
for k,v in pairs(require("life")) do C[k]=v end
for k,v in pairs(require("props")) do C[k]=v end
for k,v in pairs(require("atoll")) do C[k]=v end
C.Kestrel=require("kestrel")
local A=require("atmosphere")
local O=require("ocean")
local Wash=require("washback")
local V=Vector3
---@class TideWorld
---@field viewport Viewport
---@field veil Node
---@field screen Node
---@field sunshafts Material
---@field drift Node
---@field silt CascadeParticleSystemInstance
---@field breakers Node[]
---@field saltMist Material
---@field lampLevel? number
---@field lastDecision? number
---@field waterLayers Material[]
---@field well Node
---@field wellLight Light
---@field diver Node
---@field subLight Light
---@field submix SoundSource
---@field flatWake? boolean
---@field flatSea? boolean
---@field simpleHull? boolean
local W={blocks={},fans={},gulls={},nodes={},lamps={},loot={},towns={},sites={},t=0}
-- Gamma albedos, perceptual roughness, metalness, HDR emission
---@type table<string, { [integer]: number }>
local colors={
 pearl={.791,.763,.657,.605,.22},tidalGlass={.046,.241,.273,.213,.517},
 driftwood={.534,.317,.18,.687,.041},bark={.241,.118,.06,.82,.0},
 lantern={1,.271,.021,.34,0,3.12,.526,.066},
 moss={.087,.45,.44,.55,.29},portlight={1,.41,.08,.32,0,1.43,.484,.16},
 kelp={.046,.46,.355,.49,.06},iron={.17,.224,.252,.49,.57},tar={.046,.076,.09,.56,.24},bone={.82,.795,.69,.49,.21},
 ash={.41,.49,.49,.58,.36},stone={.153,.187,.178,.88,0},nickel={.49,.58,.60,.34,.72},
 glass={.029,.125,.16,.105,.43},glaze={.095,.205,.24,.29,.49},
 flare={1,.263,.053,.36,.18},rust={.56,.181,.072,.71,.19},ochre={1,.57,.063,.45,.19},
 warm={1,.76,.33,.28,0,2.62,1.31,.401},red={1,.1,.02,.19,0,9,.18,.03},
 amber={1,.56,.03,.23,0,10,2.36,.06},aqua={.06,.91,.94,.2,0,.046,1.97,2.27},cyan={.64,1,1,.17,0,.483,3.76,4.15}}
local mats={}
---@type table<Light, number>
local workLights={}
---@type Material[]
local fixtures={}
local harbourModels={Kestrel=true,Haven0=true,Haven1=true,Aerostat=true,Relay=true,
    Rail=true,Gantry=true,CityLine=true,Halo=true,Spire4=true,Spire5=true,Spire6=true}
local function model(name,x,y,z,scale,turn,roll,r)
    local n=W.scene:CreateChild(name)
    if harbourModels[name] then
        P.LoadHarbour(n,name,C[name] --[[@as string[] ]])
        for _,lamp in ipairs(n:GetComponents("Light",true)) do workLights[lamp]=lamp.brightness end
    else
        local sm=n:CreateComponent("StaticModel")
        sm.model=assert(cache:GetResource("Model","Models/"..name..".mdl"),name)
        for i,k in ipairs(C[name]) do sm:SetMaterial(i-1,mats[k]) end
        sm.castShadows=name~="Gull"
        if name=="Quay" or name=="SkyGarden0" or name=="SkyGarden1" or name=="Coppice" then
            sm.drawDistance=643;sm.shadowDistance=241
        end
    end
    n.position=V(x,y,z);n.rotation=Quaternion(0,turn or 0,roll or 0)
    n:SetScale(scale or 1)
    if r then table.insert(W.blocks,{x=x,z=z,r=r}) end
    return n
end
local function light(parent,x,y,z,color,range,power)
    local n=parent:CreateChild("Marker")
    n.position=V(x,y,z)
    local l=n:CreateComponent("Light")
    l.lightType=LIGHT_POINT;l.color=color;l.range=range;l.brightness=power
    l.affectVolumetricFog=true;l.volumetricFogIntensity=.54
    return l
end
function W.create(stage)
    if stage then stage(1) end
    math.randomseed(722)
    local scene=Scene();W.scene=scene
    if stage then scene:SetUpdateEnabled(false) end
    scene:CreateComponent("Octree")
    A.tod=17.51;A.autoWeather=false;A.timeRunning=false
    A.Create(scene)
    if stage then stage(2) end
    W.lampLevel=nil
    workLights={}
    fixtures={}
    for _,k in ipairs({"station","glaze"}) do
        fixtures[#fixtures+1]=assert(cache:GetResource("Material","Materials/Harbour/"..k..".xml"))
    end
    for k,c in pairs(colors) do
        if c[6] or k=="glass" then
            mats[k]=P.Material(Color(c[1],c[2],c[3]),c[4],c[5],c[6] and V(c[6],c[7],c[8]))
        else
            local m=Material:new()
            assert(m:SetSurfaceShader("Shaders/BLGL/Salt.shader"))
            mats[k]=m
            m:SetShaderParameter("pigment",Variant(V(c[1]^2,c[2]^2,c[3]^2)))
            m:SetShaderParameter("finish",Variant(V(c[4],c[5],(k=="glaze" or k=="tidalGlass") and 1 or 0)))
        end
    end
    C.Spume={"spray"}
    mats.spray=Material:new()
    assert(mats.spray:SetSurfaceShader("Shaders/BLGL/Spindrift.shader"))
    W.lace=assert(cache:GetResource("Texture2D","Surface/Spindrift.png"))
    mats.spray:SetSurfaceTexture("lace_map",W.lace)
    W.liveMaterials={}
    local function surface(key,path)
        local mat=Material:new()
        assert(mat:SetSurfaceShader("Shaders/BLGL/"..path..".shader"))
        mats[key]=mat;W.liveMaterials[#W.liveMaterials+1]=mat
        return mat
    end
    for _,k in ipairs({"undergrowth","needles","tips"}) do
        mats[k]=assert(cache:GetResource("Material","Materials/Harbour/"..k..".xml"))
        W.liveMaterials[#W.liveMaterials+1]=mats[k]
    end
    W.sails={}
    for _,k in ipairs({"vermilion","saffron","teal","linen"}) do
        local m=assert(cache:GetResource("Material","Materials/Harbour/"..k..".xml"))
        W.sails[#W.sails+1]=m
        W.liveMaterials[#W.liveMaterials+1]=m
    end
    W.pennant=assert(cache:GetResource("Material","Materials/Harbour/pennant.xml"))
    W.flagYaw,W.flagPhase=nil,0
    W.liveMaterials[#W.liveMaterials+1]=W.pennant
    for _,k in ipairs({"portlight","glass","airpost","cyan"}) do
        W.liveMaterials[#W.liveMaterials+1]=assert(cache:GetResource("Material","Materials/Harbour/"..k..".xml"))
    end
    surface("outflow","Overflow"):SetSurfaceTexture("spray_map",W.lace)
    W.spray=model("Spume",0,0,0)
    W.spray:GetComponent("StaticModel").castShadows=false
    W.boat=model("Kestrel",0,0,0)
    W.coatings={}
    for _,k in ipairs({"rescue","ceramic","carbon","enamel","visor","titanium","brass","canary"}) do
        W.coatings[k]=assert(cache:GetResource("Material","Materials/Harbour/"..k..".xml"))
    end
    W.jetLens=assert(cache:GetResource("Material","Materials/Harbour/aqua.xml"))
    W.jetLights={}
    W.jetPhase,W.jetPower,W.jetOff=0,0,1
    for _,side in ipairs({-1,1}) do
        local lamp=light(W.boat,side*1.82,.57,-5.13,Color(1,.38,.07),3.35,.34)
        lamp.volumetricFogIntensity=.23
        W.jetLights[#W.jetLights+1]=lamp
    end
    light(W.boat,0,3.64,4.23,Color(.47,.83,1),6.7,4.7)
    light(W.boat,0,3.62,-3.67,Color(1,.79,.59),6.95,8.4)
    light(W.boat,0,2.78,-2.54,Color(1,.53,.22),2.65,1.28)
    if stage then stage(3) end
    local halo=model("Halo",-36,68,418,1,-19,-9)
    -- The ring leans above its bearings; the fenders sit level at the waterline.
    local facing=Quaternion(0,halo.rotation.yawAngle,0)
    local breakers=assert(cache:GetResource("CascadeParticleSystem","Effects/Breakers/Breakers.effect"))
    W.saltMist=assert(cache:GetResource("Material","Effects/Breakers/Breakers.material"))
    W.liveMaterials[#W.liveMaterials+1]=W.saltMist
    W.breakers={}
    for _,i in ipairs({-1,1}) do
        local pt=V(-36+i*97,0,418+i*33)
        table.insert(W.blocks,{x=pt.x,z=pt.z,r=18})
        for k=-1,1 do
            local pos=halo.position+facing*V(101*i+k*5.05,0,-13)
            pos.y=0
            local fx=assert(CascadeParticle.SpawnEmitterAtLocation(scene,breakers,pos,facing,V.ONE,false))
            W.breakers[#W.breakers+1]=fx:GetNode()
        end
    end
    for i,a in ipairs({{-42,39,-18},{48,87,-35},{-280,-124,46},{-309,-112,5},{391,353,-58},{46,866,12},{-570,606,28},{-540,627,16}}) do
        local n=model(i%2==0 and "Haven1" or "Haven0",a[1],0,a[2],1,a[3],0,16)
        if i%2==1 then model("Quay",a[1],0,a[2],1,a[3]) end
        table.insert(W.towns,{x=a[1],z=a[2]})
        light(n,0,6,-9,Color(1,.38,.092),16,11)
        light(n,-8,6,-10,Color(1,.58,.18),10,9)
        light(n,7,3,-10,Color(.18,.72,1),11,8)
        light(n,5,8,-11,Color(1,.43,.16),9,18)
        light(n,-5,4,-12,Color(1,.51,.24),9,18)
    end
    for j,v in ipairs({{15,178,"末班车站"},{-390,461,"风机墓场"},{391,627,"白礁医院"},{-36,419,"方舟中继"}}) do
        local n=model("Relay",v[1],0,v[2],1,0,0,5)
        W.sites[j]={x=v[1],z=v[2],name=v[3],node=n}
        W.lamps[j]=light(n,0,14.3,0,Color(.05,.84,1),21,6)
    end
    for j,v in ipairs({{7,72},{-125,255},{-241,363},{-412,540},{-228,636},{-112,531},{99,538},{252,625},{330,475},{210,213},{172,-104},{-182,-54},{-531,104},{-12,790},{490,189},{-416,328}}) do
        W.loot[j]={x=v[1],z=v[2],node=model("Supply",v[1],0,v[2],1,j*33)}
    end
    local function tower(i,x,z,k,roll,turn)
        model("Spire"..i,x,-7,z,k,turn,roll,18*k)
        if i<4 and math.abs(x)<490 and z<767 then model("Shell"..i,x,-7,z,k,turn,roll) end
    end
    model("Arcology0",-85,-1,100,.91,-32,-3.5,16.98)
    model("Arcology1",115,-1,152,1.07,9,1.4,23.76)
    tower(3,-121,141,.58,11,32);tower(2,155,153,.72,-3,46)
    for _,p in ipairs({{-441,315,.83,33,1},{257,609,.74,-41,0},{-291,-148,.89,-121,0}}) do
        model("Arcology"..p[5],p[1],-1,p[2],p[3],p[4],0,p[3]*18)
    end
    for j=-6,6 do
        if j~=-2 and j~=2 and j~=3 then
            model("Rail",j*52-22,0,222,1,0,0,5)
            model("Gantry",j*52-22,0,222)
            if j>=-3 and j<=4 then model(j==0 and "SkyGarden1" or "SkyGarden0",j*52-22,0,222) end
        end
    end
    model("CityLine",-74,0,222)
    for j=1,68 do
        local side=j%2==0 and 1 or -1
        local x=math.random(4,12)*44*side+math.random(-7,7)
        local z=math.random(-4,17)*47
        if math.abs(x)>305 and z>250 then z=z+620 end
        local free=true
        for _,b in ipairs(W.blocks) do if (x-b.x)^2+(z-b.z)^2<(b.r+28)^2 then free=false end end
        if free then tower(j%7,x,z,math.random(50,144)/100,math.random(-16,16),j*17) end
    end
    for j=1,18 do
        local a=j*2.4; local r=math.random(840,1184)
        local k=math.random(84,211)*.01
        local n=model("Hinterland",math.sin(a)*r,-3,360+math.cos(a)*r,k,39*j)
        for _,f in ipairs(C.footprints) do
            local pt=n.position+n.rotation*V(f[1]*k,0,f[2]*k)
            table.insert(W.blocks,{x=pt.x,z=pt.z,r=f[3]*k})
        end
    end
    for i=1,13 do
        local x=-322-(i%4)*98;local z=204+math.floor(i/4)*144+(i%4)*32
        if i~=4 then
            local n=model("Wind",x,0,z,1,24,0,5)
            W.fans[i]=model("Blades",x-1.7,66,z-3.7,1,24,i*73)
        end
    end
    for i=1,28 do
        local x=306+i%5*83;local z=407+math.floor(i/5)*82+math.sin(i*3)*28
        if (x-391)^2+(z-627)^2>2400 then model("Reef",x,-1,z,1,37*i,0,21);if i%3==1 then model("Coppice",x,1,z,1,37*i) end end
    end
    -- The two rescue outcomes share the same pier, but change the navigable world.
    W.fleet={}
    W.lastDecision=nil
    if stage then stage(4) end
    require("marine").build(W,light,mats)
    require("tidal").create(W,model,light,mats)
    for i=1,9 do
        local n=model("Petrel",0,-35,0,1)
        light(n,0,3.5,3.1,Color(1,.53,.18),13,13)
        P.Add(n,"Sphere",mats.warm,V(0,2.82,1.32),.85)
        W.fleet[i]=n
    end
    W.refuge=model("Cradle",-36,-43,467,1.85)
    light(W.refuge,0,5,-6,Color(.26,.84,1),22,15)
    W.pier={x=-36,z=467,r=-10}
    table.insert(W.blocks,W.pier)
    W.blimp=model("Aerostat",0,0,0,1.21,59)
    for i=1,32 do W.gulls[i]=model("Gull",0,0,0,1.18) end
    if stage then stage(5) end
    O.Create(scene)
    for i,key in ipairs(C.Halo --[[@as string[] ]]) do
        if key=="swash" then Wash.create(scene,halo:GetComponent("StaticModel"):GetMaterial(i-1)) end
    end
    W.cam=scene:CreateChild("Director");W.eye=W.cam:CreateComponent("Camera")
    require("marine").cameraFX(W)
    W.eye.farClip=2750;W.eye.nearClip=.18;W.eye.fov=52
    W.dof=W.cam:CreateComponent("DepthOfField")
    W.dof.quality=DOF_QUALITY_HIGH;W.dof.maxBlur=3.4
    W.dof.bokehBrightness=.28;W.dof.farBlurScale=.48;W.dof.enabled=false
    W.viewport=Viewport:new(scene,W.eye)
    A.ConfigureLens(W.viewport)
    renderer:SetViewport(0,W.viewport)
end
-- Air velocity relative to the mast in boat space (+Z points to the bow).
-- Integrate phase instead of multiplying elapsed time by a changing speed.
local function flyPennant(dt,t,heading,speed,rain)
    local angle=math.rad(O.windAngle)-heading+.16*math.sin(t*1.17)
    local wind=O.windSpeed*(1+.49*rain+.13*math.sin(t*2.31)+.08*math.sin(t*.84))
    local x,z=wind*math.sin(angle),wind*math.cos(angle)-speed
    local flow=math.sqrt(x*x+z*z)
    local target=math.atan(x,z)
    local yaw=W.flagYaw or target
    local delta=(target-yaw+math.pi)%(2*math.pi)-math.pi
    W.flagYaw=yaw+delta*(1-math.exp(-dt*math.min(10,flow)))
    local tension=math.min(1,flow/19)
    W.flagPhase=(W.flagPhase+dt*(3.7+9.9*tension))%(4*math.pi)
    W.pennant:SetShaderParameter("airflow",Variant(V(W.flagYaw,tension,W.flagPhase)))
end
-- Share the pump start clock with the wake. The impellers wind up before
-- top speed and spin down without resetting their angular position.
local function driveJets(dt,t,g,age,kick,day)
    local speed=g.submerged and 0 or math.abs(g.speed)
    local target=speed>.18 and .39+.61*math.min(1,speed/26) or 0
    local power=W.jetPower
    local rate=target>power and 8.5 or 5.6
    power=dt==0 and (age==0 and target or power) or target+(power-target)*math.exp(-rate*dt)
    if power<.001 then power=0 end
    W.jetPower=power
    local idle=.5+.5*math.sin(2.04*t)
    W.jetPhase=(W.jetPhase+dt*power*(3.6+1.1*kick))%(2*math.pi)
    local cycle=Vector4(power,kick,W.jetPhase,idle)
    W.jetLens:SetShaderParameter("pump_cycle",Variant(cycle))
    W.jetLens:SetShaderParameter("pump_start",Variant(age>0 and math.min(1,age/.48) or 1.0))
    W.coatings.titanium:SetShaderParameter("rotor",Variant(Vector2(math.cos(W.jetPhase),math.sin(W.jetPhase))))
    local blue=math.min(1,power*2.15+kick*.6)
    blue=blue*blue*(3-2*blue)
    local tint=Color(1-.92*blue+.19*kick,.35+.49*blue+.13*kick,.055+.945*blue)
    local lum=(.22+.25*idle)*(1-blue)+(.72+2.18*power)*blue+3.45*kick
    for _,lamp in ipairs(W.jetLights) do
        lamp.brightness=lum*(.81+.42*day)
        lamp.color=tint
    end
    return cycle
end

function W.tick(dt,g)
    W.t=W.t+dt
    local t=W.t
    local s=A.Update(dt,W.cam.position)
    local w=s.weather
    local light=Variant(V(t,s.dayMix+.49*s.golden,w))
    for _,m in ipairs(W.liveMaterials) do m:SetShaderParameter("season",light) end
    for _,m in ipairs(W.sails) do
        m:SetShaderParameter("sun_vec",Variant(s.mainDir))
        m:SetShaderParameter("sun_color",Variant(s.mainRadiance))
    end
    if W.lampLevel~=s.lamps then
        W.lampLevel=s.lamps
        for l,power in pairs(workLights) do l.brightness=power*s.lamps end
        local level=Variant(s.lamps)
        for _,m in ipairs(fixtures) do m:SetShaderParameter("lamp_level",level) end
    end
    O.heightScale=W.flatSea and 0 or .96+.27*w
    local heading=math.rad(g.yaw)
    flyPennant(dt,t,heading,g.speed,w)
    local a,b=math.sin(heading),math.cos(heading)
    local pos,dir=Vector2(g.x,g.z),Vector2(a,b)
    local active=not W.flatWake and not W.flatSea and not g.submerged
    local speed=active and g.speed or 0
    O.Update(t,W.cam.position,{vessel=pos,course=dir,scan_radius=g.ping or -5,water_color=V(.002,.013,.036),scatter_color=V(.011,.144,.156)*(.09+.91*s.dayMix),
        sun_direction=s.mainDir,sun_radiance=s.mainRadiance,foam_threshold=.335-.085*w,rain=w})
    Wash.tick(W.cam.position,w,s.dayMix)
    local elev,along,across,bow,stern,fore,aft=O.hull(g.x,g.z,a,b)
    local strike=speed<0 and stern-elev+3.9*along or bow-elev-3.9*along
    -- The transition to planing lifts the bow slightly. At cruise the hull
    -- trims out again. Test both forefeet against the undisturbed surface.
    local run=g.speed/7.5
    local trim=run>0 and 2*run/(1+run*run) or g.speed*.081
    local pitch=-math.deg(math.atan(along))*.58-trim
    local roll=math.deg(math.atan(across))*.78-g.bank
    local draft=.155-.027*math.min(1,math.abs(run))
    local keel=-draft-.37-4.62*math.sin(math.rad(pitch))
    local heel=1.01*math.sin(math.rad(roll))
    local port,starboard=fore.x-keel+heel,fore.y-keel-heel
    -- A soft limit, shared between heave and pitch about the aft hull.
    -- Leave the roll free and allow the stems to clear genuinely steep seas.
    local impact,settle=O.contact(dt,pos,strike,speed,active,math.min(port,starboard))
    W.boat.position=V(g.x,elev-draft-.54*settle,g.z)
    pitch=pitch+math.deg(math.atan(.46*settle/4.62))
    W.boat.rotation=Quaternion(pitch,g.yaw,roll)
    local function loading(depth)
        if speed<0 then return impact end
        local f=math.max(0,math.min(1,(depth+settle)/.45))
        return impact*f*(2-f)
    end
    local loads=Vector2(loading(port),loading(starboard))
    local sprayAge,kick,reset=O.wake(dt,pos,dir,speed,loads,active)
    if reset then W.jetPower,W.jetOff=0,1 end
    local pump=driveJets(dt,t,g,sprayAge,kick,s.dayMix)
    local materialChange=W.lastSimple~=W.simpleHull
    local sky=V(.59,.79,.86)*(.16+.92*s.dayMix-.07*w)+s.mainRadiance*.061
    local levels=Variant(Vector4(stern,elev,bow,across))
    for key,m in pairs(W.coatings) do
        if materialChange then m:SetShaderParameter("detail_amount",Variant(W.simpleHull and 0.0 or 1.0)) end
        m:SetShaderParameter("sun_vec",Variant(s.mainDir))
        m:SetShaderParameter("zenith",Variant(sky))
        m:SetShaderParameter("rain",Variant(A.dry and 0.0 or A.wet))
        -- Brass is shared with the piers. Do not move their waterline with the boat.
        if key~="visor" and key~="brass" then m:SetShaderParameter("waterline",levels) end
    end
    W.lastSimple=W.simpleHull
    local power=math.min(1,math.max(0,(math.abs(speed)-1)*.064))
    -- On braking, finish only the droplets already in flight. A reverse
    -- command or a disabled water effect cuts off the aft outlets.
    if not active or speed<0 then W.jetOff=1
    elseif speed>.18 and sprayAge>0 then W.jetOff=0
    else W.jetOff=math.min(1,W.jetOff+dt) end
    W.spray.enabled=power>0 or W.jetOff<.41
    if W.spray.enabled then
        W.spray.position=V(g.x,elev,g.z);W.spray.rotation=Quaternion(0,g.yaw,0)
        -- Spray is yaw-aligned. Place its two sources on the pitching,
        -- rolling outlet rims, even when one side is clear of the water.
        local tilt=Quaternion(pitch,0,roll)
        local offset=V(0,W.boat.position.y-elev,0)
        mats.spray:SetShaderParameter("port_jet",Variant(offset+tilt*V(-1.82,.57,-4.94)))
        mats.spray:SetShaderParameter("starboard_jet",Variant(offset+tilt*V(1.82,.57,-4.94)))
        mats.spray:SetShaderParameter("pump",Variant(pump))
        mats.spray:SetShaderParameter("jet_off",Variant(W.jetOff))
        mats.spray:SetShaderParameter("cycle",Variant(Vector4(t,power,speed,sprayAge)))
        mats.spray:SetShaderParameter("contact",Variant(Vector4(loads.x,stern-elev,across,loads.y)))
        mats.spray:SetShaderParameter("fore_water",Variant(fore))
        mats.spray:SetShaderParameter("aft_water",Variant(aft))
        mats.spray:SetShaderParameter("lighting",Variant(V(.34,.53,.58)*(.19+.81*s.dayMix)+s.mainRadiance*.094))
    end
    require("marine").tick(W,g,s,t)
    W.saltMist:SetShaderParameter("solar",Variant(s.mainDir))
    W.saltMist:SetShaderParameter("radiance",Variant(s.mainRadiance))
    local eye=W.cam.position
    local surface=not W.diver.enabled and not W.flatSea
    for _,node in ipairs(W.breakers) do
        local p=node.position
        local active=surface and (p-eye):LengthSquared()<192*192
        if node.enabled~=active then node.enabled=active end
        if active then
            p.y=O.height(p.x,p.z)
            node.position=p
        end
    end
    if O.compact and W.diver.enabled then
        A.zone:SetFogColor(Color(.013,.113,.146))
        A.zone:SetDepthFogStart(2)
        A.zone:SetDepthFogEnd(65)
    end
    require("tidal").tick(W,g,t,dt,s)
    local decision=g.mode~="film" and g.ending or 0
    local rise=g.mode=="ending" and math.min(1,(g.endClock or 0)/7.2) or 1
    rise=rise*rise*(3-2*rise)
    if decision~=W.lastDecision then
        W.refuge:SetDeepEnabled(decision==2)
        W.pier.r=decision==2 and 22 or -10
        for _,n in ipairs(W.fleet) do n:SetDeepEnabled(decision==1) end
        W.lastDecision=decision
    end
    if decision==2 then
        W.refuge.position=V(-36,-25+26.5*rise,467)
    elseif decision==1 then
        for i,n in ipairs(W.fleet) do
            local dir=math.rad((i-5)*16)
            local r=59+12*math.sin(i*4)+83*(1-rise)
            n.position=V(-36+math.sin(dir)*r,.14*math.sin(i+t*1.82),419+math.cos(dir)*r)
            n.rotation=Quaternion(0,180+math.deg(dir),2*math.sin(t+i))
        end
    end
    W.blimp.position=V(-62+math.sin(t*.019)*138,85+math.sin(t*.35),339+math.sin(t*.019)*65)
    for i,n in pairs(W.fans) do n.rotation=Quaternion(0,24,t*(13+i*.9)+i*73) end
    for i,n in ipairs(W.gulls) do
        local a=i*1.54+t*.117
        n.position=V(28+math.cos(a)*(38+i),15+i*.56+math.sin(t*.94+i)*2,116+math.sin(a)*(38+i))
        n.rotation=Quaternion(math.sin(i+t)*9,-math.deg(a),12+math.sin(t+i)*19)
    end
    for i,l in ipairs(W.lamps) do
        l.brightness=4+math.sin(t*3+i)*3
        l.color=(W.sites[i].done or decision>0) and Color(1,.36,.07) or Color(.05,.84,1)
    end
    for i,b in ipairs(W.loot) do
        if b.node.enabled then b.node.position=V(b.x,.15*math.sin(t*2+i),b.z) end
    end
end
return W
