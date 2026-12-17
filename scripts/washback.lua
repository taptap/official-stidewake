-- Read the ocean's current displacement after Ocean.Update. Both prefabs can
-- be mounted by UUID or by path; use their actual material instances.
local Ocean=require("ocean")
local Wash={}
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
        history=cs:CreateImage2D("result",256,256)
        output=cs:CreateImage2D("result",256,256)
        if history and output then pass=cs; return end
    end
    print("[Tidewake] Static tide mark: "..cs:GetLastError())
end

---@param cs ComputeDispatch
---@param sea Material
---@param time number
local function advance(cs,sea,time)
    local dt=previous and time-previous or 0.
    if previous and dt==0 then return true end
    -- A cut to another sea time must not inherit the previous wave's wet line.
    if dt<0 or dt>.25 then dt=0. end
    if not (cs:SetTexture("waves",sea:GetSurfaceTexture("displacement_map"))
        and cs:SetTexture("history",history) and cs:SetImage("result",output)
        and cs:SetShaderParameter("elapsed",dt) and cs:DispatchThreads(256,256)
        and shore:SetSurfaceTexture("film_map",output)) then return false end
    history,output=output,history
    previous=time
    return true
end

---@param time number
---@param weather number
---@param light number
function Wash.tick(time,weather,light)
    local mode=0
    local sea=Ocean.body.node:GetComponent("StaticModel"):GetMaterial(0)
    if Ocean.heightScale==0 then
        previous=nil
    elseif Ocean.compact then
        -- Swell has no displacement texture. Its eight waves still give the
        -- correct contact height and an estimate of the preceding crest.
        for i=0,7 do
            local key="wave"..i
            shore:SetShaderParameter(key,sea:GetShaderParameter(key))
        end
        mode=-1
    elseif pass then
        if advance(pass,sea,time) then mode=1
        else
            print("[Tidewake] Static tide mark: "..pass:GetLastError())
            pass=nil
        end
    end
    shore:SetShaderParameter("surf",Variant(Vector4(time,weather,light,mode)))
end

return Wash
