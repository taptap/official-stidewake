-- Three encounters inside the old coast. World state is derived from the save.
local P=require("parts")
local A=require("atmosphere")
local V,Q=Vector3,Quaternion
local T={rope={},lights={},plants={},angle=0}
local sin,cos,rad=math.sin,math.cos,math.rad
T.goals={{x=-51,z=139,name="听音浮标",radius=31},{x=-132,z=288,name="潮汐发电机",radius=45},
    {x=-36,z=382,name="黄色救生艇",radius=28},{x=4,z=221,name="断桥引航门",radius=17},
    {x=-42,z=39,name="橙帆浮港",radius=43}}
function T.create(W,model,light,mats)
    local a=T.goals
    mats.bark=P.Material(Color(.342,.179,.087),.761,0)
    for _,k in ipairs({"leaf","sprout"}) do
        local m=Material:new();assert(m:SetSurfaceShader("Shaders/BLGL/Orchard.shader"))
        mats[k]=m;T.plants[#T.plants+1]=m
    end
    T.bell=model("Receiver",a[1].x,0,a[1].z,1,0,0,4.23)
    T.flash=light(T.bell,0,10,-2,Color(.11,.86,1),16,1)
    T.generator=model("Dynamo",a[2].x,0,a[2].z,1,31,0,11)
    T.wheel=model("Impeller",a[2].x,19,a[2].z,1,31)
    T.tender=model("Tender",a[3].x,.2,a[3].z)
    T.beacon=light(T.tender,0,2.9,0,Color(.067,.886,1),8,5)
    P.Add(W.scene,"Cylinder",mats.rust,V(-38,.927,26),V(4.45,2.53,4.45))
    P.Add(W.scene,"Cylinder",mats.ochre,V(-38,1.74,26),V(4.62,.24,4.62))
    P.Add(W.scene,"Cylinder",mats.rust,V(-38,2.11,26),V(4.83,.24,4.83))
    T.tree=model("Orchard",-38,2.23,26)
    T.planter=model("Orchard",-38,2.23,26,.227)
    for i=1,6 do
        local a=i*math.pi/3
        T.lights[i]=light(T.generator,14*math.sin(a),19+14*math.cos(a),-3.94,Color(.142,.7,1),14,1.31)
    end
    for i=1,9 do T.rope[i]=P.Add(W.scene,"Cylinder",mats.ochre,V(0,-10,0),1,nil,false) end
    T.posts={}
    for _,sign in ipairs({-1,1}) do
        local p=model("Supply",4+sign*12.7,.032,221,1.18)
        T.posts[#T.posts+1]={p,light(p,0,3,0,Color(.125,.847,1),12,15)}
    end
    T.glow=light(T.bell,0,3,-4,Color(1,.37,.099),16,3)
end
function T.tick(W,g,t,dt,s)
    local z=g.chapter or 0
    local power=z>=3 or g.mode=="sync" and g.syncCount>=2
    T.angle=(T.angle+dt*(power and 42 or 3.7))%360
    T.wheel.rotation=Q(0,31,-T.angle)
    for i,l in ipairs(T.lights) do
        local wave=math.max(0,cos(t*5+i*math.pi/3))
        l.brightness=power and 24+wave*33 or g.mode=="sync" and (g.window and 64 or 4) or 1.83
        l.color=power and Color(.16,.9,1) or g.window and Color(.31,1,.76) or Color(1,.299,.054)
    end
    T.flash.brightness=3+math.max(0,math.sin(3*t))*4+52*(g.pulse or 0)
    T.bell.position=V(-51,.092*sin(t*2.1),139)
    T.bell.rotation=Q(sin(t)*2,0,cos(t*1.27)*2.2)
    T.tree.enabled=g.seed==1;T.planter.enabled=g.seed==2
    if g.seed==2 then
        T.planter.position=W.boat.position+W.boat.rotation*V(.866,1.81,-2.87)
        T.planter.rotation=W.boat.rotation
    end
    for i,m in ipairs(T.plants) do
        m:SetShaderParameter("season",Variant(t));m:SetShaderParameter("gust",Variant(s.weather))
        m:SetShaderParameter("pigment",Variant(i==1 and V(.064,.21,.092) or V(.264,.446,.093)))
    end
    local tow=(z==4 or z==5) and g.track==1 and g.mode~="film"
    local guide=z==4 and g.track==1
    for _,v in ipairs(T.posts) do
        if v[1].enabled~=guide then v[1]:SetDeepEnabled(guide) end
        if guide then v[2].brightness=10+sin(t*4)*6 end
    end
    if T.rope[1].enabled~=tow then
        for _,n in ipairs(T.rope) do n.enabled=tow end
    end
    T.tender.enabled=z>=3
    T.beacon.enabled=z>=3
    if z<3 then return end
    local x,yaw,zz=-36,0,382
    if tow then
        local angle=rad(g.yaw+g.bank*2.56)
        x,zz=g.x-12.63*sin(angle),g.z-12.63*cos(angle)
        yaw=math.deg(angle)
        -- Deflect the trailing capsule at quays and piles.
        for _,b in ipairs(W.blocks) do
            local dx,dz=x-b.x,zz-b.z
            local d=math.sqrt(dx*dx+dz*dz)
            if b.r>0 and d<b.r+2.6 then
                x=b.x+dx*(b.r+2.68)/math.max(.001,d);zz=b.z+dz*(b.r+2.68)/math.max(.001,d)
            end
        end
    elseif z>=6 then x,zz,yaw=-35,13,53 end
    local h=require("spectrum").height(x,zz,t,require("ocean").heightScale)
    T.tender.position=V(x,h+.04,zz);T.tender.rotation=Q(sin(t*1.69)*3,yaw,cos(t*1.43)*3)
    if not tow then return end
    local back=W.boat.position+W.boat.rotation*V(0,.92,-4.52)
    local nose=T.tender.position+T.tender.rotation*V(0,1.14,2.39)
    local prev=back
    for i,n in ipairs(T.rope) do
        local u=i/#T.rope
        local p=back+(nose-back)*u-V(0,sin(math.pi*u)*(.62-math.min(.49,math.abs(g.speed)*.031)),0)
        P.Span(n,prev,p,.076);prev=p
    end
end
return T
