-- The 73rd Knock. The original rescue route remains selectable throughout.
local W=require("archipelago")
local A=require("atmosphere")
local C=require("cast")
local goals=require("tidal").goals
---@type {duration: number, lines: [integer,string,string,number,number,string,string][] }[]
local lines=require("lines")
local V=Vector3
local E={goals=goals,lines=lines}
local sin,cos,max,min,abs=math.sin,math.cos,math.max,math.min,math.abs
local function clamp(t)return max(0,min(1,t)) end
local function ease(v) v=clamp(v);return v*v*(3-2*v) end
local function ramp(t,a,b)return ease((t-a)/(b-a)) end
local function sound(s,k,gain)
    s:Stop();s:Play(assert(cache:GetResource("Sound","Sounds/"..k..".ogg")),0,gain)
end
function E.talk(g,id)
    g.mode="dialogue";g.episode=id;g.lineTime=0;g.speed=0;g.bank=0;g.hide=false
    g.rxTime=0;g.msgTime=0;g.music.gain=.091;g.engine.gain=.017;g.wind.gain=.054
    g.lastTalk=id;g.ping=-5;g.panel=nil
    sound(g.voice,"Talk"..id,.91)
    g:save()
end
function E.exit(g)
    C.hide(W);g.voice:Stop();g.music.gain=.42
    g.mode="play";g.panel=nil;g.window=false;g.pulse=0
    g:guide();g:camera(0);W.eye.fov=54;g:save()
end
function E.choose(g)
    if g.track==1 then
        g.track=0;g:alert("切换至主航线   /   支线进度已保留")
    elseif g.chapter==0 then
        g.track=1;g.chapter=1;E.talk(g,1);return
    elseif g.chapter>=6 and g.seed>0 then
        E.talk(g,4+g.seed);return
    else
        g.track=1
        if g.chapter==6 then g.mode="seed" else g:alert("航线已切换   /   第七十三声") end
    end
    g:save()
end
function E.target(g)
    if g.track==1 then return goals[g.chapter] end
end
function E.title(g)
    if g.chapter==1 then return "第一章   /   两短一长" end
    if g.chapter==2 then return "第二章   /   暴雨来电" end
    if g.chapter==3 then return "第三章   /   下班的路" end
    return "第三章   /   拖带返港"
end
function E.interact(g)
    local b=E.target(g);if not b or g:distance(b)>b.radius then return false end
    if g.chapter==4 then return false end
    if abs(g.speed)>8 then g:alert("先制动减速，再靠泊");return true end
    g.speed=0;g.bank=0;g.msgTime=0;g.rxTime=0;g.engine.gain=.016;g.hide=false
    if g.chapter==1 then
        g.mode="knock";g.answer="";g.beat=0;g.echoIndex=0;g.wrong=0;g.pulse=0
    elseif g.chapter==2 then
        g.mode="sync";g.beat=0;g.cursor=.022;g.syncCount=0;g.lockout=0;g.wrong=0;g.ignite=0;g.window=false
        A.weather=.94;A.weatherTarget=.94;A.wet=.94
    elseif g.chapter==3 then
        g.chapter=4;g.zoom=26;E.talk(g,4)
    elseif g.chapter==5 then
        g.mode="seed";g.chapter=6;g.water=100;g.charge=100;g.hull=100;g:save()
    end
    return true
end
function E.transit(g)
    if g.track==1 and g.chapter==4 then
        local b=goals[4]
        if abs(g.x-b.x)<12.2 and abs(g.z-b.z)<12.6 then
            g.chapter=5;g:alert("引航门已通过   /   回橙帆浮港停船",4);sound(g.fx,"Bell",.5);g:save()
        end
    end
end
local function wave(str,t)
    if t<0 then return 0 end
    local v=t*30;local i=math.floor(v)+1
    local x=(str:byte(i) or 48)-48;local y=(str:byte(i+1) or 48)-48
    return (x+(y-x)*(v-i+1))/9
end
---@param id integer
function E.portrait(g,id,t)
    local show=lines[id];local rows=show.lines
    local i=1
    for k=2,#rows do if t>rows[k][4]-.298 then i=k end end
    local line=rows[i];local j=line[1];local role=line[3]
    local u=t-line[4];local len=line[5]-line[4];local f=clamp(u/len)
    local jaw,round=wave(line[6],u),wave(line[7],u)
    local pose={jaw=jaw*.89,round=round*.84}
    if j==0 then
        -- Ease single-sample peaks without making the lips lag the voice after a cut.
        pose.jaw=.50*jaw+.22*wave(line[6],u-1/30)+.17*wave(line[6],u+1/30)
        pose.round=.44*round+.20*wave(line[7],u-1/30)+.20*wave(line[7],u+1/30)
    end
    local p=ramp(f,.06,.34);local q=ramp(f,.58,.92)
    local stress=sin(f*math.pi);local exhale=sin(f*math.pi*2)
    local touch=ramp(u,-.227,.416)*(1-ramp(u,len-.63,len-.042))
    if role=="report" then
        pose.pitch=-5+7*p;pose.up=-.64+.68*ramp(f,0,.14);pose.reach=1-p;pose.brow=-.21
    elseif role=="listen" then
        pose.listen=touch;pose.lift=.38;pose.gaze=.64-.61*q;pose.nod=.33*exhale
    elseif role=="shock" then
        -- She recognises the knock before bringing her hand to her ear.
        pose.gaze=.13+.77*ramp(u,.015,.16)-.74*q;pose.lift=.67+.42*stress;pose.brow=.49
        pose.listen=ramp(u,.09,.84)*(1-ramp(u,len-.68,len+.13))
        pose.lean=.7*p;pose.smile=-.7;pose.pitch=3+3*q
    elseif role=="ask" then
        pose.nod=.5*exhale-.55;pose.brow=.45;pose.lift=.55*p;pose.lean=.72*stress;pose.up=.27;pose.gaze=.32
    elseif role=="weak" then
        pose.nod=.62-.42*q;pose.lift=-.31;pose.brow=.67;pose.pitch=-3.8+5*q;pose.smile=-.29
        pose.up=-.55+.71*ramp(f,.31,.49);pose.blink=ramp(f,.12,.19)*(1-ramp(f,.21,.32))
    elseif role=="smile" then
        pose.smile=.26+.542*p;pose.nod=.42*exhale;pose.brow=.15;pose.lift=-.26*stress
        pose.up=-.31+.59*p;pose.gaze=-.66+.711*p;pose.lean=-.3
    elseif role=="push" then
        pose.reach=touch;pose.nod=.69*exhale;pose.lean=stress;pose.gaze=.51-.74*p+.534*q
        pose.brow=-.76+.35*q;pose.pitch=-3.7+5.21*q;pose.up=-.52+.96*ramp(f,.56,.699)
    else
        pose.nod=.36*exhale;pose.smile=.13+.31*q;pose.up=.13;pose.brow=-.491+.48*q
    end
    pose.nod=(pose.nod or 0)+.149*sin(u*5.74)*stress
    local view=(id+i)%4
    local x=({2.74,4.19,1.92,3.46})[view+1]
    local z=({7.36,7.51,6.1,7.84})[view+1]
    if j==0 then
        -- A longer portrait lens keeps the nearer eye and jaw in proportion.
        local push=ease(f)
        pose.eye=V(x*1.21-.46*push,2.38-.17*push,-10.94+.68*push)
        pose.focus=V(.36,2.00+.06*push,0)
        pose.fov=25.4
        if role=="shock" then pose.eye=V(.92-.59*push,2.38,-10.92+.43*push) end
    else
        pose.eye=V(-x+.45*f,2.625-.481*f,-z+.555*f)
        pose.focus=V(-.311-.296*view/3,1.988+.092*f,0)
        pose.fov=view==2 and 31.3 or 32.55
    end
    C.shot(W,g,j,t,pose)
    g.panel={speaker=j==0 and "林  澈     /     海燕号" or "乔  岚     /     九号台",line=t>line[4]-.161 and t<line[5]+.292 and line[2] or "",level=jaw,
        fade=clamp(1-min(t*3.4,(show.duration-t)*2.78)),row=i}
end
function E.frame(g,dt,k)
    local mode=g.mode
    if mode=="dialogue" then
        g.lineTime=g.lineTime+dt
        if k.skip or g.lineTime>=lines[g.episode].duration then
            E.exit(g)
            if g.chapter==6 and g.seed==0 then g.mode="seed"
            elseif g.seed>0 and g.episode>4 and not k.skip then g.mode="epilogue";g.after=0;g.hide=false end
            return true
        end
        W.tick(dt,g);E.portrait(g,g.episode,g.lineTime);return true
    end
    if mode=="epilogue" then
        g.after=g.after+dt
        if k.skip or g.after>6.3 then E.exit(g);return true end
        local b=g.seed==2 and W.boat.position or V(-38,2.23,26)
        if g.seed==2 then
            b=b+W.boat.rotation*V(.866,1.81,-2.87)
            W.cam.position=b+W.boat.rotation*V(4.53-g.after*.296,2.33,-4.418)
            W.cam:LookAt(b+V(0,1.33,0));W.eye.fov=34
        else
            W.cam.position=b+V(12-g.after,6.83,-18);W.cam:LookAt(b+V(0,5.42,0));W.eye.fov=38
        end
        W.tick(dt,g);return true
    end
    if mode=="play" then
        if k.story then E.choose(g);return true end
        if k.repeatTalk and g.lastTalk>0 then E.talk(g,g.lastTalk);return true end
        return false
    end
    if mode~="knock" and mode~="sync" and mode~="seed" then return false end
    if mode~="seed" and k.cancel then E.exit(g);return true end
    g.beat=(g.beat or 0)+dt;g.wrong=max(0,(g.wrong or 0)-dt)
    g.pulse=max(0,(g.pulse or 0)-dt*2.9)
    if mode=="knock" then
        local t=g.beat;local b=goals[1]
        W.cam.position=V(b.x+10+sin(t*.32)*3,5,b.z-24);W.cam:LookAt(V(b.x,7.43,b.z));W.eye.fov=42
        local i=g.echoIndex+1
        if i<=3 and t>=({.22,.704,1.192})[i] then
            sound(g.fx,i==3 and "Long" or "Short",.78);g.echoIndex=i;g.pulse=1
        end
        if k.pick then
            g.answer=g.answer..k.pick;g.pulse=1
            sound(g.fx,k.pick==1 and "Short" or "Long",.75)
            if g.answer~=("112"):sub(1,#g.answer) then
                g.wrong=1.1;g.answer="";g.beat=-.81;g.echoIndex=0
            elseif g.answer=="112" then
                g.chapter=2;g.pulse=0;E.talk(g,2)
            end
        end
    elseif mode=="sync" then
        local b=goals[2]
        W.cam.position=V(b.x-18,7.9+sin(g.beat*.39),b.z-46)
        W.cam:LookAt(V(b.x,15.787,b.z));W.eye.fov=48
        g.lockout=max(0,g.lockout-dt)
        g.cursor=.5-.478*cos(g.beat*2.296)
        g.window=abs(g.cursor-.5)<.147 and g.lockout<=0
        if g.syncCount==2 then
            g.ignite=g.ignite+dt
            if g.ignite>1.83 then g.chapter=3;g.window=false;E.talk(g,3) end
        elseif k.use and g.lockout<=0 then
            if g.window then
                g.syncCount=g.syncCount+1;g.lockout=.68;sound(g.fx,"Found",.7)
                if g.syncCount==2 then A.strike() end
            else g.wrong=.43;g.lockout=.164;sound(g.fx,"Short",.54) end
        end
    else
        W.cam.position=V(-19,6,6);W.cam:LookAt(V(-42,8,37));W.eye.fov=50
        if k.pick then
            g.seed=k.pick;g.track=0;g.zoom=19;E.talk(g,4+k.pick)
        end
    end
    W.tick(dt,g)
    return true
end
return E
