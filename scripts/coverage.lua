local W=require("archipelago")
local A=require("atmosphere")
local E=require("echo")
local C=require("cast")
local V=Vector3
local R={}
-- Sample the unmodified Runtime time step, away from captures and shader warm-up.
local function testGallery(r,g,i,dt)
    if i==1 then
        if g.showOnly then
            assert(g.mode=="photo" and not g.path and g.photo.index==1)
            g:step(.02,{photo=true});assert(g.mode=="play" and not g.path)
            print("TIDE standalone OK")
        else g:step(.015,{skip=true}) end
        g:reset();g.mode="play";g:guide()
        r.saved={g.x,g.z,g.clock,A.tod,g.hide}
        require("gallery").enter(g,true);assert(g.mode=="photo")
    end
    local blocks={"helm","portrait","cloud","rain"}
    local j=1+(i-1)//202
    local f=(i-1)%202
    if j<=#blocks then
        if f==0 then
            r.timing={}
            if j==2 then g:step(.016,{toggle=true});g:step(.016,{toggle=true});assert(g.photo.index==5)
            elseif j==3 then for n=1,3 do g:step(.016,{preset=true}) end;assert(g.photo.native)
            elseif j==4 then
                for n=1,require("gallery").viewCount-7 do g:step(.016,{preset=true}) end
                assert(g.photo.index==1)
                g:step(.016,{weather=true});g:step(.016,{weather=true,auto=true});assert(g.photo.auto and g.photo.rain>.8)
            end
        end
        if f==43 then r:capture("demo"..j) end
        if f>=82 then r.timing[#r.timing+1]=r.raw end
        if f==201 then
            local a=r.timing;table.sort(a)
            local s=0;for _,x in ipairs(a) do s=s+x end
            print("TIDE bench",blocks[j],#a,#a/s,a[60]*1000,a[114]*1000,a[120]*1000,renderer:GetNumBatches(),renderer:GetNumPrimitives())
        end
        g:step(dt,{});return
    end
    local p=g.photo
    g:step(dt,{setting=true,toggle=true,hour=true,still=true,hide=true,drag=true,dx=14,dy=3,up=true,rise=true,wheel=1})
    assert(p.disabled.focus and p.still and g.hide and p.tod==5.85 and p.fov==32)
    g:step(dt,{native=true,hide=true});assert(p.native)
    for n=1,#require("gallery").features-1 do g:step(.01,{setting=true});g:step(.01,{toggle=true}) end
    g:step(dt,{photo=true})
    assert(g.mode=="play" and g.x==r.saved[1] and g.z==r.saved[2] and g.clock==r.saved[3] and A.tod==r.saved[4] and g.hide==r.saved[5])
    assert(not A.air.enabled and not A.layer.enabled and not A.dry and not W.flatWake and not W.flatSea and not W.simpleHull and not W.dof.enabled and A.zone.autoExposureForceTarget)
    r:report();print("TIDE gallery complete",i);engine:Exit()
end
-- Edited 24 fps performance reel. Cuts place the boat at the next encounter.
-- All shots are rendered through the game camera, UI, dialogue and weather.
local function reel(r,g,i)
    if i>1 then r:capture(string.format("film%04d",i-1),true) end
    if i>1932 then print("TIDE reel complete",i-1);engine:Exit();return end
    local t=1/24
    if i==1 then
        -- The archived 24 fps reel is timed to the long studio recordings.
        g.path=nil;g.calls=require("lines");g:embark()
        assert(g.episode==1 and g.chapter==1)
    end
    if i<=433 then
        g:step(i==1 and .001 or t,{})
    elseif i<=529 then
        if i==434 then
            E.exit(g);g.x=0;g.z=0;g.speed=10;g.yaw=353;g.zoom=16
            A.tod=17.48;g:guide()
        end
        g:step(t,{up=true,fast=i<477,left=i>485 and i<492,scan=i==472})
    elseif i<=613 then
        if i==530 then
            g.x=-47;g.z=113;g.speed=0;g:step(t,{use=true});assert(g.mode=="knock")
        end
        g:step(t,{pick=(i==577 or i==589) and 1 or i==613 and 2 or nil})
    elseif i<=697 then
        if i==614 then
            assert(g.chapter==2);E.exit(g);g.x=-126;g.z=252;g.speed=0
            g:step(t,{use=true});assert(g.mode=="sync")
        end
        g:step(t,{use=g.window})
    elseif i<=769 then
        if i==698 then
            assert(g.syncCount==2);E.exit(g);g.chapter=3;g.x=-35;g.z=360;g.yaw=0
            A.weather=.24;A.weatherTarget=.24;A.wet=.56
            g.hide=true
        end
        local u=(i-698)/72
        W.cam.position=V(-24-6*u,2.89+1.32*u,365+5*u);W.cam:LookAt(V(-36,2.58,382));W.eye.fov=38
        W.tick(t,g)
    elseif i<=1107 then
        if i==770 then
            g:step(t,{use=true});assert(g.episode==4)
        end
        g:step(i==770 and .001 or t,{})
    elseif i<=1227 then
        if i==1108 then
            E.exit(g);g.x=4;g.z=291;g.yaw=180;g.speed=15;g.zoom=26
            g.clock=29.1;A.weather=.1;A.wet=.29;g:guide()
        end
        g:step(t,{up=true,fast=true})
    elseif i<=1296 then
        if i==1228 then
            assert(g.chapter==5);g.x=-36;g.z=8;g.speed=0
            g:step(t,{use=true});assert(g.mode=="seed")
        end
        g:step(t,{})
    elseif i<=1736 then
        if i==1297 then
            g:step(t,{pick=1});assert(g.episode==5)
        end
        g:step(i==1297 and .001 or t,{})
    elseif i<=1860 then
        if i==1737 then
            g:step(t,{});assert(g.mode=="epilogue");A.tod=17.38
        end
        g:step(t,{})
    else
        if i==1861 then C.hide(W);g.mode="film";g.cut=7;g.movie=38;g.fade=0;g.sub="" end
        g.fade=math.min(1,math.max(0,(i-1912)/20))
        W.cam.position=V(-9,6.5+(i-1860)*.041,-30);W.cam:LookAt(V(4,19,109));W.eye.fov=55
        W.tick(t,g)
    end
    if i%120==0 then print("TIDE reel",i,g.mode,g.chapter) end
end
function R.frame(r,g,i,dt)
    if r.mode=="-storyfilm" then reel(r,g,i);return end
    if r.mode=="-screen" then testGallery(r,g,i,dt);return end
    if r.mode=="-pairs" then require("gallery").capture(r,g,i);return end
    local j=math.floor((i-1)/46)+1
    local t=(i-1)%46
    if i==1 then g:step(.02,{skip=true});g:reset();g.mode="play";g:guide();g.track=1;g.calls=require("lines") end
    if j<=3 then
        local id=({1,2,3})[j]
        local row=g.calls[id].lines[({3,1,3})[j]]
        g.mode="dialogue";g.episode=id;g.chapter=id;g.lineTime=row[4]+.99+t*.003
        g:step(.016,{})
    elseif j<=9 then
        if t==0 then
            E.exit(g)
            g.chapter=({1,2,2,3,4,5})[j-3]
            local b=E.target(g);g.x=b.x+4;g.z=b.z-23;g.speed=0;g.yaw=0
            if j==4 or j==5 or j==6 then
                g:step(.016,{use=true})
                if j==6 then g.syncCount=2 end
            else
                A.weather=.16;A.weatherTarget=.16;A.wet=.22
                if j==7 then g.x=-35;g.z=358
                elseif j==8 then g.x=3;g.z=272;g.yaw=180;g.zoom=27;g.speed=12
                else g.x=-35;g.z=-18;g.zoom=25 end
            end
        end
        g:step(.025,{})
    elseif j==10 then
        if t==0 then g.chapter=6;g.seed=1;g.track=0;g.mode="seed";g:step(.016,{pick=1}) end
        g:step(.025,{})
    else print("TIDE takes complete");engine:Exit();return end
    if t==45 then r:capture("take"..j) end
end
return R
