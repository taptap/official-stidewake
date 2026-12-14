-- In-engine underwater walk-through and comparison cameras. Positions relative to each buoy.
local W,A,V=require("archipelago"),require("atmosphere"),Vector3
local B={}
-- Buoy, eye XYZ, target XYZ, vertical FOV, hour, animation time, optional lamp (0 = off).
---@type number[][]
local shots={
    {1,-10,-17,-22,1,-20.7,0,56,15.45,4.3},
    {1,4,-24.8,-16.85,-.7,-20.5,.0,63,14.12,7.7},
    {1,-4,-15,-4,18,-23,-11,58,14.4,5.7},
    {1,4,-22,-12,-6,-6,12,68,13.4,9.2},
    {2,1,-19.4,-26,4,-18,2,62,13.8,3.46},
    {3,-8,-20.4,-23,1,-20.6,-2,62,15.2,5.8},
    {4,5,-20.9,-26,.0,-17.85,-1,57,12.9,7.38},
    {1,1.24,-24.2,-14.37,6.6,-24.59,-11.18,51,13.9,9.76},
    {1,-7,-18,-19,2,-20.1,2,61,20.8,2.4},
    {1,-3,-9.7,-24,0,-23,0,61,17.48,2.6},
    {1,5.4,-18.61,-24,3,-11.97,-9,55,14.7,11.94},
    {3,3.47,-14.1,-11.16,-3,-8.8,19.1,68,14.43,14.817},
    {1,14,-15,-22,-3,-9,-8,47,13.73,7.04},
    {1,-5,-17.9,-19,11,-10.31,-9,59,14,13.24},
    {1,-6,-16.9,-21.61,-4,-13,-7,57,15.48,5.1},
    {1,4,-24,-9,-9,-16,9,63,13.74,16.22},
    {1,1.1,-15.7,-22,7,-10.47,-8,49,15.1,12.86},
    {1,-3,-15,-22,6,-10.9,-8.5,47,12.97,12.12},
    {1,-4,-16,-21,-6,-10,-8,51,15.9,4.32},
    {1,8,-14.5,-21,2,-11,-10,54,12.8,7.17},
    {1,7,-16,-22,-3.5,-10,-8,50,15.4,5.81},
    {2,-7.8,-22.86,-17.6,1,-19.29,1,56,14.29,9.841},
    {4,-7.3,-22.56,-17.9,1,-19.34,-1,55,15.6,4.577},
    {1,5.5,-21.87,-17.8,-3,-20.39,-1,57,14.12,15.1},
    {1,2,-14.63,-.1,-.8,-9.84,-10.7,67,12.87,8.02},
    {1,2,-15,-25,8.53,-11.32,-6.03,44,13.27,14.34},
    {1,-4.4,-15,-20,8,-11,-7,51,13.77,14.66},
    {1,2.1,-14.2,-20.4,2.44,-11.99,-12,49,18.1,9.03},
    {1,-2,-15.4,-22,-7.7,-10.52,-7,54,14.6,2.89},
    {1,-7.6,-17.5,-15.7,1.6,-18.81,-1,51,17.2,9.03},
    {1,-6.2,-17.12,-14.73,1.1,-19.3,-1.2,51,18.14,9.03},
    {3,6.47,-20.13,-18.7,-2.1,-19.51,0,57,13.4,7.43},
    {1,-2.75,-22.8,-14.9,-2.11,-27.3,-7.,64,13.2,3.8,0},
    {1,1.91,-24.29,-13.69,6.6,-24.59,-11.18,50.16,23,10.9,0}}
B.shots=shots
local function place(g,v,t,dark)
    local b=W.sites[v[1]]
    local o=V(b.x,0,b.z)
    A.tod=v[9];A.weather=0;A.weatherTarget=0;A.wet=0
    g.mode="dive";g.submerged=true;g.hide=true;g.dive={index=v[1],life=88,dark=dark or v[11]==0}
    g.x=b.x+24;g.z=b.z+8;g.speed=0
    W.cam.position=o+V(v[2],v[3],v[4]);W.cam:LookAt(o+V(v[5],v[6],v[7]));W.eye.fov=v[8]
    W.t=t;W.tick(0,g)
end
---@type [string,number[]?][]
local comparisons={
    {"focuswater",shots[33]},
    {"searchlight",shots[8]}, {"shaftdepth",shots[2]}, {"absorption",shots[5]},
    {"shafts",{1,-12,-15.8,-20.1,1,-20.87,0,54,17.8,3.8}}}
local function pairsAtSea(r,g,i)
    local j=(i-1)//90+1
    local frames=(i-1)%90
    local on=frames>=45
    local condition=comparisons[j]
    if not condition then print("TIDE seapairs complete");engine:Exit();return end
    local key,v=condition[1],assert(condition[2])
    local O=require("ocean")
    local focus=Variant(key=="focuswater" and not on and 0. or 1.)
    O.caustic:SetShaderParameter("modulation",focus)
    W.sunshafts:SetShaderParameter("focus_gain",focus)
    W.sunshafts:SetShaderParameter("beam_gain",Variant(key=="shaftdepth" and not on and 0. or 1.))
    place(g,v,v[10],key=="searchlight" and not on)
    if key=="shafts" and not on then W.screen.enabled=false;W.drift.enabled=false end
    if key=="absorption" then
        if frames==0 then
            r.absorption=O.body:GetMediumAbsorption()
            O.body:SetMediumAbsorption(V(.008,.008,.008))
        elseif frames==45 then O.body:SetMediumAbsorption(r.absorption) end
    end
    if frames==44 or frames==89 then
        assert(renderer:GetViewport(0):GetWaterState():IsUnderwater())
        r:capture(key..(on and "_on" or "_off"))
        print("TIDE marinepair",key,on,renderer:GetNumBatches(),renderer:GetNumPrimitives())
    end
end
-- Fixed timestep for video capture. Transit between distant buoys is edited out.
---@type [integer,integer,number,number,number,number][]
local sequence={
    {2,78,-1.08,.34,1.17,6.11},
    {25,108,-2.18,-1.3,-.97,5.57},
    {22,64,1.57,.65,1.75,7.32},
    {32,64,-1.11,-.75,1.64,5.91},
    {23,64,1.18,.89,.94,2.43},
    {33,84,1.61,-.89,1.12,2.17},
    -- Continue the same dolly across the cut from sunlit reef to night dive.
    {8,54,.67,-.09,.68,8.45},
    {34,60,.67,-.09,.68,10.7},
    {31,72,-.74,-.35,.68,7.53},
    {9,72,.65,.11,1.36,.43}}
local function film(r,g,i)
    -- Let the sky capture settle after a time jump. During Update the desktop
    -- screenshot contains the view submitted two updates earlier.
    local warmup,delay=16,2
    local first,f=1,i-1-warmup
    for j,c in ipairs(sequence) do
        if f<c[2]+delay then
            if f>=delay then r:capture(string.format("film%04d",first+f-delay),true) end
            if f>=c[2] then return end
            if f==0 then print("TIDE descent",first,j,c[1]) end
            f=math.max(0,f)
            local u=f/c[2]-.5
            ---@type number[]
            local v={table.unpack(shots[c[1]])}
            v[2]=v[2]+c[3]*u;v[3]=v[3]+c[4]*u;v[4]=v[4]+c[5]*u
            v[8]=v[8]-.84*u
            if j==2 then v[5]=v[5]+4.65*u end
            place(g,v,c[6]+f/24)
            return
        end
        first=first+c[2]
        f=f-c[2]-warmup-delay
    end
    print("TIDE seafilm complete",first-1);engine:Exit()
end
local function trial(r,g,i)
    if i==1 then
        assert(g.mode=="photo" and not g.path and g.photo.reefIndex==1 and g.showOnly)
    end
    if i<=8*22 then
        local phase=(i-1)%22
        local index=1+(i-1)//22
        g:step(.02,{reef=phase==0 and i>1,lamp=phase==6 or phase==11})
        assert(g.photo.reefIndex==index)
        assert((not not g.photo.proxy.dive.dark)==(phase>=6 and phase<11))
        if phase==21 then
            assert(renderer:GetViewport(0):GetWaterState():IsUnderwater())
            assert(W.submix.gain>.1)
            local coast=require("littoral")
            ---@param node Node
            local function checkTide(node,tag)
                local tide=node:GetComponent("StaticModel"):GetMaterial(0):GetShaderParameter("tide"):GetVector3()
                assert(math.abs(tide.x-g.photo.seaTime)<.0001 and tide.z==tag,node.name)
                if index==7 then assert(tide.y<.05,node.name) end
            end
            checkTide(coast.coral[1],coast.index)
            checkTide(coast.whale,2)
            checkTide(coast.schools[1],0)
            checkTide(coast.mantas[1],1)
            checkTide(coast.annex[coast.index],coast.index)
            print("TIDE subview",index,g.photo.proxy.dive.index)
            if index==1 or index==2 then r:capture("deepview"..index) end
        end
        return
    end
    if i==177 then
        g:step(.02,{photo=true})
        assert(g.mode=="play" and not g.path and not require("littoral").root.enabled)
        g:reset();g:guide()
    end
    local j=1+(i-177)//234
    local f=(i-177)%234
    if j>4 then
        assert(g.archive==15)
        local body=require("ocean").body
        local absorption,scattering,phase=body:GetMediumAbsorption(),body:GetMediumScattering(),body:GetMediumPhaseG()
        local rain=assert(cache:GetResource("Material","Effects/Rain/Rain.material"))
        A.weather=1;A.weatherTarget=1
        local b=W.sites[1];g.x=b.x;g.z=b.z-18;g:step(.04,{dive=true})
        g:step(.04,{})
        assert(W.cam.position.y<0 and rain:GetShaderParameter("rain_level"):GetFloat()==0)
        assert(body:GetMediumAbsorption().x>absorption.x)
        g.dive.life=.01;g:step(.04,{})
        assert(g.mode=="play" and not W.diver.enabled and W.submix.gain==0)
        assert(W.cam.position.y>0 and rain:GetShaderParameter("rain_level"):GetFloat()>0)
        assert(body:GetMediumAbsorption():Equals(absorption) and body:GetMediumScattering():Equals(scattering))
        assert(body:GetMediumPhaseG()==phase and not W.screen.enabled and not W.drift.enabled)
        print("TIDE seacheck complete",g.archive,i)
        engine:Exit();return
    end
    local b=W.sites[j]
    if f==0 then
        g.x=b.x-1.6;g.z=b.z-21.8;g.speed=0;g.mode="play"
        A.tod=({14.25,15.8,12.98,18.01})[j]
        A.weather=.0;A.weatherTarget=0
        g:step(.04,{dive=true})
        assert(g.mode=="dive" and g.dive.index==j)
        r.speeds={};r.perf={}
    elseif f==233 then
        g:step(.04,{dive=true})
        assert(g.mode=="play" and not require("littoral").root.enabled)
        print("TIDE dock",j,g.archive)
    else
        g:step(.04,{deeper=f<=76,up=f>57 and f<=83,use=f==203,lamp=f==177 or f==189,drag=f==211,dy=-77,dx=33})
        local q=g.dive
        if f==4 or f==52 or f==83 or f==87 or f==123 then r.speeds[f]=q.speed end
        if f==128 then
            local s=renderer:GetViewport(0):GetWaterState()
            assert(s:IsValid() and s:IsUnderwater() and q.range<16 and s:GetImmersionDepth()>17)
            print("TIDE watercheck",j,q.range,s:GetImmersionDepth(),r.speeds[4],r.speeds[52],r.speeds[83],r.speeds[87],r.speeds[123])
            assert(r.speeds[4]<r.speeds[52] and r.speeds[83]>r.speeds[87] and r.speeds[87]>r.speeds[123])
        end
        if f>55 and f<=175 then r.perf[#r.perf+1]=r.raw end
        if f==175 then
            local a,total=r.perf,0
            table.sort(a)
            for _,v in ipairs(a) do total=total+v end
            assert(#a==120)
            print("TIDE subfps",j,#a,#a/total,a[60]*1000,a[114]*1000,a[120]*1000,renderer:GetNumBatches(),renderer:GetNumPrimitives())
            r:capture("rov"..j)
        end
        if f==178 then assert(W.subLight.brightness==0) end
        if f==199 then assert(W.subLight.brightness>0) end
        if f==208 then assert((g.archive & (1<<(j-1)))~=0);r:capture("logbook"..j) end
        if f==221 then
            -- Place a separate moving test sphere just inside the west cliff.
            local coast=require("littoral")
            ---@type {feature:{n:Node}, r:number, top:number}
            local block=coast.blocks[1]
            local center=block.feature.n.position
            local q0={index=j,x=b.x+center.x+block.r,z=b.z+center.z,
                y=block.top-28.5,yaw=-90,vx=-3.3,vy=0,vz=0}
            coast.propulsion(W,q0,b,{up=true},.016)
            local dx,dz=q0.x-b.x-center.x,q0.z-b.z-center.z
            local gap=math.sqrt(dx*dx+dz*dz)-block.r
            assert(gap>.57 and q0.vx>-.01)
            print("TIDE hull clearance",j,gap,q0.vx)
        end
    end
end
function B.frame(r,g,i,dt)
    if r.mode=="-seacheck" then trial(r,g,i);return end
    if i==1 then
        g.path=nil;g:step(.02,{skip=true});g:reset();g:guide()
        W.dof.enabled=false;g.fade=0;g.mode="play";g.cut=nil
    end
    if r.mode=="-seapairs" then pairsAtSea(r,g,i);return end
    if r.mode=="-seafilm" then film(r,g,i);return end
    local j=math.floor((i-1)/37)+1
    local v=shots[j]
    if not v then print("TIDE reef complete");engine:Exit();return end
    place(g,v,v[10])
    if i%37==0 then
        local s=renderer:GetViewport(0):GetWaterState()
        print("TIDE reef",j,s:IsUnderwater(),s:GetImmersionDepth(),renderer:GetNumBatches(),renderer:GetNumPrimitives())
        r:capture("reef"..j)
    end
end
return B
