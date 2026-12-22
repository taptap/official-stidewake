-- A square in world XZ follows the boat by whole texels. Changing heading
-- changes the injectors only. No readback and no rotation of the old foam.
local Wake={}
local SIZE,SPAN=512,112
local STEP=SPAN/SIZE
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
    foam=cs:CreateImage2D("next_foam",SIZE,SIZE)
    nextFoam=cs:CreateImage2D("next_foam",SIZE,SIZE)
    flow=cs:CreateImage2D("next_flow",SIZE,SIZE)
    nextFlow=cs:CreateImage2D("next_flow",SIZE,SIZE)
    if not (foam and nextFoam and flow and nextFlow and
        cs:SetTexture("noise_map",cache:GetResource("Texture2D","Surface/Spindrift.png"))) then
        fallback()
    end
end

-- No compute work at the dock once the bubbles have cleared.
function Wake.update(mat,dt,time,pos,dir,speed,impact,enabled)
    local region=Vector4(0,0,0,0)
    if not enabled then reset() end
    local x,z=pos.x,pos.y
    if lastX and (x-lastX)^2+(z-lastZ)^2>36 then reset() end
    if enabled and math.abs(speed)>.18 then remaining=10 end
    if not cs or remaining<=0 then
        reset()
    elseif dt>0 then
        local nx,nz=math.floor(x/STEP+.5)*STEP,math.floor(z/STEP+.5)*STEP
        local dx,dz=nx-(cx or nx),nz-(cz or nz)
        -- The photography rig simulates a moving vessel at a fixed location.
        if lastX==x and lastZ==z and speed~=0 then
            dx,dz=dir.x*speed*dt,dir.y*speed*dt
        end
        local ok=cs:SetTexture("foam_in",foam) and cs:SetTexture("flow_in",flow)
            and cs:SetImage("next_foam",nextFoam) and cs:SetImage("next_flow",nextFlow)
            and cs:SetShaderParameter("frame",Vector4(math.min(.08,dt),time,STEP,cx and 1 or 0))
            and cs:SetShaderParameter("patch",Vector4(nx,nz,dx,dz))
            and cs:SetShaderParameter("boat",Vector4(x,z,dir.x,dir.y))
            and cs:SetShaderParameter("drive",Vector2(speed,impact))
            and cs:DispatchThreads(SIZE,SIZE)
            and mat:SetSurfaceTexture("wake_map",nextFoam)
        if not ok then
            fallback()
        else
            foam,nextFoam=nextFoam,foam
            flow,nextFlow=nextFlow,flow
            cx,cz,lastX,lastZ=nx,nz,x,z
            remaining=remaining-dt
        end
    end
    if cx then region=Vector4(cx,cz,1/SPAN,STEP) end
    mat:SetShaderParameter("wake_region",Variant(region))
end
return Wake
