-- The 73rd Knock. The original rescue route remains selectable throughout.
local W=require("archipelago")
local A=require("atmosphere")
local goals=require("tidal").goals
local beats=require("signals")[1].beats
local V=Vector3
local E={goals=goals,logDuration=6}
local sin,cos,max,min,abs=math.sin,math.cos,math.max,math.min,math.abs
local function clamp(t)return max(0,min(1,t)) end
local function sound(s,k,gain)
    s:Stop();s:Play(assert(cache:GetResource("Sound","Sounds/"..k..".ogg")),0,gain)
end
function E.talk(g,id)
    local call=g.calls[id]
    g.lastTalk=id
    g.hide=false
    if call.lead then
        if g.mode~="play" then
            g.mode="play";g.window=false;g.pulse=0
            g:camera(0);W.eye.fov=54
        end
        g:receive(call);g:save();return
    end
    g.mode="dialogue";g.episode=id;g.lineTime=0;g.speed=0;g.bank=0
    g.rxTime=0;g.msgTime=0;g.engine.gain=.017;g.wind.gain=.054
    g.cue=nil;g.ping=-5;g.panel=nil
    if call.beats then
        g.voice:Stop();g.music.attenuation=0
        g.logStart=Time:GetSystemTime()
        g.tuning=true
    else
        sound(g.voice,call.clip or "Talk"..id,.91)
    end
    g:save()
end
function E.exit(g)
    g.voice:Stop()
    g.awaitAnswer=false;g.logStart=nil
    g.mode="play";g.panel=nil;g.tuning=nil;g.window=false;g.pulse=0
    g:guide();g:camera(0);W.eye.fov=54
    if g.submerged then g.submerged=false;W.tick(0,g) end
    g:save()
end
function E.choose(g)
    g.cue,g.rxTime=nil,0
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
    if g.chapter==2 then return "第二章   /   升降索断电" end
    if g.chapter==3 then return "第三章   /   下班的路" end
    return "第三章   /   拖带返港"
end
function E.interact(g)
    local b=E.target(g);if not b or g:distance(b)>b.radius then return false end
    if g.chapter==4 then return false end
    if abs(g.speed)>8 then g:alert("先制动减速，再靠泊");return true end
    g.voice:Stop();g.cue=nil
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
-- Use the same six expressions as the radio and the station gallery.
local radio=require("signals")
local function expression(who,role)
    if who==0 then return (role=="smile" and radio[3].lead or radio[4].lead).image end
    if role=="smile" then return radio[4].tail.image end
    if role=="weak" then return radio[2].tail.image end
    if role=="listen" or role=="push" or role=="shock" then return radio[3].tail.image end
    return radio[2].lead.image
end
local function portrait(g,show,t,dt)
    local rows=show.lines
    local i=1
    for k=2,#rows do if t>=rows[k][4]-.15 then i=k end end
    local line=rows[i]
    local who,text,role=line[1],line[2],line[3]
    local u=t-line[4]
    if show.beats and role=="shock" then
        local count,answer=text:match("^(.-……)(.+)$")
        if count then text=u<1.85 and count or answer end
    end
    -- Keep the framing continuous while the speaker changes.
    if show.beats then
        local b=goals[1]
        local f=math.min(t,show.duration)
        W.cam.position=V(b.x+10-f*.7,3.1+f*.32,b.z-20+f*.54)
        W.cam:LookAt(V(b.x,6.5,b.z));W.eye.fov=42
    else
        W.cam.position=V(-19,6,6);W.cam:LookAt(V(-42,8,37));W.eye.fov=50
    end
    W.tick(dt,g)
    local fade=clamp(1-min(t*4,(show.duration-t)*5))
    if show.beats and i==1 and u<-.15 then
        g.panel={row=0,fade=fade}
        return
    end
    g.panel={row=i,who=who,image=expression(who,role),fade=fade,
        line=u>=-.05 and t<line[5]+.29 and text or "",
        opacity=clamp((u+.15)/.15)}
end
local function epilogue(g,dt)
    if g.seed==2 then
        local b=W.boat.position+W.boat.rotation*V(.866,1.81,-2.87)
        W.cam.position=b+W.boat.rotation*V(4.53-g.after*.296,2.33,-4.418)
        W.cam:LookAt(b+V(0,1.33,0));W.eye.fov=34
    else
        local b=V(-38,2.23,26)
        W.cam.position=b+V(12-g.after,6.83,-18);W.cam:LookAt(b+V(0,5.42,0));W.eye.fov=38
    end
    W.tick(dt,g)
end
function E.frame(g,dt,k)
    local mode=g.mode
    if mode=="dialogue" then
        local show=g.calls[g.episode] --[[@as TideScene]]
        local finish=k.skip
        if g.awaitAnswer and (k.answer or input:GetMouseButtonPress(MOUSEB_LEFT)) then g.awaitAnswer=false end
        if g.tuning and not finish then
            if ((Time:GetSystemTime()-g.logStart)&0xffffffff)<E.logDuration*1000 or g.awaitAnswer then return true end
            g.logStart=nil;g.tuning=nil
            sound(g.voice,show.clip,.91)
            dt=0
        end
        if not finish then g.lineTime=g.lineTime+dt end
        local t=g.lineTime
        if finish or t+1e-6>=show.duration then
            E.exit(g)
            if g.track==1 and g.chapter==1 and show.beats then
                g:alert("让姐姐知道你来了。靠近浮标，空格减速，按 E 回敲",6,"让姐姐知道你来了。靠近浮标，减速后点「回敲」")
            elseif g.chapter==6 and g.seed==0 then g.mode="seed"
            elseif g.seed>0 and g.episode>4 and not k.skip then
                g.mode="epilogue";g.after=max(0,t-show.duration);g.hide=false
                epilogue(g,dt)
            end
            return true
        end
        g.pulse=0
        if show.beats then
            local hit=t>=beats[3] and 3 or t>=beats[2] and 2 or t>=beats[1] and 1 or 0
            g.echoIndex=hit
            g.pulse=hit>0 and clamp(1-(t-beats[hit])/(hit==3 and .68 or .27)) or 0
        end
        portrait(g,show,t,dt);return true
    end
    if mode=="epilogue" then
        g.after=g.after+dt
        if k.skip or g.after+1e-6>=(g.calls[g.episode].epilogue or 6.3) then E.exit(g)
        else epilogue(g,dt) end
        return true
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
        if i<=3 and t>=beats[i] then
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
