-- Forty seconds of in-engine coverage. Match cuts occur on six-second downbeats.
local W=require("archipelago")
local A=require("atmosphere")
local V=Vector3
local shots={
    {17.44,0,"海拔零点，往上调三十一米。"},
    {17.23,0,"今天，地图上最后那座山，也没得了。"},
    {16.85,.73,"九号台呼叫！有人听得到没得？"},
    {17.98,.04,"有人在敲门。声音是从水底下传上来的。"},
    {17.39,0,"海燕号，快把那三座信标接起！"},
    {17.47,0,"舱门撑不住了。求你……带娃儿些回家。"},
    {17.47,0,""}
}
return function(g)
    local t=g.movie
    if t<1 then g.struck=false end
    local j=math.min(7,1+math.floor(t/6))
    local u=(t-6*(j-1))/6
    local shot=shots[j]
    g.submerged=false
    if g.cut~=j then
        g.cut=j;g.sub=shot[3]
        A.tod=shot[1];A.weather=shot[2];A.weatherTarget=shot[2];A.wet=shot[2]
    end
    g.fade=math.max(0,1-math.min(t*1.5,(40-t)*1.1,(t%6)*6,(6-t%6)*6))
    g.speed=0;g.yaw=0;g.bank=0;g.x=0;g.z=0
    local eye,focus,fov
    if j==1 then
        -- Waterline at the flooded avenue. Tilt up to reveal the scar.
        eye=V(-18+13*u,1.24+u*u*4,63+u*31)
        focus=V(8,1.8+u*14,125);fov=55
    elseif j==2 then
        eye=V(85-86*u,181-46*u,-48+133*u)
        focus=V(-52,71,408);fov=48
        g.z=113+100*u;g.speed=17
    elseif j==3 then
        if u>.44 and not g.struck then A.strike();g.struck=true end
        g.x=-366;g.z=260+161*u;g.speed=27
        eye=V(g.x+6.7+7*u,2+1.3*u,g.z+11.95+u*4)
        focus=V(g.x-.3,1.64+u,g.z-.5);fov=33+u*6
    elseif j==4 then
        eye=V(-7-u*15,2.1+2*u,-6+6*u)
        focus=V(-43,9+4*u,38);fov=46
        if u>.34 then
            g.submerged=true;g.dive={index=1}
            local f=(u-.34)/.66
            -- Track across the sunken rail, looking up into the lit portholes.
            eye=V(21.1-3.55*f,-23.92-.79*f,158.5+3.02*f)
            focus=V(15.3-1.2*f,-19.73-.74*f,178);fov=58-2*f
        end
        g.fade=math.max(g.fade,1-math.abs(u-.34)*34)
    elseif j==5 then
        g.x=1;g.z=106+178*u;g.speed=30
        eye=V(-6+10*u,3.75+u*4,g.z-17-4*u)
        focus=V(1,3.1+2*u,g.z+14);fov=60
    elseif j==6 then
        g.z=-78+80*u;g.speed=13.3
        eye=V(-5.86+5.86*u,3.89+u*u*2,g.z-10.91-u*u*10)
        focus=V(0,1.81+u*u*5.68,g.z-.7+u*u*7.7);fov=33+u*29
    else
        g.z=2+u*32;g.speed=5.4
        eye=V(0,6.5+u*4,g.z-21-11*u)
        focus=V(0,7.5+u*2,g.z+7);fov=63
    end
    W.dof.enabled=(j==3 or (j==4 and not g.submerged) or j==6)
    W.dof.focalDistance=(j==4 and 46 or math.sqrt((eye.x-g.x)^2+(eye.z-g.z)^2))
    W.dof.focalRange=j==6 and 7 or 12
    W.cam.position=eye;W.cam:LookAt(focus);W.eye.fov=fov
    g.engine.gain=math.abs(g.speed)*.004
    g.wind.gain=.12+.34*A.weather
end
