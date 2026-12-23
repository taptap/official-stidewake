-- Two periodic bands, each with displacement, curvature and slope moments.
local spectrum=require("spectrum")
local B={}
local band,down,atlas,previous,current,clock
local ocean,lace
local function check(pass,ok)
    if not ok then error(pass:GetLastError()) end
end
local function program(name)
    local cs=ComputeDispatch:new()
    check(cs,cs:SetShader("Shaders/BLGL/"..name..".shader"))
    return cs
end
local function disable(reason)
    if ocean and lace then ocean:SetSurfaceTexture("lace_map",lace) end
    print("[Tidewake] Band fallback: "..tostring(reason))
    band,down,atlas,previous,current,clock=nil,nil,nil,nil,nil,nil
end
local function create(mat)
    clock=nil
    ocean,lace=mat,assert(cache:GetResource("Texture2D","Surface/Spindrift.png"))
    band,down=program("SeaBandCS"),program("SeaMipCS")
    atlas=Texture2D:new()
    atlas:SetNumLevels(7)
    atlas:SetSRGB(false)
    atlas:SetComputeWrite(true)
    assert(atlas:SetSize(1152,2240,Graphics:GetRGBAFloat16Format()),"band atlas")
    previous=assert(band:CreateImage2D("crest_out",512,512))
    current=assert(band:CreateImage2D("crest_out",512,512))
    local modes={}
    for i,w in ipairs(spectrum.modes) do modes[i]=Vector4(w[1],w[2],w[3],w[4]) end
    check(band,band:SetShaderParameter("modes",modes))
    check(band,band:SetImage("field_out",atlas,0))
    -- WebGPU reserves sampler 3 for FFT. Pack the static lace into the
    -- bottom 1088 rows once, leaving the second author sampler for wake history.
    check(band,band:SetTexture("tile_in",lace))
    check(band,band:SetTexture("crest_in",previous))
    check(band,band:SetImage("crest_out",current))
    check(band,band:SetShaderParameter("timing",Vector3(0,0,-1)))
    check(band,band:DispatchThreads(1152,1088,1))
end
function B.create(mat)
    local ok,reason=pcall(create,mat)
    if not ok then disable(reason) end
end
local function step(time)
    local dt=clock and time-clock or 0
    local valid=clock and dt>0 and dt<.5
    check(band,band:SetShaderParameter("timing",Vector3(time,valid and math.min(dt,.1) or 0,valid and 1 or 0)))
    check(band,band:SetTexture("crest_in",previous))
    check(band,band:SetImage("crest_out",current))
    check(band,band:DispatchThreads(576,576,2))
    for level=1,6 do
        check(down,down:SetImage("src_mip",atlas,level-1))
        check(down,down:SetImage("dst_mip",atlas,level))
        local size=atlas:GetLevelWidth(level)
        check(down,down:DispatchThreads(size,clock and size or atlas:GetLevelHeight(level)))
    end
    previous,current=current,previous
    if not clock then
        assert(ocean:SetSurfaceTexture("lace_map",atlas),"combined sea texture")
        print("[Tidewake] Sea bands active",#spectrum.modes,atlas:GetLevels())
    end
    clock=time
end
function B.update(time)
    if band and time~=clock then
        local ok,reason=pcall(step,time)
        if not ok then disable(reason) end
    end
    return band~=nil
end
return B
