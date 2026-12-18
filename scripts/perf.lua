-- Live counters only. No changes to frame pacing, simulation time or quality.
local P={enabled=false}
local last,window,frames,nextQuery=0,0,0,0
local sample
---@type table<string,number>, table<string,number>, table<string,number>
local sums,counts,values={},{},{}
---@type number[]
local history={}
local cursor=0

local function add(key,value)
    if value>=0 then
        sums[key]=(sums[key] or 0)+value
        counts[key]=(counts[key] or 0)+1
    end
end

function P.toggle()
    P.enabled=not P.enabled
    if graphics.SetProfilerEnabled then graphics:SetProfilerEnabled(P.enabled) end
    last,window,frames,nextQuery,cursor=Time:GetSystemTime(),0,0,0,0
    sample=nil
    sums,counts,values,history={},{},{},{}
end

local function category(name)
    name=name:gsub("%%20"," "):gsub("^Render Command %- ","")
    if name=="Scene" then return "scene" end
    if name:find("^Temporal CSM") then return "shadow" end
    if name:find("^Light ") or name:find("^Cluster") then return "lights" end
    if name:find("^Volumetric Fog") then return "fog" end
    if name:find("^Water Medium") or name:find("^Quad %- Water") then return "water" end
    if name:find("^Quad %- Bloom") then return "Bloom" end
    local pass=name:match("^Quad %- (%w+)")
    if pass=="HiZ" or pass=="SSGI" or pass=="SSR" then return pass end
end

-- GPU queries arrive asynchronously. Only average complete, non-overlapping
-- intervals for each group; an unavailable timestamp is not a zero-cost pass.
local function readGpu(report)
    local id=report:match("\nsample=([^\r\n]+)")
    if not id or sample==id or not report:find("\navailable=1") then return end
    local first=tonumber(report:match("\nframe_begin=(%d+)"))
    local lastTick=tonumber(report:match("\nframe_end=(%d+)"))
    local hz=tonumber(report:match("\nfrequency=(%d+)"))
    if not first or not lastTick or lastTick<=first or not hz or hz==0 then return end
    sample=id
    add("gpu",(lastTick-first)*1000/hz)
    local cpuHz=tonumber(report:match("\ncpu_frequency=(%d+)"))
    if cpuHz and cpuHz>0 then
        for key,ticks in report:gmatch("\ncpu_(%w+)=(%d+)") do
            if key=="submit" or key=="present" then add(key,tonumber(ticks)*1000/cpuHz) end
        end
    end
    if not report:find("\nviews_available=1") then return end
    local span,finish={},{}
    local n=0
    local view="view%.(%d+)%.name=([^\r\n]+)%s+view%.%1%.available=(%d)()"
    for _,name,ok,pos in report:gmatch(view) do
        n=n+1
        local key=category(name)
        if key then
            -- Unavailable views have no begin/end lines in urhox_gpu_timing_v1.
            local a,b=report:match("^%s+view%.%d+%.begin=(%d+)%s+view%.%d+%.end=(%d+)",pos)
            local start,stop=tonumber(a),tonumber(b)
            if ok~="1" or not start or not stop or start<(finish[key] or first) or stop<=start or stop>lastTick then
                span[key]=-1
            elseif span[key]~=-1 then
                span[key]=(span[key] or 0)+(stop-start)
                finish[key]=stop
            end
        end
    end
    if n~=tonumber(report:match("\nview_count=(%d+)")) then return end
    for key,ticks in pairs(span) do add(key,ticks*1000/hz) end
end

function P.beginFrame()
    local now=Time:GetSystemTime()
    local ms=(now-last)&0xffffffff
    last=now
    if ms==0 then return end
    cursor=cursor%96+1
    history[cursor]=ms
    window,frames=window+ms,frames+1
    add("dc",renderer:GetNumBatches())
    add("prims",renderer:GetNumPrimitives())
    add("reuse",renderer:GetTemporalShadowStatistics().y)
    add("copies",renderer:GetTemporalShadowStaticCacheStatistics().y)
    if graphics.GetMainThreadFrameTime then add("main",graphics:GetMainThreadFrameTime()) end
    if window>=nextQuery and graphics.GetGpuTimingStatsString then
        readGpu(graphics:GetGpuTimingStatsString())
        nextQuery=window+50
    end
    if window>=400 then
        values={fps=frames*1000/window,frame=window/frames}
        for key,sum in pairs(sums) do values[key]=sum/counts[key] end
        sums,counts,window,frames,nextQuery={},{},0,0,0
    end
end

function P.endUpdate(start)
    add("update",(Time:GetSystemTime()-start)&0xffffffff)
end

function P.snapshot()
    return values,history,cursor
end

return P
