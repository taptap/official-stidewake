-- Echoes / portrait stage. Every transform below is local to its joint.
local V,Q=Vector3,Quaternion
local P=require("parts")
local A=require("atmosphere")
---@type table<string, string[]>
local catalog=require("portraits")
local sin,cos,min,max=math.sin,math.cos,math.min,math.max
local C={crew={}}
local function build(parent,key,mats)
    local n=parent:CreateChild(key)
    local s=n:CreateComponent("StaticModel")
    s.model=assert(cache:GetResource("Model","Models/Echo"..key..".mdl"))
    for i,k in ipairs(catalog["Echo"..key]) do assert(mats[k],k);s:SetMaterial(i-1,mats[k]) end
    s.castShadows=true
    return n
end
local function createActor(root,index,name,detail)
    local n=root:CreateChild("Cast"..index)
    local body=n:CreateChild("Seat")
    local rig=body:CreateChild(name)
    local slots={name.."Iris",name.."Deck",name.."Face","LinCheMouth","LinCheTeeth",detail}
    if name=="QiaoLan" then slots[7]="QiaoLanLashes" end
    P.LoadHarbour(rig,name,slots)
    local model=rig:GetComponent("AnimatedModel") --[[@as AnimatedModel]]
    local function bone(joint)
        local b=model.skeleton:GetBone(joint)
        b.animated=false
        return b.node
    end
    ---@type table<number, Node>
    local eyes={}
    local a={node=n,body=body,model=model,neck=bone("Neck"),head=bone("Head"),eyes=eyes}
    if index==1 then a.pony=bone("Ponytail") end
    for s,prefix in pairs({[-1]="R",[1]="L"}) do
        local upper,lower,hand=bone(prefix.."UpperArm"),bone(prefix.."LowerArm"),bone(prefix.."Hand")
        eyes[s]=bone(prefix.."Eye")
        -- Bring both shoulders forward over the controls.
        upper.position=upper.position+V(-.011*s,-.009,-.017)
        a[s]={upper=upper,lower=lower,hand=hand,hair=bone(prefix.."Hair"),
            clavicle=bone(prefix.."Shoulder"),elbow=bone(prefix.."Elbow"),base=bone(prefix.."ForearmBase"),
            knuckles=bone(prefix.."Knuckles"),fingers=bone(prefix.."Fingers"),
            length=lower.position:Length()*rig.scale.x,forearm=hand.position:Length()*rig.scale.x}
    end
    return a
end
local function portraitLights(actor)
    -- The clustered desktop path needs punctual sources for the hair lights.
    local rig=actor.node:CreateChild("DeckLights")
    actor.lights=rig
    ---@type table<Light, number>
    actor.lampLevels={}
    local function light(p,color,range,gain,gloss)
        local node=rig:CreateChild("Practical")
        node.position=p
        local l=node:CreateComponent("Light")
        l.lightType=LIGHT_POINT;l.radius=.38;l.affectVolumetricFog=false
        -- Silver hair catches more of the rear lights than the pilot's dark bob.
        if actor.pony then gain=gain*(p.z>0 and .62 or .86) end
        l.color=color;l.brightness=gain;l.range=range
        l.punctualLight=true;l.specularIntensity=gloss
        actor.lampLevels[l]=gain
        return l
    end
    local key=light(V(-5.1,5.28,-5.2),Color(1,.85,.75),14,166,.42)
    light(V(3.72,1.6,-4.94),Color(.56,.76,1),11,46,.28)
    light(V(-4.4,5.3,2.3),Color(1,.49,.26),11,210,.37)
    light(V(4.3,4.1,2.44),Color(.32,.63,1),11,145,.35)
    light(V(-1.6,6.5,1.27),Color(1,.73,.55),11,62,.41)
    -- Keep the fill on the same ray to the face, outside the raised hand's arc.
    light(V(-2.09,-4.28,-8.29),Color(1,.82,.68),19,65,0)
    return key
end
function C.create(W)
    local n=W.scene:CreateChild("ChartHouse")
    n.position=V(8,12,-4)
    C.root=n
    build(n,"Cabin",{
        led=P.Material(Color(.17,.93,1),.18,0,V(.08,3.5,4.2)),
        warm=P.Material(Color(1,.472,.132),.19,0,V(5.2,1.45,.275)),
        steel=P.Material(Color(.387,.462,.489),.27,.77),
        seal=P.Material(Color(.046,.081,.098),.417,.2),
        trim=P.Material(Color(.864,.809,.654),.323,.33),
        cloth=P.Material(Color(.128,.206,.228),.71,.1),
        shell=P.Material(Color(.992,.324,.067),.31,.22),
    })
    C.active=false;n:SetDeepEnabled(false)
end
-- The 3D cabin and crew are only needed for the standalone model studies.
function C.prepareCrew()
    if C.crew[0] then return end
    local Knock=require("knock")
    if Knock.available() then
        C.crew[0]=Knock.actor(0,false)
        C.crew[1]=Knock.actor(1,false)
    else
        C.crew[0]=createActor(C.root,0,"LinChe","LinCheDetail")
        C.crew[1]=createActor(C.root,1,"QiaoLan","QiaoLanRain")
    end
    portraitLights(C.crew[0])
    C.key=portraitLights(C.crew[1])
    C.root:SetDeepEnabled(false)
end
function C.show(W)
    if C.active then return end
    C.active=true;C.root:SetDeepEnabled(true)
    W.boat:SetDeepEnabled(false)
    A.SetPortraitLens(true)
end
function C.hide(W)
    if C.active then
        C.active=false;C.root:SetDeepEnabled(false)
        W.dof.enabled=false;W.dof.maxBlur=3.4;W.dof.farBlurScale=.48
        W.boat:SetDeepEnabled(true)
        A.SetPortraitLens(false)
    end
end
local pi=math.pi
---@param goal Vector3
local function arm(a,s,goal,rotation,gesture)
    local b=a[s]
    ---@type Vector3
    local joint=a.body:WorldToLocal(b.upper.worldPosition)
    local upper,lower=b.length,b.forearm
    local pole=V(s*(.27+.37*gesture),-1,.02-.14*gesture)
    local d=goal-joint
    local r=min(upper+lower-.031,max(.5,d:Length()))
    local f=d:Normalized()
    local cross=(pole-f*pole:DotProduct(f)):Normalized()
    local k=(upper^2-lower^2+r*r)/(2*r)
    local elbow=joint+f*k+cross*math.sqrt(max(.0,upper^2-k*k))
    local wrist=joint+f*r
    -- Split the palm roll down the forearm and keep the elbow cap halfway through the bend.
    local humerus=(elbow-joint):Normalized()
    local shoulder=Q(-s*(23-16*gesture),humerus)*Q(b.lower.position:Normalized(),humerus)
    local axis=(wrist-elbow):Normalized()
    local rest=b.hand.position:Normalized()
    local forearm=Q(rotation*rest,axis)*rotation
    b.upper.rotation=b.clavicle.rotation:Inverse()*shoulder
    local bend=Q(rest,shoulder:Inverse()*axis)
    b.lower.rotation=shoulder:Inverse()*forearm
    b.base.rotation=bend:Slerp(b.lower.rotation,.44)
    b.elbow.rotation=Q():Slerp(b.base.rotation,.5)
    b.hand.rotation=forearm:Inverse()*rotation
end
local function mix(a,b,t)return a+(b-a)*t end
local function ease(t)t=max(0,min(1,t));return t*t*(3-2*t) end
local function blink(t)
    return ease((t+.089)/.083)*(1-ease((t-.024)/.128))
end
local function closeup(a,t,o,look)
    if a.pony then
        for i,joint in ipairs(a.pony) do joint.rotation=Q(.44*sin(t*3-i*.2),.34*sin(t*4-i*.2),.52*cos(t*3-i*.2)) end
    end
    local m=a.model
    local jaw,round=o.jaw or 0,o.round or 0
    jaw=jaw*ease((jaw-.055)/.18)*(.77-.11*round)
    m:SetMorphWeight('jawOpen',jaw)
    m:SetMorphWeight('mouthPucker',.63*round)
    m:SetMorphWeight('mouthFunnel',.41*round)
    local brow=o.brow or 0
    m:SetMorphWeight('browInnerUp',max(0,.35*brow))
    for s,key in pairs({[-1]='Right',[1]='Left'}) do
        local u=t-s*.0025
        local lid=max(o.blink or 0,blink((u%3.774-1.01)/1.18),blink((u%6.35-4.56)/1.31))
        m:SetMorphWeight('eyeBlink'..key,lid)
        m:SetMorphWeight('eyeWide'..key,(o.lift or 0)*(1-lid))
        m:SetMorphWeight('browDown'..key,max(0,-.78*brow))
        m:SetMorphWeight('browOuterUp'..key,.65*(o.lift or 0))
        m:SetMorphWeight('mouthLowerDown'..key,jaw*.14)
        m:SetMorphWeight('mouthSmile'..key,max(0,o.smile or 0)*(.6-.09*s)*(1-round))
        local b=a[s]
        b.eye.rotation=Q(look.y*8-1.55,-look.x*9+s*1.63,0)
        b.front.rotation=Q(.72*sin(t*3.85+s),2.35*sin(t*3.5+s),1.45*cos(t*4.2+s))
        b.back.rotation=Q(1.6*sin(t*2.88),.7*sin(t*2+s),.6*cos(t*3+s))
    end
    -- Only the prop hand has articulated fingers on these rigs.
    local s=a.s
    local b=a[s]
    local listening=(o.listen or 0)>0
    local weight=listening and o.listen or (o.reach or 0)
    b.upper.rotation=Q(10,s*12,-s*23)
    b.lower.rotation=Q(39,0,-s*8)
    b.hand.rotation=b.rest
    if weight<=0 then return end
    local target=listening and a.node:WorldToLocal(a.head:LocalToWorld(V(s*.09,.041,-.016))) or V(0,-3.362,-3.17)
    local finger=b.hand:WorldToLocal(b.tip.worldPosition)*10
    local direction=listening and V(-s*.24,1,.25) or V(-s*.45,-.32,-1)
    local palm=Q(finger:Normalized(),direction:Normalized())
    local start=a.node:WorldToLocal(b.hand.worldPosition)
    local wrist=mix(start,target-palm*finger,weight)+V(s*.44,.32,-.65)*sin(pi*weight)
    a:poseArm(s,wrist,b.hand.worldRotation:Slerp(palm,weight))
end
local function perform(a,t,o,look,side)
    if a.lights.enabled~=(not o.soft) then a.lights:SetDeepEnabled(not o.soft) end
    -- Compensate only the portrait rig for the extra exposure above daylight.
    local ev=max(0,A.zone.autoExposureBias-.31)
    if a.lampEV~=ev then
        a.lampEV=ev
        local scale=2^(-ev)
        for light,gain in pairs(a.lampLevels) do light.brightness=gain*scale end
    end
    a.head.rotation=Q(3.2+.48*sin(1.64*t),-.86*sin(t*1.17),.7*sin(t*1.9))
    if a.rig then return closeup(a,t,o,look) end
    if a.pony then a.pony.rotation=Q(-6+2.1*sin(t*2.3),3*sin(t*1.8),3.8*cos(t*2.2)) end
    local m=a.model
    local pucker=(o.round or 0)*.78
    -- A faint tail on the voice envelope should not expose a sliver of teeth.
    local jaw=o.jaw or 0
    m:SetMorphWeight("JawOpen",jaw*ease((jaw-.055)/.18)*(.77-.14*pucker))
    m:SetMorphWeight("Pucker",pucker)
    m:SetMorphWeight("Smile",max(0,o.smile or 0)*(1-.45*pucker))
    local brow=o.brow or 0
    m:SetMorphWeight("BrowUp",min(1,max(0,.04+.88*(o.lift or 0)+.35*max(0,brow))))
    m:SetMorphWeight("BrowIn",max(0,-.78*brow))
    for _,s in ipairs({-1,1}) do
        local u=t-s*.0025
        local lid
        if a.pony then
            lid=max(blink(((u+.41)%3.774-1.42)/1.18),blink(((u+.3)%6.35-4.86)/1.31))
        else
            u=u%8
            lid=max(blink((u-1)/1.19),blink((u-2.53)/.91),blink((u-4.5)/1.38),blink((u-6.625)/1.21))
        end
        m:SetMorphWeight(s<0 and "Blink.R" or "Blink.L",max(lid,o.blink or 0))
        local b=a[s]
        a.eyes[s].rotation=Q(look.y*8-1.55,-look.x*9+s*1.55,0)
        b.hair.rotation=Q(.72*sin(t*3.85+s),2.35*sin(t*3.5+s),1.45*cos(t*4.2+s))
        local f=s==-side and o.listen or 0
        local press=s==side and o.reach or 0
        local lift=sin(pi*f)
        local curl=.64+.31*lift-.23*f-.51*press
        b.clavicle.rotation=Q(0,s*(9+6*press+4*lift),s*(-11+7*f+4*lift+2*press+.84*sin(2.31*t+.2*s)))
        b.knuckles.rotation=Q(0,0,-s*16*curl)
        b.fingers.rotation=Q(0,0,-s*23*curl)
        local p=V(s*1.68,-2.89,-2.22)
        local hand=Q(0,s*99,-s*8)
        if f>0 then
            -- Keep the fingertips below the fringe as the head turns.
            local ear=a.body:WorldToLocal(a.head:LocalToWorld(V(s*.067,.041,-.016)))
            local hold=a.neck.rotation*a.head.rotation*Q(17,0,0)*Q(0,0,s*102)*Q(a.pony and 180 or 163,0,0)
            local fingertip=a.pony and V(1.29,-.07,.04) or V(-1.96,-.235,-.13)
            p=mix(p,ear-hold*fingertip,f)+V(s*.68,.26,-.97)*lift
            hand=hand:Slerp(hold,f)*Q(35*lift,0,0)
        elseif press>0 then
            -- The lit switch is fixed to the cabin, independent of the actor's lean.
            local button=a.body:WorldToLocal(a.node:LocalToWorld(V(0,-3.362,-3.17)))
            local downstroke=a.body.rotation:Inverse()*Q(0,s*122,-s*14)
            p=mix(p,button-downstroke*V(s*2.074,-.143,-.147),press)+V(-s*.11,.34,-.09)*sin(pi*press)
            hand=hand:Slerp(downstroke,press)
        end
        arm(a,s,p,hand,f)
    end
end
function C.shot(W,g,j,t,o)
    if not C.root then C.create(W) end
    C.prepareCrew()
    C.show(W)
    local a=C.crew[j]
    if C.current~=j or not a.node.enabled or C.crew[1-j].node.enabled then
        C.crew[1-j].node:SetDeepEnabled(false);a.node:SetDeepEnabled(true);C.current=j
    end
    local side=j==0 and 1 or -1
    local heave=sin(t*2.52+.38)*.028
    local sway=sin(t*1.241)*.017
    local nod=o.nod or 0;local gaze=o.gaze or 0
    local listen=o.listen or 0
    local lean=o.lean or 0
    local talk=o.jaw or 0
    if a.rig then
        a.rig.position=V(sway,-14.55+heave,-.17*lean)
        a.chest.rotation=Q(-2*lean+.53*sin(t*1.53),-side*4,side*lean*1.73)
    else
        a.body.position=V(sway,heave,-.17*lean)
        a.body.rotation=Q(-2*lean+.53*sin(t*1.53),-side*4-.91*sin(t*.742),sway*32+side*lean*1.73)
    end
    a.neck.rotation=Q(-1.7-4*nod+1.04*sin(t*1.96)+.71*talk,-side*(8+gaze*10)+1.51*cos(t*1.82),side*(listen*5+1.52+cos(t*1.416)*1.136))
    local tilt=o.pitch or 0
    a.neck.rotation=a.neck.rotation*Q(tilt,0,0)
    local look=V(side*(.19+gaze*.41)+.034*math.sin(t*6),o.up or (-.16+.053*sin(t*2.041)),0)
    perform(a,t,o,look,side)
    C.root.position=j==0 and V(8,12,-4) or V(73,8.1,96)
    ---@type Vector3
    local p=C.root.position
    ---@type Vector3
    local eye=o.eye or V(1.85*side,2.149,-6.53)
    local focus=o.focus or V(.352*side,1.76,0)
    W.cam.position=p+eye; W.cam:LookAt(p+focus)
    W.eye.fov=o.fov or 31.6
    ---@type Vector3
    local target=(a.eyes[-1].worldPosition+a.eyes[1].worldPosition)*.5
    W.dof.enabled=true;W.dof.focalDistance=target:DistanceToPoint(p+eye)
    W.dof.focalRange=3.12
    W.dof.maxBlur=j==0 and 5.65 or 6.87;W.dof.farBlurScale=1.18
    W.veil.enabled=false
end
return C
