-- Stateless switch table shared by live inspection and the matched-pair recorder.
local W=require("archipelago")
local C=require("cast")
local A=require("atmosphere")
local V=Vector3
local M={}
local views={
    {"逆光航行",V(7,3.44,-12.6),V(0,2.7,0),47,17.42,24},
    {"旧岸全景",V(-9,6.5,-30),V(4,19,109),57,17.49,0},
    {"甲板盐痕",V(-5.65,4.12,-9.64),V(0,1.71,-.81),34,16.35,0},
    {"橙帆浮港",V(-6,5,1),V(-42,10,39),38,18.39,0},
    {"林澈",V(1.34,2.38,-10.31),V(.26,1.99,0),23.4,17.44,0,actor=0},
    {"乔岚",V(-2.333,2.18,-6.891),V(-.232,1.76,0),34,17.33,0,actor=1},
    {"蓝光育儿舱",V(3,-15.8,157.9),V(16,-20.87,178),54,17.8,0,dive=true},
    {"云海与断环",V(-2,2.5,117),V(-16,100,369),59,15.84,0,physical=true},
    {"潮汐发电机",V(-155,7.9,242),V(-132,16,288),47,17.36,0,dynamo=true},
    {"海上幼林",V(-29,9,11),V(-38,7.3,26),36,17.21,0,seed=true},
    {"高架暮潮",V(-9,3,147),V(-43,24,244),56,17.51,0},
    {"末班车站",V(-30,31,166),V(-82,28,222),36,18.31,0},
    {"断环灯室",V(39,7,403),V(67,14,442),44,17.38,0},
    {"潮汐环全景",V(-77,73,156),V(-36,79,415),56,17.36,0},
    {"双艏破浪",V(7.4,3.1,10.2),V(.62,1.06,2.2),38,16.6,20},
    {"双泵尾流",V(6.6,8.7,-17.8),V(0,.94,-4.53),47,17.15,22},
    {"帆布透光",V(-37,13,9),V(-43,18,31),42,17.39,0},
    {"海上试航",V(0,3,0),V(0,1,1),37,17.39,0,run=true}}
M.viewCount=#views
---@param eye Vector3
---@param focus Vector3
local function angles(eye,focus)
    local d=(focus-eye):Normalized()
    return math.deg(math.atan(d.x,d.z)),-math.deg(math.asin(d.y))
end
-- One continuous run, viewed from the waterline, the pumps and above the turn.
-- Only the photo proxy moves. The real boat, save and player clock stay put.
local function runSea(p,dt)
    local g=p.proxy
    local t=p.run+dt
    if t>=16 then t=t-16 end
    if p.run==0 or t<p.run then
        g.x,g.z=-150,-350
    end
    p.run=t
    local function ramp(a,b)
        local u=math.min(1,math.max(0,(t-a)/(b-a)))
        return u*u*(3-2*u)
    end
    g.speed=(8+10*ramp(0,4.7))*(1-ramp(10.65,11.52))
    g.yaw=109-94*ramp(7.44,10.83)
    g.bank=-5.1*(ramp(7.4,8.45)-ramp(9.82,10.9))
    local rot=Quaternion(0,g.yaw,0)
    local delta=rot*V(0,0,g.speed*dt)
    g.x,g.z=g.x+delta.x,g.z+delta.z
    local origin=V(g.x,0,g.z)
    if t<4.2 then
        local k=ramp(0,4.2)
        p.name="迎光破浪"
        p.eye=origin+rot*V(13.4-4*k,2.42-.68*k,7.56-1.33*k)
        p.focus=origin+rot*V(.23,.98,1.51+1.53*k)
        p.fov=37
    elseif t<7.45 then
        local k=ramp(4.2,7.45)
        p.name="双泵分流"
        p.eye=origin+rot*V(6.68+1.79*k,4.4+3*k,-15.95-3.6*k)
        p.focus=origin+rot*V(.18,.66,-3.98-1.06*k)
        p.fov=42
    elseif t<12.2 then
        local k=ramp(7.45,11.5)
        p.name=t<10.65 and "转向留痕" or "减速停船"
        p.eye=origin+V(-19.2+14.1*k,26+10*k,-23.6-3.4*k)
        p.focus=origin+V(-8-1.8*k,0,-2-12.2*k)
        p.fov=52
    else
        local k=ramp(12.2,16)
        p.name="余沫消散"
        p.eye=origin+rot*V(8.7-3.7*k,6.1-2.9*k,-19.8+2.25*k)
        p.focus=origin+rot*V(0,.4,-5.61)
        p.fov=43
    end
    p.yaw,p.pitch=angles(p.eye,p.focus)
end
local function seaView(p)
    p.run=nil;p.proxy.yaw=0;p.proxy.bank=0
    local marine=require("bathyscope")
    local i=1+(p.reefIndex or 0)%#marine.views
    p.reefIndex=i
    local row=marine.views[i]
    local v=marine.shots[row[1]]
    local b=W.sites[v[1]]
    local o=V(b.x,0,b.z)
    p.index=7;p.name=row[2]
    p.eye=o+V(v[2],v[3],v[4]);p.focus=o+V(v[5],v[6],v[7]);p.fov=v[8];p.tod=v[9]
    p.native=false;p.still=false;p.actor=nil;p.rain=0;p.damp=nil;p.disabled={};p.feature=6
    local g=p.proxy
    g.mode="dive";g.dive={index=v[1]};g.speed=0;g.submerged=true
    g.x=b.x+22;g.z=b.z+11;g.chapter=0;g.seed=0
    p.yaw,p.pitch=angles(p.eye,p.focus)
    p.seaTime=v[10]-(i==2 and 2.061 or 0)
end
---@type number[]
local hours={5.85,7.13,12,17.41,18.29,23}
---@type [string,string,integer][]
M.features={
    {"portrait","人像主光与轮廓光",5},{"focus","人物景深",6},{"mist","体积雾与空气透视",2},
    {"foam","船尾水花与泡沫",1},{"cloud","原生体积云",8},{"shafts","水下光柱与微粒",7},
    {"wet","雨湿表面",3},{"bloom","灯火泛光",4},{"reflect","屏幕空间反射",4},
    {"bounce","间接光与遮蔽",3},{"sun","太阳投影",3},{"power","潮汐机并网",9},
    {"finish","艇身 PBR 细节",3},{"ocean","波面位移与浮力",2}}
-- Passing through the trial with F6 must not advance the F2 feature list.
function M.subject(p)
    return M.features[p.run and 4 or p.feature]
end
function M.matches(p)
    local feature=M.subject(p)
    return p.index==feature[3] or (feature[1]=="foam" and (p.index==15 or p.index==16 or p.run~=nil))
        or (feature[1]=="sun" and p.index==17)
end
local function new()
    return {index=1,feature=1,disabled={},proxy={mode="play",x=0,z=0,yaw=0,speed=0,bank=0,ending=0,ping=-1,track=0,seed=0,chapter=0}}
end
local function exposure(on)
    local z=A.zone
    z.autoExposureForceTarget=not on
    z.autoExposureMinBrightness=on and .58 or 1
    z.autoExposureMaxBrightness=on and 1.52 or 1
end
function M.reset()
    exposure(false)
    W.flatWake=false;W.flatSea=false;W.simpleHull=false;A.dry=false;A.physical(false,false)
    W.eye.farClip=2750;W.dof.enabled=false;A.sunLamp.castShadows=true
    local z=A.zone;z:SetVolumetricFogEnabled(true);z.depthFogEnable=true;z.heightFogEnable=true
    z:SetSSREnabled(true);z:SetSSGIEnabled(true);z:SetSSAOIntensity(1.6);z:SetBloomMultiScaleIntensity(.34)
    C.hide(W);W.boat:SetDeepEnabled(true)
end
local function preset(p,i)
    p.seaTime=nil;p.reefIndex=nil;p.proxy.x=0;p.proxy.z=0
    local v=views[i];p.index=i;p.name=v[1];p.eye=v[2];p.focus=v[3];p.fov=v[4];p.tod=v[5]
    p.native=v.physical or false;p.rain=0;p.damp=nil;p.actor=v.actor;p.still=false
    p.run=v.run and 0 or nil
    local g=p.proxy;g.yaw=0;g.bank=0;g.speed=v[6];g.mode=v.dive and "dive" or "play";g.dive={index=1}
    g.submerged=v.dive or false;g.chapter=v.dynamo and 3 or 0;g.seed=v.seed and 1 or 0
    p.yaw,p.pitch=angles(p.eye,p.focus)
end
local function draw(p,dt,time)
    local z=A.zone;local off=p.disabled;local g=p.proxy
    if p.actor==nil then C.hide(W) end
    A.tod=p.tod;A.weather=p.rain;A.weatherTarget=p.rain;A.wet=p.damp or p.rain
    A.physical(p.native,not off.cloud)
    W.eye.farClip=p.native and 30000 or 2750
    W.flatWake=off.foam;W.flatSea=off.ocean;W.simpleHull=off.finish;A.dry=off.wet
    A.sunLamp.castShadows=not off.sun
    z:SetVolumetricFogEnabled(not off.mist);z.depthFogEnable=not off.mist;z.heightFogEnable=not off.mist
    z:SetSSREnabled(not off.reflect);z:SetSSGIEnabled(not off.bounce)
    z:SetSSAOIntensity(off.bounce and 0 or 1.6);z:SetBloomMultiScaleIntensity(off.bloom and 0 or .52)
    if views[p.index].dynamo then g.chapter=off.power and 2 or 3 end
    if p.actor==nil then
        W.cam.position=p.eye;W.cam:LookAt(p.focus);W.eye.fov=p.fov
    end
    local t=W.t
    if p.seaTime then W.t=p.seaTime end
    W.tick(dt,g)
    if p.seaTime then p.seaTime=W.t;W.t=t end
    if p.actor~=nil then
        C.shot(W,g,p.actor,time,{listen=p.actor==0 and 1 or .0,gaze=.19,lift=.343,smile=.159,eye=p.eye,focus=p.focus,fov=p.fov,soft=off.portrait})
        if off.focus then W.dof.enabled=false end
    end
    if off.mist then W.veil.enabled=false end
    if off.shafts then W.screen.enabled=false;W.drift:SetDeepEnabled(false) end
end
function M.enter(g,exhibit)
    local p=new()
    -- The two model studies belong to the standalone technical exhibition.
    p.exhibit=exhibit or g.showOnly
    if not p.exhibit then p.feature=4 end
    g.photo=p;p.back={A.tod,A.weather,A.weatherTarget,A.wet,g.hide,W.eye.fov}
    g.mode="photo";g.hide=false;g.engine.gain=.01;g.voice:Stop()
    preset(p,1);draw(p,0,W.t)
end
function M.frame(g,dt,k)
    local p=g.photo
    if k.photo then
        M.reset();g.mode="play";g.photo=nil
        A.tod,A.weather,A.weatherTarget,A.wet,g.hide,W.eye.fov=table.unpack(p.back)
        g:camera(0);W.tick(0,g);return
    end
    if k.reef then seaView(p) end
    if k.lamp and p.proxy.dive then p.proxy.dive.dark=not p.proxy.dive.dark end
    local shortcut=k.trial and 4 or k.third and 3 or k.pick
    if shortcut then
        p.disabled={}
        preset(p,14+shortcut)
        p.feature=shortcut==3 and 11 or 4
    elseif k.preset then
        p.disabled={}
        local i=p.index
        repeat i=1+i%#views until p.exhibit or not views[i].actor
        preset(p,i)
    end
    if k.auto then p.auto=not p.auto;exposure(p.auto) end
    if k.native then p.native=not p.native end
    if k.setting then
        p.disabled={}
        repeat p.feature=1+p.feature%#M.features
        until p.exhibit or not views[M.features[p.feature][3]].actor
        preset(p,M.features[p.feature][3])
        if p.feature==7 then p.damp=1 end
    end
    local key=M.subject(p)[1]
    if k.toggle then
        if key=="cloud" then p.native=true end
        if not M.matches(p) then preset(p,M.features[p.feature][3]);p.disabled={} end
        if key=="wet" then p.damp=1 end
        p.disabled[key]=not p.disabled[key]
    end
    if k.still then p.still=not p.still end
    if k.hour then
        p.hour=1+(p.hour or 0)%#hours
        p.tod=hours[p.hour]
    end
    if k.weather then p.rain=(p.rain>.73 and 0 or p.rain>.13 and .93 or .46);p.damp=nil;if p.rain>.9 then A.strike() end end
    if p.run and not p.still then
        runSea(p,dt)
        draw(p,dt,W.t)
        return
    end
    p.fov=math.min(93,math.max(18,p.fov-(k.wheel or 0)*2))
    if k.drag then p.yaw=p.yaw+k.dx*.18;p.pitch=math.min(85,math.max(-85,p.pitch+k.dy*.18)) end
    local rot=Quaternion(p.pitch,p.yaw,0)
    local d=V((k.right and 1 or 0)-(k.left and 1 or 0),(k.rise and 1 or 0)-(k.sink and 1 or 0),(k.up and 1 or 0)-(k.down and 1 or 0))
    p.eye=p.eye+(rot*d)*(dt*(p.actor~=nil and 1.3 or 13)*(k.fast and 5 or 1))
    if p.reefIndex then p.eye=V(p.eye.x,math.min(-1.72,math.max(-26,p.eye.y)),p.eye.z) end
    p.focus=p.eye+rot*V(0,0,1)
    draw(p,p.still and 0 or dt,W.t)
end
function M.capture(r,g,i)
    if i==1 then g:step(.01,{skip=true});g.mode="play";g.hide=true end
    local j=1+math.floor((i-1)/104)
    local s=(i-1)%104;local on=s>=52
    if j>#M.features then print("TIDE pairs complete");engine:Exit();return end
    local row=M.features[j]
    if s==0 then
        M.reset();r.view=new();preset(r.view,row[3]);W.t=3.8
        require("tidal").angle=24
        if row[1]=="wet" then r.view.damp=1 end
    end
    local p=r.view;p.disabled[row[1]]=not on
    draw(p,0,2.16)
    if s==51 or s==103 then
        r:capture(row[1]..(on and "_on" or "_off"))
        print("TIDE compare",row[1],on,A.air.enabled,A.layer.enabled,renderer:GetNumBatches())
    end
end
return M
