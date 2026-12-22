-- The 73rd Knock. The original rescue route remains selectable throughout.
local W=require("archipelago")
local A=require("atmosphere")
local C=require("cast")
local Knock=require("knock")
local goals=require("tidal").goals
local beats=require("signals")[1].beats
local V=Vector3
local E={goals=goals,logDuration=6}
local sin,cos,max,min,abs=math.sin,math.cos,math.max,math.min,math.abs
local function clamp(t)return max(0,min(1,t)) end
local function ease(v) v=clamp(v);return v*v*(3-2*v) end
local function ramp(t,a,b)return ease((t-a)/(b-a)) end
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
        g.opening=Knock.new(g)
        if g.opening then
            g:camera(0);W.eye.fov=54
        else g.tuning=0 end
    else
        C.prepareCrew()
        sound(g.voice,call.clip or "Talk"..id,.91)
    end
    g:save()
end
function E.exit(g)
    local opening=g.opening
    if opening then opening:close();g.opening=nil end
    C.hide(W);g.voice:Stop()
    g.awaitAnswer=false;g.logStart=nil
    g.mode="play";g.panel=nil;g.tuning=nil;g.window=false;g.pulse=0
    g:guide();g:camera(0);W.eye.fov=54
    if opening or g.submerged then g.submerged=false;W.tick(0,g) end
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
local function wave(str,t)
    if t<0 then return 0 end
    local v=t*30;local i=math.floor(v)+1
    local x=(str:byte(i) or 48)-48;local y=(str:byte(i+1) or 48)-48
    return (x+(y-x)*(v-i+1))/9
end
---@param id integer
local function portrait(g,id,t,dt)
    local show=g.calls[id] --[[@as TideScene]]
    local rows=show.lines
    local i=1
    for k=2,#rows do if t>rows[k][4]-.298 then i=k end end
    -- A sky capture starting on a cut can leave the new seat empty for one frame.
    -- Spend that frame on the outgoing shot, only in the gap before the subtitle.
    local beforeSubtitle=t<=rows[i][4]-.161
    local capturing=A.capture.capturing
    if beforeSubtitle and g.panel and g.panel.row>0 and g.panel.row~=i and capturing and not g.panel.capturing then
        i=g.panel.row
    end
    local line=rows[i];local j=line[1];local role=line[3]
    local u=t-line[4];local len=line[5]-line[4];local f=clamp(u/len)
    local jaw,round=wave(line[6],u),wave(line[7],u)
    -- Don't reveal Qiao on the deck before the rescue. Follow her knock to the glass.
    if show.beats and i==1 then
        if not g.submerged then g.submerged=true;g.dive={index=1} end
        local b=W.sites[1]
        W.cam.position=V(b.x+3.28-.92*f,-23.95+.18*f,b.z-8.26+f)
        W.cam:LookAt(V(b.x-2.34,-22.53,b.z-2.71));W.eye.fov=48-4*f
        g.panel={speaker="九号台     /     求救",line=beforeSubtitle and "" or line[2],level=jaw,
            fade=0,row=i,capturing=capturing}
        W.tick(dt,g);return
    end
    if g.submerged then g.submerged=false;g:camera(0) end
    W.tick(dt,g)
    -- Ease single-sample peaks without making the lips lag the voice after a cut.
    local pose={
        jaw=.50*jaw+.22*wave(line[6],u-1/30)+.17*wave(line[6],u+1/30),
        round=.44*round+.20*wave(line[7],u-1/30)+.20*wave(line[7],u+1/30),
    }
    local p=ramp(f,.06,.34);local q=ramp(f,.58,.92)
    local stress=sin(f*math.pi);local exhale=sin(f*math.pi*2)
    local touch=ramp(u,-.227,.416)*(1-ramp(u,len-.63,len-.042))
    if role=="report" then
        pose.pitch=-5+7*p;pose.up=-.64+.68*ramp(f,0,.14);pose.reach=1-p;pose.brow=-.21
    elseif role=="listen" then
        pose.listen=touch;pose.lift=.38;pose.gaze=.64-.61*q;pose.nod=.33*exhale
    elseif role=="shock" then
        -- She recognises the knock before bringing her hand to her ear.
        local startle=ramp(u,.015,.16)
        pose.gaze=.13+.77*startle-.74*q;pose.lift=.82*startle-.36*q;pose.brow=-.46+.88*startle
        pose.listen=ramp(u,.09,.84)*(1-ramp(u,len-.68,len+.13))
        pose.lean=.7*p;pose.smile=.28*q;pose.pitch=3+3*q
    elseif role=="ask" then
        pose.nod=.5*exhale-.55;pose.brow=.45;pose.lift=.55*p;pose.lean=.72*stress;pose.up=.27;pose.gaze=.32
    elseif role=="weak" then
        pose.nod=.62-.42*q;pose.lift=.36*q;pose.brow=-.62+.84*q;pose.pitch=-3.8+5*q
        pose.up=-.55+.71*ramp(f,.31,.49);pose.blink=ramp(f,.12,.19)*(1-ramp(f,.21,.32))
    elseif role=="smile" then
        -- Meet her sister's gaze before the smile catches up with the reply.
        local answer=ramp(f,.2,.78)
        pose.smile=.12+.76*answer;pose.nod=.52*exhale;pose.brow=.26;pose.lift=.46*stress
        pose.up=-.31+.59*p;pose.gaze=-.66+.711*p;pose.lean=-.3
    elseif role=="steady" then
        pose.nod=.43*exhale;pose.smile=.06+.44*q;pose.up=-.28+.61*p
        pose.brow=-.62+.85*p;pose.lift=.44*stress;pose.lean=.4*p
    elseif role=="push" then
        pose.reach=touch;pose.nod=.69*exhale;pose.lean=stress;pose.gaze=.51-.74*p+.534*q
        pose.brow=-.76+.35*q;pose.pitch=-3.7+5.21*q;pose.up=-.52+.96*ramp(f,.56,.699)
    else
        pose.nod=.36*exhale;pose.smile=.13+.31*q;pose.up=.13;pose.brow=-.491+.48*q
    end
    pose.nod=(pose.nod or 0)+.149*sin(u*5.74)*stress
    -- Keep the switch in frame for the whole line, even as the hand pulls back.
    local console=pose.reach~=nil
    local side=j==0 and 1 or -1
    local push=ease(f)
    local speaker=j==0 and "林  澈     /     海燕号" or "乔  岚     /     九号台"
    local subtitle=line[2]
    if show.clip then
        -- Move closer as Lin recognises the signal, not on the first syllable.
        local closer=role=="shock" and ramp(u,1.3,2.55) or 0
        pose.eye=V(side*(3.5-.8*push),2.35-.15*push,-12.6+push+2.2*closer)
        pose.focus=V(side*.8,1.46,0)
        if j==1 then speaker="乔  岚     /     海燕号" end
        if role=="shock" then
            local count,answer=subtitle:match("^(.-……)(.+)$")
            subtitle=u<1.85 and count or answer
        end
    else
        local x=role=="shock" and 1.5 or ({4.9,6.7,3.4,5.8})[(id+i)%4+1]
        local height,depth=console and 3.6 or 2.7,console and 24.8 or 17.6
        pose.eye=V(side*(x-.56*push),height-.12*push,-depth+.64*push)
        pose.focus=console and V(side*2,-.32,0) or V(side*1.46,1.12,0)
    end
    -- The letterbox is width-limited up to 2:1. Keep the same framing inside it.
    pose.fov=2*math.deg(math.atan(.46/min(2,W.eye.aspectRatio)))
    C.shot(W,g,j,t,pose)
    g.panel={speaker=speaker,line=not beforeSubtitle and t<line[5]+.292 and subtitle or "",level=jaw,
        fade=clamp(1-min(t*3.4,(show.duration-t)*2.78)),row=i,capturing=capturing}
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
        -- Both openings warm up behind the log. Count that time toward its six seconds.
        if g.logStart and ((Time:GetSystemTime()-g.logStart)&0xffffffff)>=E.logDuration*1000 then g.logStart=nil end
        local waiting=g.awaitAnswer or g.logStart~=nil
        if g.opening and not finish then
            if not g.opening:step(dt,waiting) then return true end
            finish=true
        end
        if g.tuning and not finish then
            -- The mixer runs through first-use shader stalls. Render each setup through
            -- the two-frame cut guard, then settle back on the buoy before the first knock.
            local shot=g.signalReady and #show.lines+2 or g.tuning//3
            if shot>#show.lines+1 and waiting then return true end
            g.tuning=g.tuning+1
            dt=0
            local line=show.lines[shot]
            if line then
                portrait(g,g.episode,line[4],0)
                g.submix.gain=0
                return true
            end
            C.hide(W)
            if shot>#show.lines+1 then
                g.signalReady=true;g.tuning=nil
                sound(g.voice,show.clip,.91)
            end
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
        if show.beats and t<show.lines[1][4]-.22 then
            local b=goals[1]
            local hit=t>=beats[3] and 3 or t>=beats[2] and 2 or t>=beats[1] and 1 or 0
            g.echoIndex=hit
            g.pulse=hit>0 and clamp(1-(t-beats[hit])/(hit==3 and .68 or .27)) or 0
            W.cam.position=V(b.x+10-t*2,3.1+t,b.z-20+t*1.6)
            W.cam:LookAt(V(b.x,6.5,b.z));W.eye.fov=42
            g.panel={speaker="听音浮标",line="",level=g.pulse,row=0,fade=clamp(1-6*t),capturing=false}
            W.tick(dt,g);return true
        end
        g.pulse=0
        portrait(g,g.episode,t,dt);return true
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
