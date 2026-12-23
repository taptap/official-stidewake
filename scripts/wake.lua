-- A rectangular patch in world XZ follows the boat by whole texels. Changing heading
-- changes the injectors only. No readback and no rotation of the old foam.
local Wake={}
local WIDTH,HEIGHT=1280,600
local STEP,ZSTEP=196/WIDTH,92/HEIGHT
local cs,foam,nextFoam,flow,nextFlow
local cx,cz,lastX,lastZ,remaining
local function reset()
    cx,cz,lastX,lastZ,remaining=nil,nil,nil,nil,0
end

local function fallback()
    if cs then print("[Tidewake] Analytic wake: "..cs:GetLastError()) end
    cs,foam,nextFoam,flow,nextFlow=nil,nil,nil,nil,nil
    reset()
end

function Wake.create()
    reset()
    cs=ComputeDispatch:new()
    if not cs:SetShader("Shaders/BLGL/WakeCS.shader") then return fallback() end
    foam=cs:CreateImage2D("next_foam",WIDTH,HEIGHT)
    nextFoam=cs:CreateImage2D("next_foam",WIDTH,HEIGHT)
    flow=cs:CreateImage2D("next_flow",WIDTH,HEIGHT)
    nextFlow=cs:CreateImage2D("next_flow",WIDTH,HEIGHT)
    if not (foam and nextFoam and flow and nextFlow and
        cs:SetTexture("noise_map",cache:GetResource("Texture2D","Surface/Spindrift.png"))) then
        fallback()
    end
end

-- No compute work at the dock once the bubbles have cleared.
local function advance(dt,time,x,z,dir,speed,impact,stationary)
    local nx=math.floor(x/STEP+.5)*STEP
    local nz=math.floor(z/ZSTEP+.5)*ZSTEP
    local dx,dz=nx-(cx or nx),nz-(cz or nz)
    if stationary then dx,dz=dir.x*speed*dt,dir.y*speed*dt end
    if not (cs:SetTexture("foam_in",foam) and cs:SetTexture("flow_in",flow)
        and cs:SetImage("next_foam",nextFoam) and cs:SetImage("next_flow",nextFlow)
        and cs:SetShaderParameter("frame",Vector4(dt,time,STEP,cx and 1 or 0))
        and cs:SetShaderParameter("patch",Vector4(nx,nz,dx,dz))
        and cs:SetShaderParameter("boat",Vector4(x,z,dir.x,dir.y))
        and cs:SetShaderParameter("drive",Vector3(speed,impact.x,impact.y))
        and cs:DispatchThreads(WIDTH,HEIGHT)) then return false end
    foam,nextFoam=nextFoam,foam
    flow,nextFlow=nextFlow,flow
    cx,cz=nx,nz
    return true
end

function Wake.update(mat,dt,time,pos,dir,speed,impact,enabled)
    local x,z=pos.x,pos.y
    if not enabled or (lastX and (x-lastX)^2+(z-lastZ)^2>36) then reset() end
    if enabled and math.abs(speed)>.18 then remaining=22 end
    if not cs or remaining<=0 then
        reset()
    elseif dt>0 then
        local step=math.min(.04,dt*.5)
        local still=lastX==x and lastZ==z and speed~=0
        if advance(step,time-step,((lastX or x)+x)*.5,((lastZ or z)+z)*.5,dir,speed,impact,still)
            and advance(step,time,x,z,dir,speed,impact,still)
            and mat:SetSurfaceTexture("wake_map",foam) then
            lastX,lastZ=x,z
            remaining=remaining-dt
        else fallback() end
    end
    local region=cx and Vector4(cx,cz,1/196,1/92) or Vector4(0,0,0,0)
    mat:SetShaderParameter("wake_region",Variant(region))
    mat:SetShaderParameter("wake_fade",Variant(math.max(0,math.min(1,remaining/4))))
end
return Wake
