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
local function palette()
    local special={
        eye={.157,.061,.018,.21,.01,1},
        liner={.018,.009,.008,.76,0,2},rim={.342,.126,.082,.351,0,2},
        brows={.089,.039,.017,.78,0,3},
        mouth={.08,.008,.011,.42,0,4},lip={.447,.113,.097,.402,0,5},
        skin={.566,.261,.156,.489,0,6},
        lidtop={.474,.211,.135,.51,0,8},lidlow={.593,.276,.175,.51,0,9},
        hair={.117,.042,.023,.519,.04,7},
        hair2={.182,.071,.031,.451,.04,7},
        fabric={.069,.248,.237,.751,0,10},
        lining={.023,.032,.041,.776,0,10},
        thread={.675,.69,.557,.561,.05,10}
    }
    local pm={}
    local a={}
    for k,v in pairs(special) do
        local m=Material:new()
        assert(m:SetSurfaceShader("Shaders/BLGL/Portrait.shader"))
        a[k]=m
        pm[k]={m,V(v[1],v[2],v[3]),V(v[4],v[5],v[6])}
    end
    local function add(k,r,g,b,rough,metal,glow)
        a[k]=P.Material(Color(r,g,b),rough,metal,glow)
    end
    add("neck",.748,.497,.374,.734,0)
    add("patch",.94,.807,.611,.742,0)
    add("nostril",.211,.087,.058,.87,0)
    add("freckle",.613,.314,.192,.65,0)
    add("led",.17,.93,1,.18,0,V(.08,3.5,4.2))
    add("warm",1,.472,.132,.19,0,V(5.2,1.45,.275))
    add("steel",.387,.462,.489,.27,.77)
    add("seal",.046,.081,.098,.417,.2)
    add("brass",.962,.559,.226,.24,.77)
    add("trim",.864,.809,.654,.323,.33)
    add("cloth",.106,.334,.36,.67,.11);add("shell",.924,.831,.694,.36,.19)
    return a,pm
end
local function pilot(root)
    local n=root:CreateChild("Cast0")
    local body=n:CreateChild("Seat")
    local rig=body:CreateChild("LinChe")
    P.LoadHarbour(rig,"LinChe",{"LinCheIris","LinCheDeck","LinCheFace","LinCheMouth","LinCheTeeth","LinCheDetail"})
    local model=rig:GetComponent("AnimatedModel") --[[@as AnimatedModel]]
    local function bone(name)
        local b=model.skeleton:GetBone(name)
        b.animated=false
        return b.node
    end
    local a={node=n,body=body,model=model,neck=bone("Neck"),head=bone("Head")}
    for s,prefix in pairs({[-1]="R",[1]="L"}) do
        local upper,lower,hand=bone(prefix.."UpperArm"),bone(prefix.."LowerArm"),bone(prefix.."Hand")
        -- The seated pilot brings both shoulders forward over the controls.
        upper.position=upper.position+V(-.011*s,-.009,-.017)
        a[s]={upper=upper,lower=lower,hand=hand,eye=bone(prefix.."Eye"),hair=bone(prefix.."Hair"),
            clavicle=bone(prefix.."Shoulder"),elbow=bone(prefix.."Elbow"),base=bone(prefix.."ForearmBase"),
            knuckles=bone(prefix.."Knuckles"),fingers=bone(prefix.."Fingers"),
            length=lower.position:Length()*rig.scale.x,forearm=hand.position:Length()*rig.scale.x}
    end
    return a
end
local function rescuer(root,m,pm)
    local n=root:CreateChild("Cast1")
    local body=n:CreateChild("Chest")
    build(body,"Jacket1",m)
    local neck=body:CreateChild("Neck")
    neck.position=V(0,.952,0)
    local head=build(neck,"Face1",m)
    head.position=V(0,1.057,.072)
    local a={node=n,neck=neck,head=head,body=body,mats=pm}
    for _,s in ipairs({-1,1}) do
        a[s]={build(body,"Sleeve",m),build(body,"Cuff",m),build(body,s<0 and "Left" or "Right",m)}
    end
    return a
end
local function lamp(n,p,c,range,gain,width,height)
    local node=n:CreateChild("Practical")
    node.position=p
    local l=node:CreateComponent("Light")
    l.color=c;l.brightness=gain;l.range=range
    if width then
        l.lightType=LIGHT_RECT;l.sourceWidth=width;l.sourceHeight=height
        node.rotation=Q(V(0,0,1),(V(0,1.8,0)-p):Normalized())
    else
        l.lightType=LIGHT_POINT;l.punctualLight=false;l.radius=.38
    end
    l.affectVolumetricFog=false
    return l
end
local function portraitLights(actor)
    -- The clustered desktop path needs punctual sources for the hair lights.
    local rig=actor.node:CreateChild("DeckLights")
    actor.lights=rig
    ---@type table<Light, number>
    actor.lampLevels={}
    local function light(p,color,range,gain,gloss)
        local l=lamp(rig,p,color,range,gain)
        l.punctualLight=true;l.specularIntensity=gloss
        actor.lampLevels[l]=gain
    end
    light(V(-5.1,5.28,-5.2),Color(1,.85,.75),14,166,.42)
    light(V(3.72,1.6,-4.94),Color(.56,.76,1),11,46,.28)
    light(V(-4.4,5.3,2.3),Color(1,.49,.26),11,210,.37)
    light(V(4.3,4.1,2.44),Color(.32,.63,1),11,145,.35)
    light(V(-1.6,6.5,1.27),Color(1,.73,.55),11,62,.41)
    -- Keep the fill on the same ray to the face, outside the raised hand's arc.
    light(V(-2.09,-4.28,-8.29),Color(1,.82,.68),19,65,0)
end
function C.create(W)
    local n=W.scene:CreateChild("ChartHouse")
    n.position=V(8,12,-4)
    C.root=n
    local m,pm=palette()
    C.crew[0]=pilot(n)
    C.crew[1]=rescuer(n,m,pm)
    m.cloth=P.Material(Color(.128,.206,.228),.71,.1)
    m.shell=P.Material(Color(.992,.324,.067),.31,.22)
    build(n,"Cabin",m)
    portraitLights(C.crew[0])
    local station=C.crew[1].node
    C.key=lamp(station,V(-3.4,4.86,-4.3),Color(1,.735,.521),12,72.1,3.6,3.43)
    C.kicker=lamp(station,V(-3.23,3.86,-2.583),Color(.611,.873,1),8,29.3)
    C.kicker.punctualLight=true
    C.fill=lamp(station,V(3.14,2.77,-1.73),Color(.28,.71,1),7,17.7)
    C.fill.punctualLight=true
    C.rim=lamp(station,V(2.287,3.59,.956),Color(.115,.816,1),8,82.76)
    C.crew[1].bounce=lamp(station,V(-.6,-.68,-2.98),Color(.12,.61,.83),6,1.56)
    C.active=false;n:SetDeepEnabled(false)
end
function C.hide(W)
    if C.active then
        C.active=false;C.root:SetDeepEnabled(false)
        W.dof.enabled=false;W.dof.maxBlur=3.4;W.dof.farBlurScale=.48
        W.boat:SetDeepEnabled(true)
    end
end
local pi=math.pi
local down=V(0,-1,0)
---@param goal Vector3
local function arm(a,s,goal,rotation,gesture)
    local b=a[s]
    ---@type Vector3
    local joint=a.model and a.body:WorldToLocal(b.upper.worldPosition) or V(1.866*s,-.178+gesture*.128,0)
    local upper,lower=b.length or 2.68,b.forearm or 2.426
    local pole=a.model and V(s*(.27+.37*gesture),-1,.02-.14*gesture) or V(s*(.768-gesture*.325),-1,-.18-gesture*.087)
    local d=goal-joint
    local r=min(upper+lower-.031,max(.5,d:Length()))
    local f=d:Normalized()
    local cross=(pole-f*pole:DotProduct(f)):Normalized()
    local k=(upper^2-lower^2+r*r)/(2*r)
    local elbow=joint+f*k+cross*math.sqrt(max(.0,upper^2-k*k))
    local wrist=joint+f*r
    if a.model then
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
        return
    end
    b[1].position=joint;b[1].rotation=Q(down,(elbow-joint):Normalized())
    b[2].position=elbow;b[2].rotation=Q(down,(wrist-elbow):Normalized())
    b[3].position=wrist;b[3].rotation=rotation
end
local function mix(a,b,t)return a+(b-a)*t end
local function ease(t)t=max(0,min(1,t));return t*t*(3-2*t) end
local function blink(t)
    return ease((t+.089)/.083)*(1-ease((t-.024)/.128))
end
local function performPilot(a,t,o,look,listen,reach)
    if a.lights.enabled~=(not o.soft) then a.lights:SetDeepEnabled(not o.soft) end
    -- Compensate only the portrait rig for the extra exposure above daylight.
    local ev=max(0,A.zone.autoExposureBias-.31)
    if a.lampEV~=ev then
        a.lampEV=ev
        local scale=2^(-ev)
        for light,gain in pairs(a.lampLevels) do light.brightness=gain*scale end
    end
    a.head.rotation=Q(3.2+.48*sin(1.64*t),-.86*sin(t*1.17),.7*sin(t*1.9))
    local m=a.model
    local pucker=(o.round or 0)*.78
    -- A faint tail on the voice envelope should not expose a sliver of teeth.
    local jaw=o.jaw or 0
    m:SetMorphWeight("JawOpen",jaw*ease((jaw-.055)/.18)*(.77-.14*pucker))
    m:SetMorphWeight("Pucker",pucker)
    m:SetMorphWeight("Smile",max(0,o.smile or 0)*(1-.45*pucker))
    m:SetMorphWeight("BrowUp",min(1,max(0,.04+.75*(o.lift or 0))))
    m:SetMorphWeight("BrowIn",max(0,-.45*(o.brow or 0)))
    for _,s in ipairs({-1,1}) do
        local u=(t-s*.0025)%8
        local lid=max(blink((u-1)/1.19),blink((u-2.53)/.91),blink((u-4.5)/1.38),blink((u-6.625)/1.21))
        m:SetMorphWeight(s<0 and "Blink.R" or "Blink.L",max(lid,o.blink or 0))
        local b=a[s]
        b.eye.rotation=Q(look.y*8-1.55,-look.x*9+s*1.55,0)
        b.hair.rotation=Q(.72*sin(t*3.85+s),2.35*sin(t*3.5+s),1.45*cos(t*4.2+s))
        local f=s<0 and listen or 0
        local press=s>0 and reach or 0
        local lift=sin(pi*f)
        local curl=.64+.31*lift-.23*f-.51*press
        b.clavicle.rotation=Q(0,s*(9+6*press+4*lift),s*(-11+7*f+4*lift+2*press+.84*sin(2.31*t+.2*s)))
        b.knuckles.rotation=Q(0,0,-s*16*curl)
        b.fingers.rotation=Q(0,0,-s*23*curl)
        local p=V(s*1.68,-2.89,-2.22)
        local hand=Q(0,s*99,-s*8)
        if f>0 then
            -- Keep the fingertips below the fringe as the head turns.
            local ear=a.body:WorldToLocal(a.head:LocalToWorld(V(-.067,.041,-.016)))
            local hold=a.neck.rotation*a.head.rotation*Q(17,0,0)*Q(0,0,-102)*Q(163,0,0)
            p=mix(p,ear-hold*V(-1.96,-.235,-.13),f)+V(-.68,.26,-.97)*lift
            hand=hand:Slerp(hold,f)*Q(35*lift,0,0)
        elseif press>0 then
            -- The lit switch is fixed to the cabin, independent of the actor's lean.
            local button=a.body:WorldToLocal(a.node:LocalToWorld(V(0,-3.362,-3.17)))
            local downstroke=a.body.rotation:Inverse()*Q(0,122,-14)
            p=mix(p,button-downstroke*V(2.074,-.143,-.147),press)+V(-.11,.34,-.09)*sin(pi*press)
            hand=hand:Slerp(downstroke,press)
        end
        arm(a,s,p,hand,f)
    end
end
local function performRescuer(a,t,o,look,listen,reach,heave)
    local b=max(blink((t+.41)%3.774-1.42),blink((t+.3)%6.35-4.86),o.blink or 0.0)
    a.bounce.brightness=1.56+.15*sin(t*4.64)+(o.jaw or 0)*.51
    for _,item in pairs(a.mats) do
        local m=item[1]
        m:SetShaderParameter("tone",Variant(item[2]));m:SetShaderParameter("surface",Variant(item[3]))
        m:SetShaderParameter("expression",Variant(V(b,o.brow or 0,o.lift or 0)))
        m:SetShaderParameter("look",Variant(look));m:SetShaderParameter("speech",Variant(V(o.jaw or 0,o.smile or 0,o.round or 0)))
        m:SetShaderParameter("breath",Variant(V(sin(t*3.851)+.5*sin(t*6),cos(t*4.2),1)))
    end
    for _,s in ipairs({-1,1}) do
        local f=s==1 and listen or 0
        local press=s==-1 and reach or 0
        local p=V(s*1.32,-3.14,-2.883+heave)
        p=mix(p,V(s*1.284,1.188,-.182-.376*sin(pi*f)),f)
        p=mix(p,V(s*.331,-2.687+.28*sin(pi*press),-2.832),press)
        local rotation=Q(73+f*92-press*18,-s*13+s*f*39,s*8+s*press*21)
        arm(a,s,p,rotation,f)
    end
end
function C.shot(W,g,j,t,o)
    if not C.active then C.root:SetDeepEnabled(true);C.active=true;W.boat:SetDeepEnabled(false) end
    local a=C.crew[j]
    if C.current~=j or not a.node.enabled or C.crew[1-j].node.enabled then
        C.crew[1-j].node:SetDeepEnabled(false);a.node:SetDeepEnabled(true);C.current=j
    end
    local side=j==0 and 1 or -1
    local heave=sin(t*2.52+.38)*.028
    local sway=sin(t*1.241)*.017
    local nod=o.nod or 0;local gaze=o.gaze or 0
    local listen=o.listen or 0
    local reach=o.reach or 0
    local lean=o.lean or 0
    local talk=o.jaw or 0
    a.body.position=V(sway,heave,-.17*lean)
    a.body.rotation=Q(-2*lean+.53*sin(t*1.53),-side*4-.91*sin(t*.742),sway*32+side*lean*1.73)
    a.neck.rotation=Q(-1.7-4*nod+1.04*sin(t*1.96)+.71*talk,-side*(8+gaze*10)+1.51*cos(t*1.82),side*(listen*5+1.52+cos(t*1.416)*1.136))
    local tilt=o.pitch or 0
    a.neck.rotation=a.neck.rotation*Q(tilt,0,0)
    local look=V(side*(.19+gaze*.41)+.034*math.sin(t*6),o.up or (-.16+.053*sin(t*2.041)),0)
    if j==0 then performPilot(a,t,o,look,listen,reach)
    else
        performRescuer(a,t,o,look,listen,reach,heave)
        C.key.brightness=o.soft and 0 or 72.1+.3*heave
        C.kicker.brightness=o.soft and 0 or 29.3
        C.fill.brightness=o.soft and 0 or 17.7
        C.rim.brightness=o.soft and 0 or 82.76+talk*.81
    end
    C.root.position=j==0 and V(8,12,-4) or V(73,8.1,96)
    local p=C.root.position
    local eye=o.eye or V(1.85*side,2.149,-6.53)
    local focus=o.focus or V(.352*side,1.76,0)
    W.cam.position=p+eye; W.cam:LookAt(p+focus)
    W.eye.fov=o.fov or 31.6
    local target=j==0 and (a[-1].eye.worldPosition+a[1].eye.worldPosition)*.5 or p+V(0,2,-.731)
    W.dof.enabled=true;W.dof.focalDistance=(target-W.cam.position):Length()
    W.dof.focalRange=j==0 and 3.12 or 1.142
    W.dof.maxBlur=j==0 and 5.65 or 6.87;W.dof.farBlurScale=1.18
    W.veil.enabled=false
end
return C
