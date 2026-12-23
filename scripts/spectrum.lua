-- Shared wave phases for the wheelhouse, hull, buoys and both surface paths.
local M={long={},middle={},modes={}}
local tau=2*math.pi
local sin,cos,sqrt=math.sin,math.cos,math.sqrt
local function add(list,x,z,a,phase,chop)
    local k=sqrt(x*x+z*z)
    local w={x,z,-sqrt(k*(9.81+.000074*k*k)),phase,a,chop/k}
    list[#list+1]=w
end

-- Six deep-water swells. Heading is measured clockwise from north.
for i,w in ipairs({{61,.52,0},{44,.46,.34},{35,.30,-.42},
                    {27.5,.22,.75},{74,.40,-1.05},{21,.15,-.20}}) do
    local theta=math.rad(66)+w[3]
    add(M.long,tau* sin(theta)/w[1],tau*cos(theta)/w[1],w[2],i*i*1.7183%tau,.85)
end

-- Integer spatial frequencies close each periodic tile exactly. Use an
-- independent deterministic sequence so scene randomisation cannot change it.
local seed=7183
local function random()
    seed=(seed*48271)%2147483647
    return seed/2147483647
end
local used={}
for i=1,104 do
    local medium=i<=56
    local unit=tau/(medium and 59 or 8.7)
    local lo,hi,n,j=.30,1.59,42,i
    if i>56 then lo,hi,n,j=3.6,38.8,48,i-56
    elseif i>42 then lo,hi,n,j=1.7,2.95,14,i-42 end
    local x,z,k,key
    repeat
        local angle=.419+2.55*(random()-.5)
        local radius=lo*(hi/lo)^((j-1+random())/n)/unit
        x,z=math.floor(radius*cos(angle)+.5),math.floor(radius*sin(angle)+.5)
        k=unit*sqrt(x*x+z*z)
        key=(medium and 0 or 1000000)+x*1000+z
    until not used[key] and (i>42 or k<=1.6)
    used[key]=true
    local amplitude=(medium and .032 or .023)/k
    local phase=random()*tau
    M.modes[i]={x,z,amplitude,phase}
    if i<=42 then add(M.middle,x*unit,z*unit,amplitude,phase,1.15) end
end

-- Material parameters share the same clock and signed dispersion as the CPU.
function M.bind(mat,t,longGain,midGain,compact)
    for i,w in ipairs(M.long) do
        mat:SetShaderParameter("wave"..(i-1),Variant(Vector4(w[1],w[2],(w[3]*t+w[4])%tau,w[5]*longGain)))
    end
    if compact then
        for i=1,8 do
            local w=M.middle[i*5]
            mat:SetShaderParameter("chop"..i,Variant(Vector4(w[1],w[2],(w[3]*t+w[4])%tau,w[5]*midGain)))
        end
    end
end

-- Solve for the undisturbed XZ under a displaced point. Three iterations
-- match the shape of the chopped peaks without any GPU readback.
function M.height(x,z,t,longGain,midGain,compact)
    local u,v=x,z
    local h
    for pass=1,3 do
        local dx,dz=0,0
        h=0
        for layer=1,(midGain>0 and 2 or 1) do
            local list=layer==1 and M.long or M.middle
            local gain=layer==1 and longGain or midGain
            local stride=layer==2 and compact and 5 or 1
            for i=stride,#list,stride do
                local w=list[i]
                local phase=w[1]*u+w[2]*v+w[3]*t+w[4]
                local a=w[5]*gain
                if pass<3 then
                    local d=a*w[6]*sin(phase)
                    dx,dz=dx+d*w[1],dz+d*w[2]
                else
                    h=h+a*cos(phase)
                end
            end
        end
        u,v=x+dx,z+dz
    end
    return h
end
return M
