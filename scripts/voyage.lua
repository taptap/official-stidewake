local W=require("archipelago")
local A=require("atmosphere")
local Echo=require("echo")
local V=Vector3
---@alias TideRadioLine {who: integer, text: string, image: string}
---@alias TideRadio {duration: number, lead: string|TideRadioLine, at: number, tail: string|TideRadioLine}
---@alias TideScene {clip?: string, duration: number, beats?: number[], epilogue?: number, lines: [integer,string,string,number,number,string,string][]}
---@class TideVoyage
---@field path? string
---@field voice SoundSource
---@field music SoundSource
---@field engine SoundSource
---@field wind SoundSource
---@field submix SoundSource
---@field fx SoundSource
---@field opening? TideKnock
---@field station? TideStation
---@field awaitAnswer? boolean
---@field logStart? integer
---@field tuning? integer
---@field signalReady? boolean
---@field lineTime number
---@field cue? TideRadio
---@field touchMsg? string
---@field calls (TideRadio|TideScene)[]
---@field panel? {row: integer, speaker: string, line: string, level: number, fade: number, capturing: boolean}
---@field photo? {index: integer, still: boolean}
local G={}; G.__index=G
local sin,cos,rad,abs,min,max=math.sin,math.cos,math.rad,math.abs,math.min,math.max
local function clamp(v,lo,hi) return min(hi,max(lo,v)) end
local function d(x,z) return math.sqrt(x*x+z*z) end
function G:distance(b) return d(b.x-self.x,b.z-self.z) end
local function src() return W.scene:CreateChild("Audio"):CreateComponent("SoundSource") end
local function play(s,k,level,loop)
    local sound=assert(cache:GetResource("Sound","Sounds/"..k..".ogg"),k)
    sound.looped=loop==true
    s:Stop();s:Play(sound,0,level)
end
local dispatch={
    "末班车没开走。车厢嘛，改成育儿舱了。",
    "风机还有电！听到没得？那是娃儿在打拍子。",
    "白礁医院，七十二个新生儿。氧气只够一个钟头了。",
    "中继接通了。大功率传输只剩一回机会。",
    "航道公开了！你看那些灯，都往我们这边拢了！",
    "浮上来了。七十二个娃儿，头一回听到海风。"}
local berth={duration=5.2,lead="海燕号，慢慢拢哈。",at=2.4,tail="绳子甩过来，我给你拴起。"}
local warning={duration=5.8,lead="收油，收油！我喊你甩绳子……",at=2.96,tail="哪个喊你把船都甩过来嘛？"}
local fields={"x","z","yaw","hull","water","charge","parts","found","looted","ending","clock","upgrade","target","archive","chapter","track","seed","lastTalk"}
function G:save()
    if self.mode=="film" or self.mode=="photo" or not self.path then return end
    local data={v=1}
    for _,k in ipairs(fields) do data[k]=self[k] end
    local f=File(self.path..".new",FILE_WRITE)
    if f and f:IsOpen() then
        f:WriteLine(cjson.encode(data));f:Close()
        if fileSystem:Rename(self.path..".new",self.path) then return true end
        print("TIDE SAVE RENAME FAILED")
    else print("TIDE SAVE OPEN FAILED") end
end
function G:restore()
    if not self.path or not fileSystem:FileExists(self.path) then return false end
    local f=File(self.path,FILE_READ); if not f or not f:IsOpen() then return false end
    local raw=f:ReadLine();f:Close()
    local ok,s=pcall(cjson.decode,raw)
    if not ok or type(s)~="table" or s.v~=1 then return false end
    s.archive=s.archive or 0
    s.chapter=s.chapter or 0;s.track=s.track or 0;s.seed=s.seed or 0;s.lastTalk=s.lastTalk or 0
    if type(s.chapter)=="number" and s.chapter==6 and s.seed==0 then s.track=1 end
    for _,k in ipairs(fields) do if type(s[k])~="number" then return false end end
    for _,k in ipairs(fields) do self[k]=s[k] end
    return true
end
function G:alert(msg,duration,touchMsg)
    self.msg,self.touchMsg=msg,touchMsg
    self.msgTime=duration or 3.4
end
function G:radio(i)
    self.cue=nil
    self.rx=dispatch[i];self.rxTime=6.7
end
---@param cue TideRadio
function G:receive(cue)
    self.cue=cue
    self.rx,self.rxTime=cue.lead,cue.duration
end
---@param g TideVoyage
local function harbourCall(g,a)
    -- Neighbouring pontoons share one approach. Re-arm only on open water.
    if g.hailed then
        for _,b in ipairs(W.towns) do if g:distance(b)<90 then return end end
        g.hailed=false
    end
    if g.speed<=0 or g.hit>0 or g.rxTime>0 then return end
    -- The course to the receiver crosses the harbour's automatic hail zone.
    if g.track==1 and (g.chapter==1 or g.chapter==4 or g.chapter==5) then return end
    local fx,fz=sin(a),cos(a)
    local reach=42+min(40,g.speed*1.5)
    for _,b in ipairs(W.towns) do
        local dx,dz=b.x-g.x,b.z-g.z
        local range=d(dx,dz)
        -- Look ahead to the service radius, ignoring boats passing abeam.
        if range>42 and range<reach and dx*fx+dz*fz>0 and abs(dx*fz-dz*fx)<34 then
            g.hailed=true
            g:receive(g.speed>8 and warning or berth)
            return
        end
    end
end
function G:reset()
    self.chapter,self.track,self.seed,self.lastTalk=0,0,0,0
    self.pulse,self.window,self.panel=0,false,nil
    self.hailed,self.cue=false,nil
    self.archive=0;self.resetTime=0
    self.x,self.z,self.yaw,self.speed,self.bank=0,0,0,0,0
    self.charge,self.water,self.hull,self.parts=100,100,100,0
    self.found,self.looted,self.clock,self.upgrade,self.ending=0,0,0,0,0
    self.target,self.zoom,self.orbit,self.tilt=1,19,0,0
    self.msgTime,self.rxTime,self.ping,self.cool,self.hit,self.autosave=0,0,-5,0,0,0
end
---@return TideVoyage
function G.new(dir)
    local self=setmetatable({path=dir and dir.."/voyage.json",mode="film",movie=0,fade=0,hide=false},G)
    self.calls=require("signals")
    self.music,self.engine,self.wind,self.voice,self.fx=src(),src(),src(),src(),src()
    self.submix=src();play(self.submix,"Undertow",0,true);W.submix=self.submix
    self:reset()
    play(self.engine,"Drive",0,true);play(self.wind,"Spray",.025,true)
    return self
end
function G:start(playFilm)
    require("cast").hide(W)
    self:reset()
    self.voice:Stop();self.hide=false
    self.music.attenuation=1
    if playFilm then
        self.movie=0;self.mode="film";self.cut=0
        play(self.music,"Overture",.87,false)
    else
        W.dof.enabled=false
        self.submerged=false
        self.mode="play";self.fade=0;self.cut=nil
        A.tod=17.48;A.weather=0;A.weatherTarget=0;A.wet=0
        play(self.music,"Deep",.42,true)
        local loaded=self:restore()
        for i,b in ipairs(W.loot) do b.node.enabled=(self.looted & (1<<(i-1)))==0 end
        if loaded then self:alert("已接续上次航程",6)
        else self:alert("九号台  /  靠近青色信标，减速后按 E 接收",6,"靠近青色信标，减速后点「接入」") end
        self:guide()
        if self.chapter==6 and self.seed==0 then self.mode="seed" end
        if self.track==1 and (self.chapter==4 or self.chapter==5) then self.zoom=26 end
        return loaded
    end
end
function G:embark()
    if self:start(false) then return end
    Echo.choose(self)
    -- Only the first browser call needs a gesture to unlock audio.
    if self.opening or self.tuning then self.awaitAnswer=GetPlatform()=="Web" end
end
function G:guide()
    self.count=0
    for i=1,3 do
        W.sites[i].done=(self.found & (1<<(i-1)))~=0
        if W.sites[i].done then self.count=self.count+1 end
    end
    if self.count==3 then self.target=4
    elseif not W.sites[self.target] or W.sites[self.target].done or self.target==4 then
        local best=1e9
        for i=1,3 do
            local b=W.sites[i]
            if not b.done and self:distance(b)<best then self.target=i;best=self:distance(b) end
        end
    end
    self.goal=W.sites[self.target]
end
function G:rescue()
    self.x,self.z,self.yaw,self.speed,self.bank=0,0,0,0,0
    self.water,self.charge,self.hull=76,70,87
    self.parts=max(self.parts-1,0)
    self.mode="play";self.hit=0
    self:alert("浮港拖船已接回海燕号  /  信标进度保留",5)
    self:save()
end
function G:interact()
    if Echo.interact(self) then return end
    for i,b in ipairs(W.sites) do
        if self:distance(b)<32 then
            if abs(self.speed)>9 then self:alert("先制动减速，再接入信标");return end
            self.speed=0
            if i==4 then
                if self.ending>0 then self:radio(self.ending+4)
                elseif self.count<3 then self:alert("中继未解锁  /  还需 "..(3-self.count).." 段信号")
                else self:radio(4);self.mode="choice" end
            else
                if not b.done then
                    self.found=self.found | (1<<(i-1));self.charge=100
                    self.water=min(100,self.water+18);play(self.fx,"Found",.48)
                end
                self:radio(i);self:guide();self:save()
            end
            return
        end
    end
    for i,b in ipairs(W.loot) do
        if b.node.enabled and self:distance(b)<19 then
            self.parts=self.parts+1;self.looted=self.looted | (1<<(i-1));b.node.enabled=false
            self.water=min(100,self.water+36);self.charge=min(100,self.charge+50)
            self:alert("打捞成功  /  淡水 +36    电量 +50    零件 +1")
            play(self.fx,"Found",.54);self:save();return
        end
    end
    for _,b in ipairs(W.towns) do
        if self:distance(b)<42 then
            self.charge,self.hull,self.water,self.speed=100,100,100,0
            if self.parts>=2 and self.upgrade<3 then
                self.parts=self.parts-2;self.upgrade=self.upgrade+1
                self:alert("补给完成  /  推进与耐撞升级至 "..self.upgrade.." 级")
            else self:alert("浮港补给完成  /  每 2 个零件可升级一次") end
            play(self.fx,"Bell",.45);self:save();return
        end
    end
    self:alert("附近没有可接入目标  /  用声呐扫描附近物资")
end
function G:advance(dt,k)
    self.resetTime=k.reset and self.resetTime+dt or 0
    if (k.restart or self.resetTime>=2) and self.ending>0 then
        self:reset();self:guide();self:save();self:start(false);self:alert("已开始新航程");return
    end
    self.msgTime=max(0,self.msgTime-dt);self.rxTime=max(0,self.rxTime-dt)
    if self.cue then
        if self.rxTime==0 then self.cue=nil
        elseif self.cue.duration-self.rxTime>=self.cue.at then
            self.rx=self.cue.tail
        end
    end
    if k.dive then
        for i,b in ipairs(W.sites) do
            if self:distance(b)<38 then
                self.speed=0;self.bank=0
                self.dive={index=i,x=self.x,z=self.z,y=-2.7,yaw=math.deg(math.atan(b.x-self.x,b.z-self.z)),pitch=30,life=90}
                self.mode="dive";self.engine.gain=.026;self.wind.gain=.032
                self.msgTime=0;play(self.fx,"Pulse",.55);return
            end
        end
        self:alert("进入任一信标 38 米内可投放潜航器");return
    end
    local s=self.speed
    self.clock=self.clock+dt;self.autosave=self.autosave+dt
    self.hit=max(0,self.hit-dt);self.cool=max(0,self.cool-dt)
    if self.ping>=0 then self.ping=self.ping+dt*66;if self.ping>305 then self.ping=-5 end end
    if k.scan and self.cool==0 then
        self.cool=7;self.ping=0;play(self.fx,"Pulse",.62)
    end
    if k.cycle and self.count<3 then
        repeat self.target=self.target%3+1 until not W.sites[self.target].done
        self:guide()
    end
    if k.home then self:rescue();return end
    local storm=clamp(1-d(self.x+322,self.z-407)/226,0,1)
    if self.track==1 and self.chapter==2 then storm=max(storm,clamp(1-self:distance(Echo.goals[2])/210,0,1)) end
    A.weatherTarget=max(storm,clamp((math.sin(self.clock*.027-1)-.71)*3.5,0,1))
    A.tod=(17.48+math.floor(self.clock*2)/2*.009)%24
    if self.clock>220 then A.tod=(19.46+math.floor(self.clock-220)*.041)%24 end
    local turn=k.turn or (k.right and 1 or 0)-(k.left and 1 or 0)
    local push=(k.up and 1 or 0)-(k.down and 1 or 0)
    self.fast=k.fast and push>0 and self.charge>0
    local limit=(self.fast and 34 or 18)+self.upgrade*2
    if self.track==1 and (self.chapter==4 or self.chapter==5) then limit=min(19,limit) end
    if self.charge<=0 then limit=6 end
    if self.water<16 then limit=min(limit,11) end
    self.yaw=(self.yaw+turn*(72-abs(s)*.74)*dt)%360
    self.bank=self.bank+(turn*s*.31-self.bank)*min(1,dt*3.5)
    local target=push>0 and limit or push<0 and -7 or 0
    local accel=k.brake and 38 or push==0 and 5 or self.fast and 14 or 9
    if k.brake then target=0 end
    s=s+clamp(target-s,-accel*dt,accel*dt)
    self.charge=clamp(self.charge-dt*((self.fast and 2.7 or .26)*abs(s)/18-(abs(s)<2 and 1.4 or 0)),0,100)
    self.water=max(0,self.water-dt*(.19+.14*A.weather+.005*abs(s)))
    self.hull=self.hull-dt*((self.water<=0 and 3 or 0)+(A.weather>.75 and abs(s)>22 and 1.1 or 0))
    local a=rad(self.yaw)
    local x=self.x+sin(a)*s*dt;local z=self.z+cos(a)*s*dt
    for _,b in ipairs(W.blocks) do
        local dx,dz=x-b.x,z-b.z;local l=d(dx,dz)
        if l<b.r+4.3 then
            x=b.x+dx*(b.r+4.42)/max(.001,l);z=b.z+dz*(b.r+4.42)/max(.001,l)
            if self.hit==0 and abs(s)>6 then
                self.hull=max(0,self.hull-(abs(s)-5)*.94/(1+self.upgrade*.33))
                self.hit=1.25;play(self.fx,"Crash",.75);self:alert("船体碰撞  /  靠近橙帆浮港可修复")
            end
            s=-s*.26
        end
    end
    if d(x,z-360)>1190 then x,z=self.x,self.z;s=-s*.4;self:alert("外海强流  /  请转向返航") end
    self.x,self.z,self.speed=x,z,s
    Echo.transit(self)
    if self.hull<=0 then self:rescue();return end
    if k.use then self:interact() else harbourCall(self,a) end
    if self.autosave>=12 then self.autosave=0;self:save() end
    self.zoom=clamp(self.zoom-(k.wheel or 0)*1.55,10,40)
    if k.drag then
        self.orbit=self.orbit-(k.dx or 0)*.27;self.tilt=clamp(self.tilt+(k.dy or 0)*.065,-3,18)
    else self.orbit=self.orbit*math.exp(-dt*4);self.tilt=self.tilt*math.exp(-dt*4) end
end
function G:camera(dt)
    local a=rad(self.yaw+self.orbit)
    local fx,fz=sin(a),cos(a)
    local towing=self.track==1 and self.chapter>=4 and self.chapter<=5
    local zoom=towing and max(self.zoom,27) or self.zoom
    local arm=zoom
    -- Keep the chase camera on the same side as the hull at solid obstacles.
    for _,b in ipairs(W.blocks) do
        local x,z=self.x-b.x,self.z-b.z
        local q=x*fx+z*fz
        local sep=x*x+z*z-q*q
        if b.r>0 and q>0 and sep<(b.r+1.5)^2 then arm=min(arm,max(3,q-math.sqrt((b.r+1.5)^2-sep))) end
    end
    local lift=2.092+zoom*.182+self.tilt+max(0,11-arm)*.61
    local shake=self.hit*math.sin(W.t*52)*.12
    local eye=V(self.x-fx*arm,lift+shake,self.z-fz*arm)
    local focus=V(self.x+fx*8,5.79-max(0,13-arm)*.22,self.z+fz*8)
    if towing then focus.y=1.21;eye.y=eye.y+.61 end
    W.cam.position=eye;W.cam:LookAt(focus)
    W.eye.fov=W.eye.fov+((towing and 58 or 54)+max(0,self.speed-16)*.51-W.eye.fov)*min(dt*4,1)
    self.engine.frequency=math.floor(14900+abs(self.speed)*715)
    self.engine.gain=.055+.006*abs(self.speed)
    self.wind.gain=.14+.006*abs(self.speed)+A.weather*.42
end
function G:pilot(dt,k)
    local q=self.dive;local b=W.sites[q.index]
    self.msgTime=math.max(0,self.msgTime-dt)
    q.life=q.life-dt
    if k.dive or q.life<=0 then
        self.mode="play";self:alert("潜航器已回收");self:save();self:camera(dt);return
    end
    q.yaw=q.yaw+(k.turn or (k.right and 1 or 0)-(k.left and 1 or 0))*dt*68
    if k.drag then q.pitch=clamp(q.pitch+(k.dy or 0)*.2,-80,80);q.yaw=q.yaw+(k.dx or 0)*.25 end
    if k.lamp then q.dark=not q.dark;play(self.fx,"Short",.25) end
    require("littoral").propulsion(W,q,b,k,dt)
    local lateral=d(q.x-b.x,q.z-b.z)
    q.range=d(lateral,q.y+23)
    if k.drag then q.hold=4 end
    q.hold=max(0,(q.hold or 0)-dt)
    if q.hold<=0 then q.pitch=q.pitch+(math.deg(math.atan(q.y+23,lateral))-q.pitch)*(1-math.exp(-dt*2.8)) end
    W.cam.position=V(q.x,q.y,q.z);W.cam.rotation=Quaternion(q.pitch,q.yaw,0);W.eye.fov=66
    local id=1<<(q.index-1)
    if k.use and q.range<16 then
        if (self.archive & id)==0 then
            self.archive=self.archive|id;self.parts=self.parts+1;self.charge=100
            play(self.fx,"Found",.55);self:save()
        end
        self:alert(({"护士日志 01   /   孩子们在跟着救援灯的频率敲舱壁。","护士日志 02   /   把风机叶片的转速调慢，他们睡得更安稳。","护士日志 03   /   我们用旧车票给孩子们做了名牌。","护士日志 04   /   等靠岸那天，教他们画一座山。"})[q.index],7)
    end
end
function G:step(dt,k)
    -- Dialogue carries its own score. Keep the navigation loop running under it
    -- so skipping a call or leaving the radio never restarts the music.
    local film=self.mode=="film"
    local target=self.mode=="dialogue" and 0 or 1
    local mix=self.music.attenuation
    mix=target+(mix-target)*math.exp(-dt*(target<mix and 14 or 3))
    self.music.attenuation=abs(mix-target)<.001 and target or mix
    local bed=self.opening and 0 or film and .24 or .23+.77*mix
    self.engine.attenuation=bed;self.wind.attenuation=bed;self.submix.attenuation=bed
    if k.hide and not self.tuning and not self.opening then self.hide=not self.hide end
    if self.mode=="photo" then require("gallery").frame(self,dt,k);return end
    if self.mode=="play" and k.photo then require("gallery").enter(self);return end
    if Echo.frame(self,dt,k) then return end
    if self.mode=="film" then
        if k.skip or self.movie>=40 then
            self:start(false)
        else
            self.movie=self.movie+dt;require("director")(self);W.tick(dt,self);return
        end
    elseif self.mode=="dive" then self:pilot(dt,k);W.tick(dt,self);return
    elseif k.replay then
        self:save();self:start(true);return
    elseif self.mode=="choice" then
        if k.pick then
            self.ending=k.pick;self.endClock=0;self.mode="ending";self:radio(4+k.pick);self:save()
            play(self.fx,"Found",.5)
        end
    elseif self.mode=="ending" then
        self.endClock=self.endClock+dt
        if k.skip then self.mode="play" end
    elseif k.map then
        self.mode=self.mode=="map" and "play" or "map"
    elseif self.mode=="map" then
        if k.pick or k.third then
            if self.track==1 then self.cue,self.rxTime=nil,0 end
            self.track=0;self.target=k.pick or 3;self:guide();self.mode="play"
        end
    else
        self:advance(dt,k)
        -- Switch the lens with the prompt, without reusing the docking key as an answer.
        if self.mode~="play" and Echo.frame(self,0,{}) then return end
    end
    if self.mode=="dive" then self:pilot(dt,{});W.tick(dt,self);return end
    if self.mode=="map" then self.engine.gain=.02;return end
    if self.mode=="ending" then
        local t=math.min(self.endClock,18)
        W.cam.position=V(-6-t*.58,14+math.min(t,13)*1.25,401-math.min(t,13)*.58)
        W.cam:LookAt(V(-36,-4,471));W.eye.fov=56
    else self:camera(dt) end
    W.tick(dt,self)
end
return G
