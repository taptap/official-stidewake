-- Five seconds on Channel Nine. Use the same chart house as the later calls,
-- but release the close-up rigs before the crew takes its seats again.
local W=require('archipelago')
local A=require('atmosphere')
local C=require('cast')
local P=require('parts')
local wardrobe={
    TrialIce={'IceFace','IceLens','IceLashes','IceTeeth','IceDuct','IceShirt','IceCans','IceTowel','IceBody','IceHair'},
    TrialSun={'SunLashes','SunLens','SunDuct','SunFace','SunTeeth','SunShirt','SunCans','SunBody','SunHair'},
    DeepPort={'Rubber','Seal','Machined','Gunmetal','Flooded','SaltGlass'},
    ChannelNine={'Rubber','Gunmetal','Seal','Volt','TX','Machined'},
}
local V,Q=Vector3,Quaternion
local min,max,sin,cos=math.min,math.max,math.sin,math.cos
---@class TideKnock
---@field game TideVoyage
---@field clip Sound
---@field captureMode SkyCaptureUpdateMode
---@field gamma? Vector4
---@field warmup integer
---@field logStart integer
---@field started boolean
local stage={};stage.__index=stage
local ice,sun,cabin,radio,here

local function light(parent,x,y,z,r,g,b,power,shadow)
    local n=parent:CreateChild('Practical')
    n.position=V(x,y,z)
    local l=n:CreateComponent('Light')
    l.lightType=LIGHT_POINT;l.range=12
    l.color=Color(r,g,b);l.brightness=power;l.specularIntensity=.74
    l.affectVolumetricFog=false;l.punctualLight=true
    if shadow then
        n.direction=V(-x,1.6-y,-z):Normalized()
        l.lightType=LIGHT_SPOT;l.fov=73;l.castShadows=true
        l.shadowBias=BiasParameters(.000035,1.15,.005)
        l.shadowIntensity=shadow
    end
    return l
end

function stage.actor(index,opening)
    local name=index==0 and 'TrialSun' or 'TrialIce'
    local s=index==0 and 1 or -1
    local n=C.root:CreateChild(opening and name or 'Cast'..index)
    local rig=n:CreateChild('Rig')
    P.LoadHarbour(rig,name,wardrobe[name])
    rig:SetScale(10);rig.position=V(0,-14.55,0)
    local model=rig:GetComponent('AnimatedModel') --[[@as AnimatedModel]]
    local a={n=n,rig=rig,m=model,s=s}
    local function bone(key)
        local b=assert(model.skeleton:GetBone(key),key)
        b.animated=false
        return b.node
    end
    a.head=bone('head');a.neck=bone('neck_01');a.chest=bone('spine_03')
    if s<0 then
        a.pony={}
        for i=1,7 do a.pony[i]=bone('hair_ponytail_0'..i) end
    end
    for sign,suffix in pairs({[-1]='r',[1]='l'}) do
        local arm={upper=bone('upperarm_'..suffix),lower=bone('lowerarm_'..suffix),hand=bone('hand_'..suffix),
            clav=bone('clavicle_'..suffix),eye=bone('eye_'..suffix..(s==1 and '_02' or '')),
            front=bone('hair_front_01_'..suffix),back=bone('hair_back_01_'..suffix)}
        a[sign]=arm
        if opening and sign==s then
            a.fingers={}
            for i,finger in ipairs({'index','middle','ring','pinky','thumb'}) do
                local joints={}
                for k=1,3 do joints[k]=bone(finger..'_0'..k..'_'..suffix) end
                a.fingers[i]=joints
            end
        else
            arm.upper.rotation=Q(10,sign*12,-sign*23)
            arm.lower.rotation=Q(39,0,-sign*8)
            if not opening and sign==s then
                arm.tip=bone('index_03_'..suffix)
                arm.rest=arm.hand.rotation
            end
        end
    end
    if not opening then
        a.poseArm=stage.arm
        a.node=n;a.model=model;a.eyes={[-1]=a[-1].eye,[1]=a[1].eye}
    end
    return a
end

function stage.available()
    if not cache:Exists('Sounds/SeaKnock.wav') then return false end
    for name,slots in pairs(wardrobe) do
        if not cache:Exists('Models/'..name..'.mdl') or not cache:Exists('Prefabs/Harbour/'..name..'.xml') then return false end
        for _,key in ipairs(slots) do
            if not cache:Exists('Materials/Harbour/'..key..'.xml') then return false end
        end
    end
    return true
end

---@param game TideVoyage
---@return TideKnock|nil
function stage.new(game)
    if not stage.available() then return end
    return setmetatable({game=game,warmup=0,logStart=Time:GetSystemTime(),started=false},stage)
end

function stage:prepare()
    -- A replay may start in a storm. Relight the close-ups at the original dusk.
    self.tod,self.weather,self.target,self.wet=A.tod,A.weather,A.weatherTarget,A.wet
    A.tod,A.weather,A.weatherTarget,A.wet=17.48,0,0,0
    -- The web composite lifts the midtones, especially in the chart house.
    if GetPlatform()=='Web' and graphics:GetDeferredSupport() then self.gamma=A.zone.colorGamma end
    -- A sky recapture on the cut can leave the receiver's seat empty for one
    -- frame. Capture dusk during warm-up and keep that lighting for both shots.
    self.captureMode=A.capture.updateMode
    A.capture.updateMode=SKY_CAPTURE_MANUAL
    if A.capture.supported then A.capture:RequestCapture() end
    ice=stage.actor(1,true);sun=stage.actor(0,true)
    cabin=assert(C.root:GetChild('Cabin'))
    local port=ice.n:CreateChild('Scuttle')
    P.LoadHarbour(port,'DeepPort',wardrobe.DeepPort)
    port.position=V(-.91,1.81,-3.39)
    radio=sun.n:CreateChild('Receiver')
    P.LoadHarbour(radio,'ChannelNine',wardrobe.ChannelNine)
    radio.scale=V(.9,1.62,1)
    light(ice.n,3.22,4.30,-5.12,1,.74,.42,370,.74)
    light(ice.n,-3.9,4.15,-4.7,.63,.69,1,88)
    ice.shimmer=light(ice.n,-3.25,3.5,1.68,.71,.84,1,546,.045)
    light(ice.n,2.43,5.7,1.91,1,.64,.36,443,.09)
    light(ice.n,-1,-1.6,-5.4,1,.66,.47,34)
    light(sun.n,4.56,3.65,-4.15,1,.70,.38,361,.53)
    light(sun.n,-4.65,3.55,-5.02,.50,.61,1,82)
    light(sun.n,-3.39,3.7,2.56,.22,.45,1,495,.026)
    light(sun.n,3.46,4.85,1.94,1,.56,.26,468,.08)
    light(sun.n,0,-2.86,-5.47,1,.67,.54,35)
    C.root:SetDeepEnabled(false)
    self.clip=assert(cache:GetResource('Sound','Sounds/SeaKnock.wav'))
end

function stage:close()
    if not ice then return end
    self.game.voice:Stop()
    A.tod,A.weather,A.weatherTarget,A.wet=self.tod,self.weather,self.target,self.wet
    if self.gamma then A.zone.colorGamma=self.gamma end
    A.capture.updateMode=self.captureMode
    if A.capture.supported then A.capture:RequestCapture() end
    ice.n:Remove();sun.n:Remove()
    ice,sun,cabin,radio,here=nil,nil,nil,nil,nil
end

local function ease(t,a,b)
    local x=max(0,min(1,(t-a)/(b-a)))
    return x*x*(3-2*x)
end
local function bump(t,a,b,c)return ease(t,a,b)*(1-ease(t,b,c)) end
local function blink(t,x)return ease(t,x-2.05,x)*(1-ease(t,x+.5,x+3.44)) end

-- Beat positions are in 24 fps audio frames. Sample between them at the display rate.
local call={{0,0},{37,0},{40,.06},{42,.21,0,.34},{44,.27,0,.35},{45.7,.12},{47.4,.52,.24},{49,0,.045},{50,.17,.72},{51.8,.28,.81},{55,.075,.29},{58,.023}}
local reply={{58,.01},{68,.035},{72,.095},{76,.03},{79.4,.1,0,.24},{82,.47,0,.31},{84.2,.56,0,.29},{87,.18},{89,.045},{92,.1,0,.24},{94.5,.16,.1,.35},{97.5,.26,0,.48},{99.4,.09,.08},{102,.49,.64},{104,.35,.79},{107.5,.085,.17},{111,.03},{119,.012}}
local function speech(track,f)
    for i=2,#track do
        local a,b=track[i-1],track[i]
        if f<=b[1] then
            local w=ease(f,a[1],b[1])
            local function at(j)return (1-w)*(a[j] or 0)+w*(b[j] or 0) end
            return at(2),at(3),at(4)
        end
    end
    return 0,0,0
end

local function expression(a,f,lid,wide,worry,press,gaze,tilt,breath,relief)
    local jaw,round,stretch=speech(a==ice and call or reply,f)
    jaw=jaw+breath
    local m=a.m
    m:SetMorphWeight('jawOpen',jaw)
    m:SetMorphWeight('mouthClose',jaw*press*.55)
    m:SetMorphWeight('mouthPucker',.63*round)
    m:SetMorphWeight('mouthFunnel',.41*round)
    m:SetMorphWeight('browInnerUp',worry)
    for s,key in pairs({[-1]='Right',[1]='Left'}) do
        local b=a[s]
        b.eye.rotation=Q(tilt,gaze+s*1.63,0)
        local pinch=press*(1-.16*s)
        m:SetMorphWeight('eyeBlink'..key,lid)
        m:SetMorphWeight('eyeWide'..key,wide*(1-lid)*(1-.65*pinch))
        m:SetMorphWeight('eyeSquint'..key,(pinch*.73+relief*.22)*(1-lid))
        m:SetMorphWeight('browDown'..key,pinch)
        m:SetMorphWeight('browOuterUp'..key,wide*(.63+s*.23))
        m:SetMorphWeight('mouthStretch'..key,stretch)
        m:SetMorphWeight('mouthLowerDown'..key,jaw*.14)
        m:SetMorphWeight('mouthUpperUp'..key,stretch*.29)
        m:SetMorphWeight('mouthFrown'..key,(pinch*.56+worry*.33)*(1-round)*(1-relief))
        m:SetMorphWeight('mouthSmile'..key,relief*(.48-.09*s)*(1-round))
        local drag=a==ice and sin(f*.113+s)*2.4 or 5*bump(f,63,77,90)-2.5*bump(f,77,91,105)
        b.front.rotation=Q(drag*.7,drag,drag*s*.8+1.3*sin(f*.132+s))
        b.back.rotation=Q(1.6*sin(f*.12),drag*1.7,s*drag*.6)
    end
end

-- The grip follows a prop or the glass in cabin space, independent of chest movement.
function stage.arm(a,s,goal,rotation,curl)
    local b=a[s]
    local joint=a.n:WorldToLocal(b.upper.worldPosition)
    local upper=b.lower.position:Length()*10;local lower=b.hand.position:Length()*10
    local d=goal-joint;local axis=d:Normalized()
    local r=min(upper+lower-.001,d:Length())
    local k=(upper^2-lower^2+r*r)/(2*r)
    local pole=V(.38*s,-1,.06)
    local elbow=joint+axis*k+(pole-axis*pole:DotProduct(axis)):Normalized()*math.sqrt(max(0,upper^2-k*k))
    local u=(elbow-joint):Normalized();local v=(goal-elbow):Normalized()
    local q=Q(-s*25,u)*Q(b.lower.position:Normalized(),u)
    local fore=Q(rotation*b.hand.position:Normalized(),v)*rotation
    b.upper.rotation=b.clav.worldRotation:Inverse()*q
    b.lower.rotation=q:Inverse()*fore
    b.hand.rotation=fore:Inverse()*rotation
    if not curl then return end
    for i=1,4 do
        local hand=a.fingers[i]
        hand[1].rotation=Q(0,0,-s*(curl*(43+i*2.5)))
        hand[2].rotation=Q(0,0,-s*curl*(i==1 and 76 or 65))
        hand[3].rotation=Q(0,0,-s*curl*54)
    end
    local thumb=a.fingers[5]
    if s<0 then
        thumb[1].rotation=Q(-21,-20,18);thumb[2].rotation=Q(-18,-19,12);thumb[3].rotation=Q(-31,-12,16)
    else
        thumb[1].rotation=Q(12,27,-4);thumb[2].rotation=Q(-7,22,0);thumb[3].rotation=Q(-9,14,0)
    end
end

local function knock(f)
    local hit=bump(f,1.3,5,10.6)+bump(f,13.7,17,23.5)+ease(f,24.8,29)*(1-ease(f,32,42))
    local speak=ease(f,30,48);local wait=ease(f,44,57)
    -- Brace before contact. The long knock breaks her concentration, then she listens.
    local brace=.33+.29*hit+.19*bump(f,18,27,36)
    local search=ease(f,30,39)
    local tension=brace*(1-search)+.22*bump(f,40,47,55)
    ice.rig.position=V(.066*sin(f*.079),-14.56+.033*cos(f*.139),-.046*hit-.31*speak)
    ice.chest.rotation=Q(-1.2-.69*hit-.9*speak,4.6,-1.5+.75*speak)
    ice.neck.rotation=Q(-1.4+.53*sin(f*.18)+3.25*speak,4.5-4.4*speak,-5.2+6.3*speak)
    ice.head.rotation=Q(-1.76*bump(f,21,29,38)+1.1*search-1.82*wait,1.58*cos(f*.12),4.2*wait)
    for i,joint in ipairs(ice.pony) do
        local lag=f-i*1.16
        joint.rotation=Q(.44*sin(lag*.19)+.57*sin(lag*.52)*(1-speak),.34*sin(lag*.17),.52*cos(lag*.14))
    end
    ice[-1].clav.rotation=Q(0,-12-5*hit,-4*hit)
    local glance=ease(f,1,4)-ease(f,20,24)
    local wide=.05+.53*search-.21*bump(f,41,47,55)
    local worry=.12+.16*hit+.46*search+.18*wait
    expression(ice,f,blink(f,29),wide,worry,tension,-3+glance*5.4-2*speak+1.6*wait,
        -1.7-4.1*glance+1.4*search,.12*bump(f,31,36,40)+.06*ease(f,54,58),0)
    -- Put the middle knuckle on the fixed glass plane (z = -3.376) on each beat.
    local wrist=V(-2.09+.12*hit-.07*speak,1.20+.034*sin(f*.43)+.23*hit-.79*speak,-1.31-1.064*hit+.3*speak)
    local angle=Q(-10+20*(1-hit)-11*speak,-7+6*sin(f*.2)*(1-hit),8+6*(1-hit))
    stage.arm(ice,ice.s,wrist,angle*Q(.435630,.532125,-.503543,-.522985),.96+.05*hit-.21*speak)
    ice.shimmer.brightness=546+32*cos(f*.145)
    W.cam.position=C.root.position+V(-.91,1.73,-9.52)
    W.cam:LookAt(C.root.position+V(-.91,1.73,0));W.eye.fov=24.5
end

local function listen(f)
    -- Eyes lead the chin. Hold on the intake of breath before “姐”, not mid-syllable.
    local catch=ease(f,64,74);local lift=ease(f,73,92);local question=bump(f,85,102,117)
    local gaze=ease(f,61.7,65);local release=ease(f,103,117)
    local shock=ease(f,63,69)*(1-ease(f,77,91))
    local doubt=bump(f,81,91,104)
    sun.rig.position=V(.079*lift,-14.57+.035*sin(f*.12)+.038*catch,-.19*lift-.13*question)
    sun.chest.rotation=Q(-3+2.39*catch,-5-1.3*catch,1.25-.72*lift)
    sun.neck.rotation=Q(-9.3+10.6*catch-1.95*question,-9.2-1.8*catch+5.3*lift,4.1-4.83*catch-3.45*question)
    sun.head.rotation=Q(-1.2+1.55*shock-2*doubt+1.4*release,-1.6+4.5*lift,-2.6*release-2.2*doubt)
    local wide=.04+.72*shock+.28*question+.09*lift
    local worry=.09+.47*shock+.58*lift-.41*release
    local pinch=.48*(1-gaze)+.38*doubt
    expression(sun,f,blink(f,61.5),wide,worry,pinch,-3-7.2*gaze+5.2*catch+1.55*release,
        -8+10*gaze-4.4*catch+1.1*question,.135*bump(f,64,71,77),release)
    sun[1].clav.rotation=Q(0,10+5*lift,3*lift)
    local palm=Q(5+7*lift,-11+6*lift,5+6*lift)
    local hand=V(1.52-.29*lift+.1*release,-.25+.64*lift-.21*release+.04*cos(.2*f),-.89-.51*lift+.08*release)
    stage.arm(sun,sun.s,hand,palm*Q(.660514,.743335,.087112,-.059880),.578)
    radio.position=hand+palm*V(-.098,.454,-.575)
    radio.rotation=palm
    local move=ease(f,58,118)
    W.cam.position=C.root.position+V(-2.27+1.42*move,1.85+.09*move,-7.45+.53*move)
    W.cam:LookAt(C.root.position+V(.57,1.35+.22*move,-.4));W.eye.fov=31-1.85*move
end

local function pose(f,g,dt)
    local a=f<58 and ice or sun
    if not C.active or here~=a then
        if not C.active then
            C.show(W)
            for _,actor in pairs(C.crew) do actor.node:SetDeepEnabled(false) end
        end
        ice.n:SetDeepEnabled(a==ice);sun.n:SetDeepEnabled(a==sun);cabin:SetDeepEnabled(a==sun)
        C.root.position=a==ice and V(73,8.1,96) or V(8,12,-4)
        if g.opening.gamma then A.zone.colorGamma=Vector4(1,1,1,a==ice and .96 or .92) end
        here=a
    end
    if a==ice then knock(f) else listen(f) end
    -- Keep the knuckles and receiver in the same 16:9 gate on narrower displays.
    local aspect=graphics.width/graphics.height
    if aspect<16/9 then
        W.eye.fov=2*math.deg(math.atan(math.tan(math.rad(W.eye.fov)/2)*(16/9)/aspect))
    end
    W.tick(dt,g)
    W.dof.enabled=true
    local target=(a[-1].eye.worldPosition+a[1].eye.worldPosition)*.5
    W.dof.focalDistance=(target-W.cam.position):Length()-(a==ice and .95 or 0)
    W.dof.focalRange=a==ice and 3.56 or 1.04
    W.dof.maxBlur=a==ice and 4.2 or 25;W.dof.farBlurScale=3
    W.veil.enabled=false
end

function stage:step(dt)
    local g=self.game
    -- Warm the harbour and both close-ups behind the connection screen. The
    -- first material compilation must not consume the first two knocks.
    if self.warmup<12 then
        self.warmup=self.warmup+1
        if self.warmup==5 then self:prepare() end
        if self.warmup<=4 then W.tick(0,g)
        else pose(self.warmup<=8 and 70 or 0,g,0) end
        return
    end
    if g.awaitAnswer then return end
    if not self.started then
        -- The log is already on screen during WebGPU warm-up. Count that time once.
        if ((Time:GetSystemTime()-self.logStart)&0xffffffff)<6000 then return end
        self.started=true;g.voice:Play(self.clip,0,.94)
    else
        g.lineTime=max(g.lineTime+dt,g.voice.timePosition-.019)
    end
    if g.lineTime+1e-6>=self.clip.length then return true end
    pose(g.lineTime*24,g,dt)
end

local function bubbles(vg,mid,f)
    nvgSave(vg);nvgTranslate(vg,mid,0)
    for i=1,112 do
        local x=550*sin(i*12.32)+4*sin(.09*f+i)
        local y=(i*71.17-f*(.32+i%5*.28))%720
        if (x/562)^2+((y-337)/411)^2<1 and (x<20 or x>364) then
            nvgBeginPath(vg);nvgCircle(vg,x,y,.5+.28*(i%5))
            nvgFillColor(vg,nvgRGBA(169,235,248,math.floor(39+29*sin(i+.21*f))));nvgFill(vg)
        end
    end
    for j=0,2 do
        local t=f-5-12*j
        if t>=0 and t<37 then
            nvgGlobalAlpha(vg,min(1,(t+1)/3,(37-t)/10))
            for n=1,5 do
                local u=5*j+n
                local x=-219+92*cos(5.2*u)+(.47*t+3)*sin(.34*t+u)
                local y=294+16*sin(u*14.3)-t*(4.3+3.2*sin(.75*u)^2)-.075*t*t
                local r=(1.4+((u*13)%8)^2*.16)*(1+.007*t)
                nvgBeginPath(vg);nvgCircle(vg,x,y,r)
                nvgFillPaint(vg,nvgRadialGradient(vg,x+.09*r,y-.12*r,.38*r,1.11*r,nvgRGBA(1,21,37,52),nvgRGBA(149,232,248,131)));nvgFill(vg)
                nvgBeginPath(vg);nvgArc(vg,x,y,r*.81,3.72,5.26,NVG_CW)
                nvgStrokeWidth(vg,max(.8,r*.19));nvgStrokeColor(vg,nvgRGBA(220,255,255,232));nvgStroke(vg)
                nvgBeginPath(vg);nvgCircle(vg,x+.49*r,y+.46*r,.15*r)
                nvgFillColor(vg,nvgRGBA(179,243,255,181));nvgFill(vg)
            end
        end
    end
    nvgRestore(vg)
end

---@param vg NVGContextWrapper
function stage:draw(vg,w,h)
    local f=self.game.lineTime*24
    local scale=min(w/1280,h/720)
    local x,y=(w-1280*scale)/2,(h-720*scale)/2
    nvgSave(vg);nvgTranslate(vg,x,y);nvgScale(vg,scale,scale)
    local underwater=f<58
    if underwater then bubbles(vg,640,f) end
    nvgBeginPath(vg);nvgRect(vg,0,455,1280,265)
    nvgFillPaint(vg,nvgLinearGradient(vg,0,455,0,692,nvgRGBA(9,10,23,0),nvgRGBA(9,10,23,229)));nvgFill(vg)
    local accent=underwater and nvgRGBA(255,194,108,255) or nvgRGBA(149,222,231,255)
    nvgBeginPath(vg);nvgRect(vg,442,596,79,1);nvgRect(vg,759,596,79,1)
    nvgRect(vg,620,686,6,3);nvgRect(vg,631,686,6,3);nvgRect(vg,642,686,18,3)
    nvgFillColor(vg,accent);nvgFill(vg)
    nvgFontFace(vg,'Tide Heading');nvgTextAlign(vg,NVG_ALIGN_CENTER|NVG_ALIGN_MIDDLE)
    nvgFontSize(vg,19)
    nvgText(vg,640,596,underwater and '乔岚    /    水下救生舱' or '林澈    /    海燕号',nil)
    local line=underwater and '海燕号，听得到不？我出不去了！' or '两短一长……姐！是你！'
    nvgFontSize(vg,30)
    nvgFillColor(vg,nvgRGBA(0,4,10,212));nvgFontBlur(vg,3);nvgText(vg,640,648,line,nil)
    nvgFontBlur(vg,0);nvgFillColor(vg,nvgRGBA(254,249,235,255));nvgText(vg,640,646,line,nil)
    nvgRestore(vg)
    if x<=0 and y<=0 then return end
    nvgBeginPath(vg)
    if x>0 then nvgRect(vg,0,0,x,h);nvgRect(vg,w-x,0,x,h) end
    if y>0 then nvgRect(vg,0,0,w,y);nvgRect(vg,0,h-y,w,y) end
    nvgFillColor(vg,nvgRGBA(2,6,9,255));nvgFill(vg)
end
return stage
