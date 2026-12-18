-- Only water materials can read the engine's FFT texture. Sample a local
-- patch for shore PBR, keeping the draining film anchored in world space.
local Ocean=require("ocean")
local Wash={}
local SIZE,STEP=16,3
local originX,originZ=0,0
---@type Vector3[]
local points={}
---@type Material
local shore
---@type ComputeDispatch|nil
local pass
---@type Texture2D
local history,output
---@type number|nil
local previous

---@param material Material
function Wash.create(material)
    shore=material
    pass,previous=nil,nil
    if Ocean.compact then return end
    local cs=ComputeDispatch:new()
    if cs:SetShader("Shaders/BLGL/WashbackCS.shader") then
        history=cs:CreateImage2D("result",SIZE,SIZE)
        output=cs:CreateImage2D("result",SIZE,SIZE)
        if history and output then pass=cs; return end
    end
    print("[Tidewake] Static tide mark: "..cs:GetLastError())
end

---@param cs ComputeDispatch
---@param eye Vector3
local function advance(cs,eye)
    local x,z=math.floor(eye.x/STEP)-SIZE//2+1,math.floor(eye.z/STEP)-SIZE//2+1
    local dt=previous and Ocean.time-previous or 0.
    if previous and dt>=0 and dt<1/15 and x==originX and z==originZ then return true end
    if not previous or x~=originX or z~=originZ then
        for i=0,SIZE*SIZE-1 do
            points[i+1]=Vector3((x+i%SIZE)*STEP,0,(z+i//SIZE)*STEP)
        end
    end
    local data=VectorBuffer()
    for _,s in ipairs(Ocean.world:SampleSurfaces(points,Ocean.time)) do
        data:WriteFloat(s:IsValid() and s.position.y or 0)
    end
    if dt<0 or dt>.25 then dt=0. end
    if not (cs:CreateBuffer("levels",#points,data)
        and cs:SetTexture("history",history) and cs:SetImage("result",output)
        and cs:SetShaderParameter("shift",Vector2(x-originX,z-originZ))
        and cs:SetShaderParameter("elapsed",dt) and cs:DispatchThreads(SIZE,SIZE)
        and shore:SetSurfaceTexture("film_map",output)) then return false end
    history,output=output,history
    originX,originZ,previous=x,z,Ocean.time
    return true
end

---@param eye Vector3
---@param weather number
---@param light number
function Wash.tick(eye,weather,light)
    local mode=0
    if Ocean.heightScale==0 then
        previous=nil
    elseif Ocean.compact then
        local sea=Ocean.body.node:GetComponent("StaticModel"):GetMaterial(0)
        -- Swell has no displacement texture. Its eight waves still give the
        -- correct contact height and an estimate of the preceding crest.
        for i=0,7 do
            local key="wave"..i
            shore:SetShaderParameter(key,sea:GetShaderParameter(key))
        end
        mode=-1
    elseif pass then
        if advance(pass,eye) then
            shore:SetShaderParameter("patch_uv",Variant(Vector4((.5-originX)/SIZE,(.5-originZ)/SIZE,1/(SIZE*STEP),Ocean.time-previous)))
            mode=1
        else
            print("[Tidewake] Static tide mark: "..pass:GetLastError())
            pass=nil
        end
    end
    shore:SetShaderParameter("surf",Variant(Vector4(Ocean.time,weather,light,mode)))
end

return Wash
