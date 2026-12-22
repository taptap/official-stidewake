-- Opt-in local capture and closed-loop input replay. Never use the player's save.
local W=require("archipelago")
local A=require("atmosphere")
local R={};R.__index=R
function R.new(mode,dir)
    return setmetatable({mode=mode,dir=dir,i=-45,elapsed=0},R)
end
function R:capture(key,jpg)
    local im=Image()
    assert(graphics:TakeScreenShot(im))
    if jpg then assert(im:SaveJPG(self.dir.."/"..key..".jpg",95))
    else assert(im:SavePNG(self.dir.."/"..key..".png")) end
end
function R:report()
    local z=A.zone
    local s=renderer:GetTemporalShadowStaticCacheStatistics()
    local path=renderer:GetViewport(0):GetRenderPath()
    local tags={}
    for i=0,path:GetNumCommands()-1 do
        local cmd=path:GetCommand(i)
        if cmd.enabled and cmd.tag~="" then tags[cmd.tag]=true end
    end
    print("TIDE pipeline",cjson.encode(tags))
    print("TIDE params",renderer:GetHDRRendering(),z:GetSSREnabled(),z:GetSSGIEnabled(),z:GetSSGIQuality(),z:GetSSAOIntensity(),z:GetMotionBlurEnabled(),z:GetBloomMode(),z:GetVolumetricFogEnabled(),renderer:GetVolumetricFogFroxelEnabled())
    print("TIDE shadow",s.x,s.y,s.z,s.w,"batches",renderer:GetNumBatches(),"primitives",renderer:GetNumPrimitives(),"size",graphics.width,graphics.height)
end
-- Fixed-step boat motion for before/after comparisons. Keep the engine FFT
-- clock live. The first three framesets use the same continuous trajectory.
local function wakeShots(r,g,i)
    local V=Vector3
    if i==1 then
        g.path=nil;g:start(false);g.hide=true
        g.x,g.z=0,-59
        A.weather=0;A.weatherTarget=0;A.tod=16.6
    end
    local dt=1/30
    -- TakeScreenShot returns the completed back buffer. Discard the black
    -- transition left by the prologue while the first camera settles.
    if r.mode=="-wakefilm" and i>5 then r:capture(string.format("wake%04d",i-5),true) end
    g.speed=math.max(0,20-math.max(0,i-128)*1.1)
    g.yaw=math.max(0,math.min(74,i-65))*1.04
    g.bank=i>65 and i<139 and 5 or 0
    if i>225 then
        if i==226 then g.x,g.z=0,-58 end
        g.yaw=0;g.speed=22
        A.tod=17.38
    end
    local face=Quaternion(0,g.yaw,0)
    local d=face*V(0,0,g.speed*dt)
    g.x,g.z=g.x+d.x,g.z+d.z
    local o=V(g.x,0,g.z)
    local eye,target,fov
    if i<=57 then
        eye=o+V(7.4,3.1,10.2);target=o+V(.62,.98,2.2);fov=37
    elseif i<=185 then
        eye=o+V(-16,30,-24);target=o+V(-9,0,-6);fov=54
    elseif i<=225 then
        eye=V(-37,13,9);target=V(-43,18,31);fov=42
        A.tod=17.39
    elseif i<=312 then
        eye=o+V(7.1,4.24,-14.6);target=o+V(.1,1.33,-1.94);fov=44
    else
        print("TIDE wake complete");engine:Exit();return
    end
    W.cam.position=eye;W.cam:LookAt(target);W.eye.fov=fov
    W.tick(dt,g)
    if i==57 then r:capture("bow");r:report()
    elseif i==128 then r:capture("turn")
    elseif i==185 then r:capture("stop")
    elseif i==225 then r:capture("sails")
    elseif i==312 then r:capture("stern") end
end
-- A slow screenshot readback must not accelerate waves relative to the hull.
-- In this capture mode only, the scene and photo proxy share a 30 Hz step.
local function trialFilm(r,g,i)
    local step=1/30
    W.scene:Update(step)
    if i<=0 then g:step(0,{});return end
    if i==1 then
        g.path=nil;g:start(false);require("gallery").enter(g);g.hide=true
        r.seaStart=require("ocean").world:GetTime()
    end
    -- The back buffer is two updates behind on the desktop deferred path.
    if i>=3 then r:capture(string.format("sea%04d",i-2),true) end
    if i==482 then
        print("TIDE sea complete",i-2,require("ocean").world:GetTime()-r.seaStart)
        engine:Exit();return
    end
    g:step(step,{trial=i==1})
end
function R:frame(g,dt)
    self.i=self.i+1
    local i=self.i
    if self.mode=="-trialfilm" then
        local ok,msg=pcall(trialFilm,self,g,i)
        if not ok then print("TIDE FAILED",msg);engine:Exit() end
        return
    end
    if i<=0 then g:step(0,{});return end
    if self.mode=="-wake" or self.mode=="-wakefilm" then
        local ok,msg=pcall(wakeShots,self,g,i)
        if not ok then print("TIDE FAILED",msg);engine:Exit() end
        return
    end
    if self.mode=="-reef" or self.mode=="-seafilm" or self.mode=="-seacheck" or self.mode=="-seapairs" then
        local ok,msg=pcall(require("bathyscope").frame,self,g,i,dt)
        if not ok then print("TIDE FAILED",msg);engine:Exit() end
        return
    end
    if self.mode=="-echo" then local ok,msg=pcall(self.echo,self,g,dt);if not ok then print("TIDE FAILED",msg);engine:Exit() end;return end
    if self.mode=="-takes" or self.mode=="-screen" or self.mode=="-pairs" or self.mode=="-storyfilm" then
        local ok,msg=pcall(require("coverage").frame,self,g,i,dt)
        if not ok then print("TIDE FAILED",msg);engine:Exit() end
        return
    end
    if self.mode=="-cast" then
        local cast=require("cast")
        local V=Vector3
        g.hide=true;g.x=0;g.z=0
        local shots={
            {0,.64,{}},{1,1.25,{eye=V(-1.29,1.9,-5.37),smile=.8,jaw=.33,lift=.5}},
            {0,2.14,{listen=1,gaze=.68,jaw=.57,brow=.45}},{1,2.76,{listen=1,gaze=-.64,brow=-.42,eye=V(3.8,2.55,-5.17)}},
            {0,1.412,{eye=V(.09,1.97,-4.18),smile=.8,blink=1}},{1,5.2,{eye=V(-2.34,2.13,-8.53),fov=44,reach=1,jaw=.21}},
            {0,4.7,{eye=V(3.45,2.47,-5.75),lift=.43,smile=-.27,gaze=-.43}},{0,5.4,{eye=V(-.61,2.073,-4.61),smile=.73,up=.13}}}
        local j=math.floor((i-1)/33)+1;local row=shots[j]
        if not row then print("TIDE cast complete",LIGHT_RECT,cast.key.lightType);engine:Exit();return end
        A.tod=17.47
        W.tick(.016,g);cast.shot(W,g,row[1],row[2],row[3])
        local a=cast.crew[row[1]]
        if a.rig and (row[3].listen or row[3].reach) then
            local s=a.s
            local target=row[3].listen and a.head.worldPosition or a.node:LocalToWorld(V(0,-3.362,-3.17))
            local distance=a[s].tip.worldPosition:DistanceToPoint(target)
            assert(distance<(row[3].listen and 1.2 or .25),"missed gesture "..j..": "..distance)
        end
        if i%33==0 then self:capture("act"..j) end
        return
    end
    if self.mode=="-studio" then
        local v=Vector3
        local j=math.floor((i-1)/54)+1
        local cams={
            {"deck",v(-5.65,3.93,-9.05),v(.06,1.51,-.75),32,16.3},
            {"bow",v(6.75,2.28,10.55),v(0,1.42,.46),32,17.1},
            {"coast",v(.6,5.38,-19),v(0,5.5,8),59,17.48},
            {"speed",v(7,3.44,-12.6),v(0,2.7,0),47,17.42},
            {"rain",v(7.55,2.55,10),v(-.2,1.55,1),34,16.4},
            {"port",v(-6,5,1),v(-42,10,39),38,17.48},
            {"wide",v(-11,2,95),v(-27,45,332),44,17.4},
            {"blue",v(4,3.88,-14),v(0,3.9,4),48,18.63},
            {"hero",v(-5.71,4.07,-12.71),v(.51,2.181,-1.096),36,17.45},
            {"horizon",v(-5.65,3.61,-14.13),v(.34,3.18,-.91),43,17.41},
            {"lights",v(5.72,3.62,-12.5),v(-1.07,2.54,-.75),40,18.03}}
        local s=cams[j]
        if not s then print("TIDE studio complete");engine:Exit();return end
        g.hide=true;g.submerged=false;g.speed=(j==4 or j==5 or j>=9) and 24 or 0
        W.cam.position=s[2];W.cam:LookAt(s[3]);W.eye.fov=s[4]
        A.tod=s[5];A.weather=j==5 and .8 or 0;A.weatherTarget=A.weather;A.wet=A.weather
        W.tick(1/48,g)
        if i%54==0 then self:capture(s[1]) end
        return
    end
    if self.mode=="-plunge" then
        if i==1 then g:step(.02,{skip=true});g:reset();g:guide();g.x=10;g.z=157;g:step(.05,{dive=true}) end
        g:step(.05,{deeper=i<57,up=i<17})
        if i%40==0 then
            local s=renderer:GetViewport(0):GetWaterState()
            local b=require("ocean").body
            print("TIDE domain",b:Contains(W.cam.position),b.enabled,b:GetMaterialSlot(),s:GetBody()==b,WATER_NO_DOMAIN,WATER_QUERY_UNKNOWN)
            print("TIDE water",s:IsSupported(),s:IsValid(),s:IsUnderwater(),s:GetImmersionDepth(),s:GetStatus(),s:GetLastError(),s:IsWaterlineActive())
        end
        if i==120 then self:capture("depth");engine:Exit() end
        return
    end
    if self.mode=="-master" then
        if i>1 then self:capture(string.format("film%04d",i-1),true) end
        if i>960 then print("TIDE master complete");engine:Exit();return end
        g:step(1/24,{})
        if i%120==0 then print("TIDE frame",i) end
        return
    elseif self.mode=="-trials" then local ok,e=pcall(self.trials,self,g,dt);if not ok then print("TIDE FAILED",e);engine:Exit() end;return end
    if i<=210 then
        local j=math.floor((i-1)/30)
        g.movie=j*6+2.48+(i%30)*.001
        g:step(1/60,{})
        if i%30==0 then self:capture("cut"..j) end
        if i==30 then self:report() end
    elseif i==211 then g:step(.016,{skip=true});g:reset();g:guide()
    elseif i<280 then g:step(.016,{up=i>236,scan=i==237})
    elseif i==280 then self:capture("helm");self:report();g:step(.016,{map=true})
    elseif i==292 then self:capture("map");print("TIDE rushes complete");engine:Exit() end
end
-- Plan around solid geometry on a coarse grid. The driver only supplies player
-- actions, including steering, brake and E. Film and QA use separate save data.
local function clear(x,z,tx,tz)
    local dx,dz=tx-x,tz-z
    for _,b in ipairs(W.blocks) do
        if b.r>0 then
            local k=math.max(0,math.min(1,((b.x-x)*dx+(b.z-z)*dz)/math.max(.001,dx*dx+dz*dz)))
            if (x+k*dx-b.x)^2+(z+k*dz-b.z)^2<(b.r+6.1)^2 then return false end
        end
    end
    return true
end
local function route(g,b,tol)
    local open={{x=g.x,z=g.z}};local seen={};local head=1
    local endNode
    while head<=#open and head<36000 do
        local p=open[head];head=head+1
        if (p.x-b.x)^2+(p.z-b.z)^2<tol*tol then endNode=p;break end
        for i=-1,1 do for j=-1,1 do
            local x=p.x+i*10;local z=p.z+j*10
            local id=math.floor(x+.5)*4096+math.floor(z+.5)
            if math.abs(x)<659 and z> -105 and z<897 and not seen[id] and clear(p.x,p.z,x,z) then
                open[#open+1]={x=x,z=z,prev=p};seen[id]=true
            end
        end end
    end
    assert(endNode,"blocked route "..b.x..","..b.z)
    local nodes={}
    while endNode.prev do
        local p=endNode.prev
        table.insert(nodes,1,endNode)
        while p.prev and clear(p.prev.x,p.prev.z,endNode.x,endNode.z) do p=p.prev end
        endNode=p
    end
    return nodes
end
local function steer(g,p)
    local dist=g:distance(p)
    local delta=(math.deg(math.atan(p.x-g.x,p.z-g.z))-g.yaw+540)%360-180
    local stop=g.speed^2/76+1.1
    local brake=dist<stop or math.abs(delta)>8
    return {left=delta< -2.3,right=delta>2.3,up=not brake,fast=dist>44,brake=brake}
end
function R:trials(g,dt)
    local i=self.i
    if i==1 then
        g:step(.016,{skip=true});g:reset();g:guide()
        for _,b in ipairs(W.loot) do b.node.enabled=true end
        self.dests={W.loot[1],W.towns[2],W.sites[1],W.loot[2],W.towns[1],W.sites[2],W.sites[3],W.sites[4]}
        self.radii={13,33,23,14,33,23,23,23}
        self.stage=1;self.started=1
    elseif i<181 then
        if i>60 then self.elapsed=self.elapsed+dt end
        g:step(1/60,{scan=i==124})
        if i==96 then local st=renderer:GetViewport(0):GetWaterState();print("TIDE afloat",st:IsValid(),st:GetLastError()); self:capture("harbor");self:report() end
    elseif i==181 then
        print("TIDE performance",120/self.elapsed,"fps / 120 updates")
        g:step(.016,{map=true})
    elseif i==187 then
        self:capture("chart");g:step(.016,{pick=2});assert(g.target==2)
        g:step(.016,{cycle=true});assert(g.target==3)
        g:step(.016,{cycle=true});assert(g.target==1)
    elseif self.divestart and i-self.divestart<=132 then
        local a=i-self.divestart
        if a==1 then g:step(.06,{dive=true});assert(g.mode=="dive")
        elseif a<49 then g:step(.06,{deeper=true,up=a<19})
        elseif a==109 then
            local s=renderer:GetViewport(0):GetWaterState()
            print("TIDE water",s:IsSupported(),s:IsValid(),s:IsUnderwater(),s:GetImmersionDepth(),s:GetStatus(),s:GetLastError(),s:IsWaterlineActive())
            self:capture("dive")
            assert(s:IsSupported() and s:IsValid() and s:IsUnderwater() and s:GetImmersionDepth()>15)
            g:step(.06,{use=true});assert(g.archive==1)
        elseif a==132 then g:step(.06,{dive=true});assert(g.mode=="play")
        else g:step(.06,{}) end
    elseif i>187 then
        if i>2300 then error("TIDE timeout") end
        if self.stage<=8 then
            local b=self.dests[self.stage]
            if not self.road then self.road=route(g,b,self.radii[self.stage]);self.started=i end
            if i-self.started>230 then error("TIDE driver stuck "..self.stage.." at "..g.x.."/"..g.z) end
            for q=1,5 do
                local p=self.road[1]
                if p and g:distance(p)<3.6 and math.abs(g.speed)<4 then table.remove(self.road,1);p=self.road[1] end
                if not p then
                    g:step(.05,{use=true})
                    print("TIDE stop",self.stage,g.x,g.z,g.count,g.parts,g.upgrade,g.hull,g.water,g.mode)
                    if self.stage==1 then assert(g.looted==1 and g.parts==1) end
                    if self.stage==2 then assert(g.water==100 and g.charge==100) end
                    if self.stage==3 then assert(g.count==1);assert(g:restore() and g.found==1);self.divestart=i end
                    if self.stage==4 then assert(g.parts==3) end
                    if self.stage==5 then assert(g.upgrade==1) end
                    if self.stage==6 then assert(g.count==2) end
                    if self.stage==7 then assert(g.count==3);assert(g.target==4) end
                    if self.stage==8 then assert(g.mode=="choice");self.branch=i end
                    self.stage=self.stage+1;self.road=nil;break
                end
                local k=steer(g,p)
                if q==5 then g:step(.06,k) else g:advance(.06,k) end
            end
        else
            local t=i-self.branch
            if t==15 then self:capture("choice");g:step(.05,{pick=1})
            elseif t==132 then
                assert(g.ending==1 and W.fleet[1].enabled);self:capture("fleet")
                g:step(.05,{skip=true});g:start(false);assert(g.ending==1 and g.count==3)
                -- Return to the checkpoint immediately before the irreversible branching prompt.
                g.ending=0;g:step(.05,{use=true});assert(g.mode=="choice");g:step(.05,{pick=2})
            elseif t==250 then
                assert(g.ending==2 and W.refuge.enabled);self:capture("refuge")
                g:step(.05,{skip=true});g:start(false);assert(g.ending==2 and g.count==3)
                g:step(.05,{home=true});assert(g.x==0 and g.z==0 and g.count==3)
                print("TIDE branches and rescue OK")
            elseif t>250 and t<349 then
                local a=math.deg(math.atan(48-g.x,87-g.z))
                g:step(.06,{up=true,right=g.yaw<a-1.5,left=g.yaw>a+1.5,fast=true})
            elseif t==349 then
                assert(g.hull<87,"no damage")
                print("TIDE collision",g.hull)
                print("TIDE trials complete");engine:Exit()
            else g:step(.069,{}) end
        end
    end
end
function R:echo(g,dt)
    local i=self.i;local e=require("echo")
    if i==1 then
        self.savePath=g.path
        g.path=nil;g:embark()
        assert(g.mode=="dialogue" and g.episode==1 and (g.opening or g.tuning) and not g.voice.playing)
        if g.opening then A.tod,A.weather,A.weatherTarget,A.wet=21,.82,.94,.73 end
        g:step(.08,{skip=true})
        assert(g.mode=="play" and e.target(g)==e.goals[1] and not g.opening and not g.tuning and not g.voice.playing)
        g:step(.01,{repeatTalk=true})
        assert(not g.awaitAnswer)
        -- Hold both paths past warm-up, as on a browser awaiting its first tap.
        g.awaitAnswer=true
        return
    end
    if self.savePath then
        if i<=16 then
            g:step(dt,{})
            assert(g.lineTime==0 and not g.voice.playing)
            return
        elseif i==17 then
            self:capture("answer")
            g.logStart=Time:GetSystemTime()-5000
            g:step(dt,{answer=true})
            assert(not g.awaitAnswer and g.lineTime==0 and not g.voice.playing)
            g.logStart=Time:GetSystemTime()-6000
            g:step(dt,{})
            return
        end
        local root=require("cast").root
        if g.opening then
            assert(i<900 and not g.panel and not W.diver.enabled)
            if g.lineTime<1.8 then g:step(dt,{});return end
            assert(root:GetChild("TrialIce").enabled and not root:GetChild("TrialSun").enabled)
            assert(A.tod==17.48 and A.weather==0 and A.wet==0)
            assert(g.voice.sound==g.opening.clip and math.abs(g.voice.sound.length-5)<.001)
            assert(g.music.attenuation==0 and not W.boat.enabled and W.dof.enabled)
            self:capture("knock")
            print("TIDE opening replay",g.lineTime)
            g:step(.01,{skip=true})
            assert(A.tod==21 and A.weather==.82 and A.weatherTarget==.94 and A.wet==.73)
        else
            assert(not g.tuning and g.lineTime==0 and g.panel.row==0 and not W.diver.enabled and W.boat.enabled)
            assert(g.voice.playing and math.abs(g.voice.sound.length-8)<.01)
            g.lineTime=2.2;g:step(.01,{})
            assert(W.diver.enabled and g.panel.row==1)
            g:step(.01,{skip=true})
        end
        assert(g.mode=="play" and e.target(g)==e.goals[1] and not g.opening and not g.voice.playing and not W.diver.enabled)
        assert(W.boat.enabled and not W.dof.enabled and not root:GetChild("TrialIce") and not root:GetChild("TrialSun"))
        g.path=self.savePath;self.savePath=nil
        local f=File(g.path,FILE_WRITE)
        f:WriteLine(cjson.encode({v=1,x=0,z=0,yaw=0,hull=100,water=100,charge=100,parts=0,found=1,looted=0,ending=0,clock=0,upgrade=0,target=2}))
        f:Close();g:embark();assert(g.mode=="play" and g.count==1 and g.track==0 and g.chapter==0)
        print("TIDE v1 upgrade",g.count)
        g:step(.02,{story=true});assert(g.mode=="dialogue" and (g.opening or g.tuning) and not g.voice.playing)
        g.logStart=Time:GetSystemTime()-6000;self.flags={}
        return
    end
    if i>2050 then error("timeout "..g.chapter.." "..g.mode.." "..g.x.." "..g.z) end
    if g.mode=="dialogue" then
        assert(g.episode==1 or g.episode>=5,"radio took the helm")
        if g.panel and g.episode>=5 then
            local crew=require("cast").crew
            local j=g.calls[g.episode].lines[g.panel.row][1]
            local name=j==0 and "LinChe" or "QiaoLan"
            if self.closeups then name=j==0 and "TrialSun" or "TrialIce" end
            assert(crew[j].node.enabled and not crew[1-j].node.enabled)
            -- Match the prefab's cache key, including the path fallback in Parts.LoadHarbour.
            local path="Models/"..name..".mdl"
            local model=crew[j].model.model
            local key=model:GetName():match("^uuid://") and cache:GetResUuidPath(path) or path
            assert(model==cache:GetResource("Model",key))
        end
        local cue=g.episode~=1 and 1.69 or g.opening and 3.55 or 5.5
        if g.lineTime>cue and not self.flags[g.episode] then
            if g.opening then
                self.closeups=true
                local root=require("cast").root
                assert(not root:GetChild("TrialIce").enabled and root:GetChild("TrialSun").enabled)
                assert(root:GetChild("Cabin").enabled and W.dof.enabled and not W.boat.enabled)
            elseif g.episode==1 then
                assert(g.panel.row==2 and not W.diver.enabled and require("cast").crew[0].node.enabled)
            end
            print("TIDE acting",g.episode,g.chapter)
            self:capture("line"..g.episode);self.flags[g.episode]=true
        end
        g:step(g.opening and dt or .13,{})
        if g.mode=="play" then
            assert(self.flags[1] and not g.opening and W.boat.enabled and not W.dof.enabled)
            assert(e.target(g)==e.goals[1] and g.msg:find("回敲"))
        end
        self.road=nil
        return
    elseif g.mode=="epilogue" then
        if g.after>2.31 and not self.flags[6+g.seed] then
            self:capture("tree"..g.seed);self.flags[6+g.seed]=true
        end
        g:step(.12,{});return
    elseif g.mode=="seed" then
        self.seen=(self.seen or 0)+1
        if self.seen==16 then self:capture("plant");g:step(.01,{pick=self.second and 2 or 1})
        else g:step(.024,{}) end
        return
    elseif g.mode=="knock" then
        self.n=(self.n or 0)+1
        if self.n==32 then g:step(.04,{pick=2});assert(g.wrong>0)
        elseif self.n==70 or self.n==82 then g:step(.04,{pick=1})
        elseif self.n==96 then g:step(.04,{pick=2})
        else g:step(.04,{}) end
        return
    elseif g.mode=="sync" then
        self.n2=(self.n2 or 0)+1
        local fail=self.n2==2
        g:step(.047,{use=fail or g.window})
        if fail then assert(g.wrong>0 and g.syncCount==0) end
        if g.ignite>.55 and not self.got then self:capture("online");self.got=true end
        return
    end
    if g.seed>0 then
        self.done=(self.done or 0)+1
        if self.done==2 then
            g:start(false);assert(g.seed==(self.second and 2 or 1) and g.count==1 and g.track==0)
            print("TIDE shore",g.seed,g.chapter,g.count,g.hull)
        end
        -- Capture the last rendered frame without queuing another ocean pass on exit.
        if self.done==30 then
            self:capture("shore"..g.seed)
            if self.second then
                assert(self.got and self.n==96)
                g:step(.05,{repeatTalk=true});assert(g.mode=="dialogue" and g.episode==6)
                g:step(.05,{skip=true});assert(g.mode=="play" and g.seed==2)
                print("TIDE echo complete",i);engine:Exit()
            else
                g.track=1;g.seed=0;g.chapter=6;g:save();g:start(false);assert(g.mode=="seed")
                self.second=true;self.seen=0;self.done=0
            end
        else g:step(.05,{}) end
        return
    end
    local b=assert(e.target(g),"goal lost "..g.chapter)
    if g.chapter==1 then assert(not g.hailed,"harbour interrupted the signal") end
    if self.ch~=g.chapter then
        self.ch=g.chapter;self.road=nil
        print("TIDE voyage",self.ch,g.x,g.z,g.hull)
        if self.ch>=2 and self.ch<=4 then
            assert(g.mode=="play" and g.cue==g.calls[self.ch] and g.lastTalk==self.ch)
            assert(g.rx==g.cue.lead and not g.voice.playing)
            assert(g.rx.who==(self.ch==2 and 1 or 0) and g.cue.tail.who==1)
            assert(cache:Exists(g.rx.image) and cache:Exists(g.cue.tail.image),"missing radio portrait")
            g:step(.04,{up=true});assert(g.speed>0 and g.mode=="play")
        end
        if self.ch==2 then
            g:step(.04,{dive=true})
            assert(g.msgTime>0 and g.msg:find("潜航器") and g.cue==g.calls[2] and g.rxTime>0,"alert interrupted call")
        elseif self.ch==3 or self.ch==4 then
            if self.ch==3 then
                g:step(.01,{map=true})
                local left=g.rxTime
                g:step(.08,{})
                assert(g.mode=="map" and g.rxTime==left)
                g:step(.01,{pick=2})
            else g:step(.01,{story=true}) end
            assert(g.track==0 and g.count==1 and not g.cue and g.rxTime==0)
            g:step(.01,{story=true});g:start(false)
            assert(g.chapter==self.ch and g.track==1)
            g:step(.01,{hide=true});assert(g.hide)
            g:step(.01,{repeatTalk=true})
            assert(g.mode=="play" and not g.hide and g.rx==g.calls[self.ch].lead and not g.voice.playing)
        end
    end
    if self.ch==2 and not self.radioChecked then
        local cue=g.calls[2]
        if g.rxTime<=cue.duration-cue.at then
            assert(g.cue==cue and g.rx==cue.tail and not g.voice.playing)
            self:capture("radio");self.radioChecked=true
        end
    end
    if self.ch==4 and g.z<302 and not self.tow then self.tow=true;self:capture("tow") end
    if not self.road then self.road=route(g,b,self.ch==4 and 7 or b.radius-6) end
    local p=self.road[1]
    if p and g:distance(p)<4 and math.abs(g.speed)<5 then table.remove(self.road,1);p=self.road[1] end
    if p then
        local k=steer(g,p)
        g:advance(.067,k);if g.chapter==self.ch then g:step(.067,k) end
    else g:step(.05,{use=true}) end
end
return R
