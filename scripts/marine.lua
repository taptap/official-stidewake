local V=Vector3
local M={}
local wellFocus={-2.7,-3.51,1.46,.67}
local function effect(parent,name)
    local n=parent:CreateChild(name)
    require("parts").LoadHarbour(n,name,{name})
    return n,assert(n:GetComponent("StaticModel"):GetMaterial(0))
end
function M.cameraFX(W)
    local function layer(name,z)
        local n,mat=effect(W.cam,name)
        n.position=V(0,0,z);n.scale=V(6,4,.003)
        return n,mat
    end
    W.veil,W.haze=layer("Veil",.64)
    W.screen,W.sunshafts=layer("Shafts",.62)
    local dust
    W.drift,dust=effect(W.scene,"Spume")
    W.drift:GetComponent("StaticModel"):SetOccludee(false)
    local silt=assert(cache:GetResource("CascadeParticleSystem","Effects/Suspension/Suspension.effect"))
    local grains=assert(cache:GetResource("Material","Effects/Suspension/Suspension.material"))
    W.silt=assert(CascadeParticle.SpawnEmitterAttached(silt,W.drift,V.ZERO,Quaternion(),V.ONE,false))
    W.waterLayers={W.sunshafts,dust,grains}
    W.screen.enabled=false;W.drift:SetDeepEnabled(false)
end
function M.build(W,light,mats)
    W.jellies={}
    for i=1,13 do
        local n,mat=effect(W.scene,"Medusa")
        n:SetScale(.44+.146*(i%6));n.enabled=false
        W.jellies[i]=n;W.jelly=mat
    end
    W.beams={}
    -- Position each practical just outside its caged lamp, in seabed metres.
    ---@type Vector3[]
    local fittings={V(-1.24,6.58,-3.62),V(-1.69,8.19,-3.48),V(2.09,7.02,-4.06),V(-6.85,6.97,-3.95)}
    for i,b in ipairs(W.sites) do
        local pod=W.scene:CreateChild("Substation")
        pod.position=V(b.x,-28,b.z)
        local p=assert(fittings[i])
        local key=light(pod,p.x,p.y,p.z,Color(1,.379,.104),7.7,35)
        key.specularIntensity=.17
        local rim=light(pod,4.9,12.1,2.2,Color(.47,.83,1),15,74)
        rim.specularIntensity=.47
        local n=b.node:CreateChild("Sweep")
        local l=n:CreateComponent("Light")
        l.lightType=LIGHT_SPOT;l.fov=19;l.range=147;l.color=Color(.21,.8,1);l.brightness=13
        l.affectVolumetricFog=true;l.volumetricFogIntensity=4.7
        W.beams[i]=n
    end
    W.floor=require("parts").Add(W.scene,"Box",mats.stone,V(0,-32,0),V(3500,8,3600))
    -- A single oblique light well across the active wreck. The roof ribs and
    -- torn plating cast shadows through it, including onto the exposed cabin.
    W.well=W.scene:CreateChild("ReefLightWell")
    local sun=W.well:CreateComponent("Light")
    sun.lightType=LIGHT_SPOT;sun.range=32;sun.fov=62
    sun.specularIntensity=.39
    sun.castShadows=true;sun.shadowIntensity=.16
    W.wellLight=sun
    W.diver=W.scene:CreateChild("RovLamp")
    local spot=W.diver:CreateComponent("Light")
    spot.lightType=LIGHT_SPOT;spot.range=55;spot.fov=78;spot.color=Color(1,.949,.881)
    W.subLight=spot;spot.affectVolumetricFog=true;spot.volumetricFogIntensity=.41
end
-- Shafts.shader shares these 16 centres and 12 well slopes across all pixels.
-- Use the scene clock so a paused photo or a cut keeps the beams with the water.
local columns=VectorBuffer()
local function updateShafts(mat,t)
    local sin,cos=math.sin,math.cos
    columns:Seek(0)
    for n=0,15 do
        local j=(n*.317+.62)%1
        columns:WriteVector4(Vector4(sin(n*13.971)*17.3+.37*sin(t*.344+n),
            cos(n*9.754)*12.8+.33*cos(t*.47+n),.24+j*j*1.45,.61+.36*cos(t*.47+n*7)))
    end
    for j=0,11 do
        columns:WriteVector4(Vector4(.12*sin(2.39*j+.42*t),.088*cos(3.81*j+.39*t),
            .049+.33*((j*.733)%1),1.55))
    end
    mat:SetShaderParameter("columns",columns)
end
function M.tick(W,g,s,t)
    W.diver.enabled=g.mode=="dive" or g.submerged==true
    W.well.enabled=W.diver.enabled
    if W.submix then W.submix.gain=W.diver.enabled and .54 or 0 end
    W.floor.enabled=not W.diver.enabled
    require("littoral").update(W,g,s,t,W.diver.enabled)
    W.veil.enabled=not W.diver.enabled and s.h>-.15 and s.weather<.98
    if W.veil.enabled then
        local fade=(1-s.weather)^2*math.min(1,(s.h+.15)*8)
        W.haze:SetShaderParameter("solar",Variant(s.sun))
        W.haze:SetShaderParameter("clock_s",Variant(t))
        W.haze:SetShaderParameter("colour",Variant(V(1,.49,.163)*fade))
    end
    W.drift:SetDeepEnabled(W.diver.enabled);W.screen.enabled=W.diver.enabled
    for _,n in ipairs(W.jellies) do n.enabled=W.diver.enabled end
    if W.diver.enabled then
        require("atmosphere").zone.autoExposureBias=.79+.16*s.nightMix
        local b=W.sites[g.dive.index]
        W.jelly:SetShaderParameter("elapsed",Variant(t))
        for i,n in ipairs(W.jellies) do
            local a=t*.037+i*2.39
            local r=9+.79*i
            n.position=V(b.x+math.sin(a)*r,-12.2-(i%9)*1.18+math.sin(i+t*1.3)*.36,b.z+math.cos(a)*r)
            n.rotation=Quaternion(11*math.sin(a*3),i*35,12*math.sin(t*.51+i))
        end
        -- The near field wraps around the pilot; vents and light wells stay at the buoy.
        W.drift.position=W.cam.position
        local sun=math.max(0,math.min(1,s.h*5.7))*(1-.91*s.weather)
        local focusX=wellFocus[g.dive.index]
        local side=g.dive.index==3 and 1 or -1
        W.well.position=V(b.x+focusX+side*6.2,-8.4,b.z-12.3)
        W.well.direction=V(-side*6.2,-12.9,10.6)
        W.wellLight.color=Color(.82-.59*s.nightMix,1-.35*s.nightMix,.927)
        W.wellLight.brightness=96+273*s.nightMix+sun*(1530+103*math.sin(.68*t))
        local lamp=g.dive.dark and 0 or 1
        local drop=.63
        local centre=Variant(V(b.x,-28,b.z))
        local lights=Variant(Vector4(sun,lamp,s.nightMix,drop))
        local elapsed=Variant(t)
        local solar=Variant(s.mainDir)
        updateShafts(W.sunshafts,t)
        for _,mat in ipairs(W.waterLayers) do
            mat:SetShaderParameter("centre",centre)
            mat:SetShaderParameter("elapsed",elapsed)
            mat:SetShaderParameter("lights",lights)
            mat:SetShaderParameter("solar",solar)
        end
        W.subLight.brightness=lamp*181
        W.diver.position=W.cam.position+W.cam.rotation*V(0,-drop,0)
        W.diver.rotation=W.cam.rotation
    end
    for i,n in ipairs(W.beams) do
        local a=t*.58+1.4*i
        n.position=V(math.cos(a)*1.7,14.4,math.sin(a)*1.7)
        n.direction=V(math.cos(a),-.17,math.sin(a))
        n.enabled=s.lamps>.07
    end
end
return M
