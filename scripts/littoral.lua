-- Buoy-local seabed. Loaded on first immersion, shared between visits.
local V,Q=Vector3,Quaternion
local cos,sin,min,max,sqrt,rad,deg=math.cos,math.sin,math.min,math.max,math.sqrt,math.rad,math.deg
local L={models={},coast={},coral={},live={},schools={},mantas={}}
local O=require("ocean")
local function bed(x,z)
    return .388*(sin(x*.19+z*.064)+.47*sin(.362*z+.057*x)+.38*cos(.451*x-.192*z))+
        1.44*max(0,min(1,(math.abs(x)-8)*.14))+.084*sin(.861*x+.346*z)+.066*cos(.58*x-1.27*z)
end
local function unit(W,kind,x,y,z,k,yaw,bank)
    if not L.models[kind] then
        local xml=assert(cache:GetResource("XMLFile","Prefabs/Littoral/"..kind..".xml"))
        -- A local -tool_mode run mounts raw files, while the editor resolves UUIDs.
        -- Translate URIs only in a transient copy, leaving all prefab slots intact.
        local raw=xml:ToString("")
        local uri=raw:match("Model;(uuid://[^\"]+)")
        local finish=raw:match('Material;(uuid://[^"]+)')
        if (uri and not cache:Exists(uri)) or (finish and not cache:Exists(finish)) then
            local material=(kind=="Whale" or kind=="Manta" or kind=="Shoal") and kind or "Reef"
            if kind:find("Annex") or kind:find("Relic") then material="Salvage" end
            raw=raw:gsub('Model;uuid://[^"]+','Model;Models/Littoral'..kind..'.mdl')
            raw=raw:gsub('Material;uuid://[^"]+','Material;Materials/Littoral/'..material..'.xml')
            xml=XMLFile:new();assert(xml:FromString(raw))
        end
        L.models[kind]=xml
    end
    local n=L.root:CreateChild(kind)
    assert(n:LoadXML(L.models[kind]:GetRoot()),"parse "..kind)
    local sm=n:GetComponent("StaticModel")
    assert(sm and sm.model and sm:GetMaterial(0),"prefab "..kind)
    n.position=V(x,y,z);n:SetScale(k or 1);n.rotation=Q(0,yaw or 0,bank or 0)
    sm.shadowDistance=kind:find("Colony") and 23 or 46
    if kind:find("Colony") then sm.drawDistance=48;sm.shadowDistance=19 end
    if kind=="Grass" then sm.drawDistance=47 end
    if kind=="Grass" or kind=="Shoal" then sm.castShadows=false end
    return n
end
local function habitat(W)
    L.root=W.scene:CreateChild("DrownedShore")
    -- A path lookup can return a different material from the UUID loaded by the prefab.
    local function finish(node)
        return node:GetComponent("StaticModel"):GetMaterial(0)
    end
    L.whale=unit(W,"Whale",0,19,0,1)
    L.skin=finish(L.whale)
    L.reef=finish(unit(W,"Sand",0,0,0))
    L.blocks={}
    L.silhouette={}
    local function feature(n,x,z,s,bank)
        L.silhouette[#L.silhouette+1]={n=n,x=x,z=z,s=s,bank=bank,y=n.position.y}
    end
    local function crag(x,z,s,yaw)
        local y=bed(x,z)
        feature(unit(W,"Karst",x,y,z,s,yaw),x,z,s,yaw)
        L.blocks[#L.blocks+1]={feature=L.silhouette[#L.silhouette],r=4.09*s,h=y+7.31*s}
    end
    local function coral(k,x,z,h,s,yaw)
        local y=bed(x,z)+h
        local n=unit(W,"Colony"..k,x,y,z,s,yaw)
        feature(n,x,z,s,yaw)
        L.coral[#L.coral+1]=n
        if s>.64 and h<1.8 then L.blocks[#L.blocks+1]={feature=L.silhouette[#L.silhouette],r=1.97*s,h=y+1.68*s} end
    end
    -- Bare approach corridor in the south. A sequence of staggered outcrops encloses the nursery.
    for _,v in ipairs({{-23,-4,1.92,136},{-17,9,1.47,12},{-12,21,1.23,91},{17,10,1.38,51},
        {21,-7,1.84,148},{-23,-25,1.43,43},{24,-22,1.5,142},{-27,24,2.43,74},{30,18,2.67,101},
        {32,-31,2.3,64},{-8,-38,1.24,65},{29,-2,2.15,66},{-37,-10,2.29,141}}) do
        crag(table.unpack(v))
        local x,z,s=v[1],v[2],v[3]
        coral(1,x,z,7.6*s,.92*s,v[4]+165)
        local a=math.atan(z,x)
        for j=1,3 do
            local u=a-.74+j*.353
            coral(j%3,x-cos(u)*4.4*s,z-sin(u)*4.04*s,(3.33+.79*sin(j*1.91))*s,.99*s,deg(u)+61)
        end
    end
    for i,v in ipairs({{-12.2,-13,1.42},{-9.6,-9,1.1},{-16,-9,1.19},{-7.9,-14,.68},{11.8,-12,1.91},
       {7.31,-11,1.19},{6,-15,.734},{15.3,-16,1.05},{1,-10,.72},{-2.01,-7,.56},
       {-13,-1,1.073},{-8,5,1.34},{-5,7,.95},{5,8,1.16},{3,11,1.23},{11,5,1.38},
       {14.1,-6,1.734},{-14,-19,1.62},{-12,-24,1.3},{-7,-20,.71},{1,-24,1.05},{8,-23,.83},
       {7,25,1.78},{-6,19,1.84},{4,20,1.67},{-17,17,1.73},{21,23,1.36},{-3,-28,1.21}}) do
        coral((i+1)%3,v[1],v[2],-.069,v[3],(i*127)%137-68)
    end
    for i=1,37 do
        local a=i*2.399; local d=14+9*(sin(i*3.14*.123)+1)
        local x,z=cos(a)*d,sin(a)*d
        if math.abs(x)>9 or z>3 then
            local grass=unit(W,"Grass",x,bed(x,z),z,.62+.31*sin(i*.687),i*49)
            L.coral[#L.coral+1]=grass
            feature(grass,x,z,.62+.31*sin(i*.687),i*49)
        end
    end
    L.arch=unit(W,"Arch",0,0,0)
    L.annex={}
    for j=1,4 do
        L.annex[j]=unit(W,"Annex"..(j-1),0,0,0)
        L.coast[j]=unit(W,"Relic"..(j-1),0,0,0)
    end
    for j=1,3 do L.mantas[j]=unit(W,"Manta",0,17,0,({1.04,.619,.42})[j]) end
    for j=1,8 do L.schools[j]=unit(W,"Shoal",0,11,0,.77+.287*(j%3)) end
    L.salvage=finish(L.annex[1])
    L.manta=finish(L.mantas[1])
    L.shoal=finish(L.schools[1])
end
-- Arch (x, z, scale, yaw) and ruin (x, z, scale, yaw, roll), in buoy space.
---@type [number,number,number,number,number,number,number,number,number][]
local angles={{-2,12,1,4,-5,23,1.19,-7,-7},{-25,12,.73,77,8,11.9,1.12,-12,14},
    {20,15,.71,94,-7,19,1.2,21,-5},{-23,12,1,87,1,14,1.21,-11,7}}
---@param id integer
function L.launch(W,b,id)
    if not L.root or not L.root.enabled then
        L.absorption=O.body:GetMediumAbsorption()
        L.scattering=O.body:GetMediumScattering()
        L.phase=O.body:GetMediumPhaseG()
        O.body:SetMediumAbsorption(V(.076,.029,.023))
        O.body:SetMediumScattering(V(.012,.026,.024))
        O.body:SetMediumPhaseG(.68)
    end
    if not L.root then habitat(W) end
    L.root.enabled=true
    L.root.position=V(b.x,-28,b.z)
    local v=assert(angles[id])
    L.arch.position=V(v[1],0,v[2]);L.arch.rotation=Q(0,v[4],0);L.arch:SetScale(v[3])
    for i,n in ipairs(L.coast) do
        L.annex[i].enabled=i==id
        n.enabled=i==id
        if n.enabled then
            n.position=V(v[5],id==2 and .7 or 0,v[6]);n:SetScale(v[7])
            n.rotation=Q(0,v[8],v[9])
        end
    end
    -- The outer canyon is deeper in the drowned plant, the hospital reef is a low white shelf.
    for i,f in ipairs(L.silhouette) do
        local tall=f.n.name=="LittoralKarst" or f.y>bed(f.x,f.z)+1.2
        local factor=({1,.51,.358,.681})[id]
        if not tall then factor=({1,.72,1.13,.93})[id] end
        local dz=({0,1.4,-.69,.51})[id]*cos(i*1.12)
        if f.n.name=="LittoralGrass" and f.z< -10 and math.abs(f.x)<16 then dz=dz-13.7 end
        f.scaleY=factor
        f.n.position=V(f.x,f.y*factor,f.z+dz)
        f.n.scale=V(f.s,f.s*factor,f.s)
        f.n.rotation=Q(0,f.bank+(id-1)*57,0)
    end
    for _,block in ipairs(L.blocks) do
        -- Use the same station-specific offset/scale as the visible outcrop.
        local pos=block.feature.n.position
        block.x,block.z,block.top=pos.x,pos.z,block.h*block.feature.scaleY
    end
    L.index=id
end
local function creatures(t,sub)
    local theta=t*.116-1.03
    -- Follow the tangent of an oval above the nursery, with a gentle rise on the seaward side.
    local c,s=cos(theta),sin(theta)
    local dx,dz=12.916*c,7.37*s
    local center=V(12.916*s,17.72+1.57*sin(2*theta+.67),-2.32-7.37*c)
    local lift=max(0,1-(sub-center):Length()/6.17)
    L.whale.position=center+V(0,1.41*lift*lift,0)
    L.whale.rotation=Q(-8.86*cos(2*theta+.67)+1.8*sin(t*1.676),deg(math.atan(dx,dz)),6.4*sin(2*theta))
    L.whale.enabled=L.index==1
    for j,n in ipairs(L.mantas) do
        local a=t*(.121+j*.013)+j*1.472-.905
        local R=10.7+j*1.84
        local h=16+(j-1)*2.79
        n.position=V(R*cos(a),h+1.473*sin(a*1.72),.754*R*sin(a)-4)
        n.rotation=Q(-8*cos(a*1.72),deg(math.atan(-sin(a),.754*cos(a))),-11.4*sin(a+.8))
    end
    for j,n in ipairs(L.schools) do
        local a=t*(.241-.037*(j%3))+j*2.41
        local r=7.91+j*.84
        local x,z=cos(a)*r,sin(a)*r*.76-1.8
        local y=7.1+(j%4)*2.73+sin(a*2.08)*1.461
        -- Schools lift over the station frontage and dive on the far side.
        y=y+max(0,-sin(a))^3*max(0,12.4-y)
        local loc=V(x,y,z)
        local away=loc-L.whale.position
        local f=L.whale.enabled and max(0.,1.-away:Length()/7) or 0.
        local delta=loc-sub
        local evade=max(0.,1.-delta:Length()/9.4)
        local escape=delta:Length()>.02 and delta:Normalized() or V(0,1,0)
        n.position=loc+V(0,-2.4*f+evade*1.2,0)+escape*(4.3*evade)
        n.rotation=Q(7*cos(a*2.08),deg(math.atan(-sin(a),.76*cos(a))),12*cos(2.71*a))
    end
end
function L.update(W,g,s,t,active)
    if not active then
        if L.root and L.root.enabled then
            L.root.enabled=false
            O.body:SetMediumAbsorption(L.absorption)
            O.body:SetMediumScattering(L.scattering)
            O.body:SetMediumPhaseG(L.phase)
        end
        return
    end
    local id=g.dive.index
    if not L.root or not L.root.enabled or L.index~=id then L.launch(W,W.sites[id],id) end
    local light=min(1,s.dayMix*.94+s.golden*.37)*(1-s.weather*.82)
    local pos=W.cam.position
    local tide=Variant(V(t,light,id))
    L.reef:SetShaderParameter("tide",tide)
    L.salvage:SetShaderParameter("tide",tide)
    L.reef:SetShaderParameter("drift",Variant(V(.383+.14*sin(t*.751),.221*cos(t*.6),1)))
    L.manta:SetShaderParameter("tide",Variant(V(t,light,1)))
    L.skin:SetShaderParameter("tide",Variant(V(t,light,2)))
    L.shoal:SetShaderParameter("tide",Variant(V(t,light,0)))
    local eye=Variant(pos)
    L.skin:SetShaderParameter("sub",eye);L.reef:SetShaderParameter("sub",eye);L.manta:SetShaderParameter("sub",eye);L.shoal:SetShaderParameter("sub",eye)
    creatures(t,pos-L.root.position)
end
-- Semi-implicit integration about neutral buoyancy. SI units, effective mass includes added water.
local function current(x,y,z,t)
    local a=.097*z+.61*t
    local wave=math.exp(.216*y)
    return .227*sin(.11*z+.271*t)+.43*cos(a)*wave+.118,.127*wave*sin(a),.166*cos(.097*x-.23*t)
end
function L.propulsion(W,q,b,k,dt)
    if not L.root or L.index~=q.index or not L.root.enabled then L.launch(W,b,q.index) end
    q.vx,q.vy,q.vz=q.vx or 0,q.vy or 0,q.vz or 0
    local yaw=rad(q.yaw)
    local helm=(k.up and 1 or 0)-(k.down and 1 or 0)
    local dive=(k.brake and 1 or 0)-(k.deeper and 1 or 0)
    local n=max(1,math.ceil(dt/.016))
    local h=dt/n
    local mass,rho=142,1025
    for step=1,n do
        local x,z=q.x-b.x,q.z-b.z
        local cx,cy,cz=current(x,q.y,z,W.t+h*step)
        local ax,ay,az=q.vx-cx,q.vy-cy,q.vz-cz
        -- Water-relative quadratic drag, plus a station-keeping damper when thrusters are released.
        local f=.5*rho*.108*sqrt(ax*ax+az*az)
        local thrust=2770*helm
        local damping=helm==0 and 496 or 19
        q.vx=q.vx+(sin(yaw)*thrust-f*ax-damping*q.vx)*h/mass
        q.vz=q.vz+(cos(yaw)*thrust-f*az-damping*q.vz)*h/mass
        local buoyancy=(rho*.1194-122.385)*9.81
        q.vy=q.vy+(buoyancy+2510*dive-.5*rho*.147*ay*math.abs(ay)-(dive==0 and 684 or 15)*q.vy)*h/mass
        local u,v=x+h*q.vx,z+h*q.vz
        local y=max(-26.2,min(-1.65,q.y+h*q.vy))
        local function obstacle(px,pz,r,top)
            local dx,dz=u-px,v-pz;local d=sqrt(dx*dx+dz*dz)
            if d>=r or y>=top then return end
            if q.y>=top-.02 then y=top;q.vy=max(0,q.vy);return end
            if d<.0001 then dx=1;dz=0;d=1 end
            dx,dz=dx/d,dz/d
            local speed=min(0,q.vx*dx+q.vz*dz)
            u=u+(r-d)*dx;v=v+(r-d)*dz
            q.vx=q.vx-1.021*dx*speed;q.vz=q.vz-1.021*dz*speed
        end
        for _,f in ipairs(L.blocks) do obstacle(f.x,f.z,f.r+.58,f.top-27.28) end
        if q.index==1 then
            obstacle(-16,13,5,-6.8);obstacle(12,11,5,-6.8)
        end
        obstacle(0,0,4.52,1)
        -- The canopy, turbine stacks and glasshouse rise above the old cabin roof.
        local roof=({-15.41,-14.16,-15.14,-15.06})[q.index]
        obstacle(max(-8.21,min(8.21,u)),0,4.91,roof)
        if L.whale.enabled then
            local along=L.whale.rotation*V(0,0,1)
            local c=L.whale.position
            local a=max(-4.3,min(4.35,(u-c.x)*along.x+(v-c.z)*along.z))
            local p=c+along*a
            local delta=V(u-p.x,y+28-p.y,v-p.z)
            if delta:Length()<2.19 and delta:Length()>.0001 then
                local projected=p+delta:Normalized()*2.19
                u,v,y=projected.x,projected.z,projected.y-28
            end
        end
        local d=sqrt(u*u+v*v)
        if d>42.85 then u=u*42.85/d;v=v*42.85/d;q.vx=0;q.vz=0 end
        local floor=bed(u,v)-26.88
        if y<floor then y=floor;q.vy=max(0,q.vy) end
        if y>=-1.65 then q.vy=min(0,q.vy) end
        q.x,q.z,q.y=b.x+u,b.z+v,y
    end
    q.speed=sqrt(q.vx*q.vx+q.vy*q.vy+q.vz*q.vz)
end
return L
