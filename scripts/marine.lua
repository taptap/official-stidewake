local V=Vector3
local M={}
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
    W.drift,W.dust=effect(W.scene,"Spume")
    W.drift:GetComponent("StaticModel"):SetOccludee(false)
    W.screen.enabled=false; W.drift.enabled=false
end
function M.build(W,light,mats)
    W.jellies={}
    for i=1,13 do
        local n,mat=effect(W.scene,"Medusa")
        n:SetScale(.44+.146*(i%6));n.enabled=false
        W.jellies[i]=n;W.jelly=mat
    end
    W.beams={}
    for i,b in ipairs(W.sites) do
        local pod=W.scene:CreateChild("Substation")
        pod.position=V(b.x,-23,b.z)
        local key=({Color(1,.38,.103),Color(.94,.41,.092),Color(.43,1,.84),Color(.137,.57,1)})[i]
        light(pod,-5,3,-4.83,key,12,83)
        -- The turbine hall has a low enamel sign where the other sites have windows.
        local fill=light(pod,5,i==2 and 3.7 or 1,-5.21,Color(1,.43,.128),11,61)
        fill.specularIntensity=.16
        light(pod,1,-3,-5,Color(.09,.68,.85),13,19)
        light(pod,0,1,5,Color(.09,.74,1),13,6)
        local n=b.node:CreateChild("Sweep")
        local l=n:CreateComponent("Light")
        l.lightType=LIGHT_SPOT;l.fov=19;l.range=147;l.color=Color(.21,.8,1);l.brightness=13
        l.affectVolumetricFog=true;l.volumetricFogIntensity=4.7
        W.beams[i]=n
    end
    W.floor=require("parts").Add(W.scene,"Box",mats.stone,V(0,-32,0),V(3500,8,3600))
    W.diver=W.scene:CreateChild("RovLamp")
    local spot=W.diver:CreateComponent("Light")
    spot.lightType=LIGHT_SPOT;spot.range=55;spot.fov=78;spot.color=Color(1,.919,.824)
    W.subLight=spot;spot.affectVolumetricFog=true;spot.volumetricFogIntensity=.41
end
function M.tick(W,g,s,t)
    W.diver.enabled=g.mode=="dive" or (g.mode=="film" and g.submerged==true)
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
    W.drift.enabled=W.diver.enabled;W.screen.enabled=W.diver.enabled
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
        local lamp=g.dive.dark and 0 or 1
        local drop=.63
        local centre=Variant(V(b.x,-28,b.z))
        local lights=Variant(Vector4(sun,lamp,s.nightMix,drop))
        local elapsed=Variant(t)
        W.sunshafts:SetShaderParameter("centre",centre)
        W.sunshafts:SetShaderParameter("elapsed",elapsed)
        W.sunshafts:SetShaderParameter("solar",Variant(s.mainDir))
        W.sunshafts:SetShaderParameter("lights",lights)
        W.dust:SetShaderParameter("centre",centre)
        W.dust:SetShaderParameter("elapsed",elapsed)
        W.dust:SetShaderParameter("lights",lights)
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
