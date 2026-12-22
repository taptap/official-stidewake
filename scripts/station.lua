local W=require("archipelago")
local E=require("echo")
local S={}

local pages={
    home={"继续航程","重新启航","重温剧情","立绘鉴赏"},
    confirm={"保留原航程","覆盖并启航"},
    story={"两短一长","听音浮标","升降索","一小盆土","旧岸序章"},
    art={"乔岚  ·  平静","乔岚  ·  思念","乔岚  ·  紧张","乔岚  ·  喜悦","林澈  ·  平静","林澈  ·  喜悦"},
}

---@class TideStation
---@field path string
---@field loaded boolean
---@field exists boolean
---@field progress string
---@field page string
---@field rows string[]
---@field first integer
---@field focus integer
---@field stroke number
---@field launch? "fresh"|"continue"|"opening"|"film"
---@field elapsed number
---@field art TideRadioLine[]
---@field cursor boolean
---@field time number
---@field preview? number
---@field previewLength number
---@field beat integer
---@field listening boolean

---@param s TideStation
local function selectPage(s,page,focus)
    -- Keep action IDs stable when there is no voyage to continue.
    s.first=page=="home" and not s.loaded and 2 or 1
    s.page,s.rows,s.focus=page,pages[page],focus or s.first
    s.preview,s.listening=nil,false
    s.stroke=1
end

local function focusRow(g,s,i)
    if i==s.focus then return end
    s.focus,s.stroke=i,0
    if not s.preview then g.fx:Play(cache:GetResource("Sound","Sounds/Short.ogg"),0,.12) end
end

-- The mast and the receiver play the actual rhythm used at the buoy.
local function tune(g,s,dt,k)
    if k.listen and not s.preview then s.preview,s.beat=0,0 end
    if not s.preview then return end
    s.preview=s.preview+dt
    local beats=g.calls[1].beats
    if s.beat<#beats and s.preview>=beats[s.beat+1] then
        s.beat=s.beat+1
        g.fx:Stop()
        g.fx:Play(cache:GetResource("Sound",s.beat==3 and "Sounds/Long.ogg" or "Sounds/Short.ogg"),0,.56)
    end
    if s.preview>s.previewLength then s.preview=nil end
end

local function idle(g)
    g.mode="station";g.engine.gain=0;g.wind.gain=.05
    g.music.attenuation=.56
    W.scene:SetUpdateEnabled(false)
    renderer:SetNumViewports(0)
end

function S.open(g)
    local loaded=g:start(false)
    local calls=g.calls
    local s={path=g.path,loaded=loaded,exists=fileSystem:FileExists(g.path),cursor=input.mouseVisible,
        time=0,beat=0,previewLength=calls[1].beats[3]+1.1,elapsed=0.0,
        art={calls[2].lead,calls[2].tail,calls[3].tail,calls[4].tail,calls[4].lead,calls[3].lead}}
    s.progress=loaded and (g.track==1 and E.title(g) or g.ending>0 and "自由航行" or "海面以下")
        or (s.exists and "存档无法读取" or "")
    selectPage(s,"home")
    -- Replays and Stop both call save(). Keep the slot detached until embarkation.
    g.station=s;g.path=nil;input.mouseVisible=true
    g:reset();g:guide();idle(g)
end

local function launch(g,s)
    local action=s.launch
    s.launch=nil
    -- Restore the original render path before the water and camera updates.
    renderer:SetNumViewports(1)
    renderer:SetViewport(0,W.viewport)
    W.scene:SetUpdateEnabled(true)
    if action=="opening" then E.talk(g,1);return end
    if action=="film" then g:start(true);g:step(0,{});return end
    if action=="fresh" then
        g:start(false)
        g.path=s.path
        E.choose(g)
    else
        g.path=s.path
        if not g:start(false) then
            g.path=nil;s.loaded=false;s.progress="存档无法读取"
            selectPage(s,"home")
            idle(g);return
        end
        g:camera(0);W.eye.fov=54;W.tick(0,g)
    end
    g.station=nil;input.mouseVisible=s.cursor
end

function S.step(g,dt,k)
    local s=g.station
    -- Present the 2D connection screen before the first WebGPU scene frame blocks.
    if s.launch then launch(g,s);return end
    local back=k.station or k.cancel or k.back
    if g.mode~="station" then
        g:step(dt,{skip=back or k.skip,answer=k.answer})
        if g.mode=="play" then idle(g) end
        return
    end
    s.time=s.time+dt
    if s.page=="home" then
        if k.pointed then s.listening=k.hover=="listen" end
        tune(g,s,dt,k)
    end
    if s.page=="radio" then
        s.elapsed=s.elapsed+dt
        if back or k.skip or s.elapsed>=g.calls[s.focus].duration then s.page="story" end
        return
    end
    if back then
        if s.page~="home" then selectPage(s,"home",s.page=="story" and 3 or s.page=="art" and 4 or 2) end
        return
    end
    s.stroke=math.min(1,s.stroke+dt/.16)
    local first=s.first
    local delta=(k.prev or (k.wheel or 0)>0) and -1 or (k.next or k.cycle or (k.wheel or 0)<0) and 1 or 0
    local activate=k.skip or k.use
    if delta~=0 then focusRow(g,s,first+(s.focus-first+delta)%(#s.rows-first+1)) end
    for i=first,#s.rows do
        local key="row"..i
        if k[key] then focusRow(g,s,i);activate=true;break end
        if k.hover==key and delta==0 then focusRow(g,s,i) end
    end
    if not activate then return end
    if s.preview then g.fx:Stop();s.preview=nil end
    local i=s.focus
    if s.page=="home" then
        if i==1 then s.launch="continue"
        elseif i==2 and s.exists then selectPage(s,"confirm")
        elseif i==2 then s.launch="fresh"
        else selectPage(s,i==3 and "story" or "art") end
    elseif s.page=="confirm" then
        if i==1 then selectPage(s,"home",2) else s.launch="fresh" end
    elseif s.page=="story" then
        if i==1 then s.launch="opening"
        elseif i==5 then s.launch="film"
        else s.page="radio";s.elapsed=0 end
    elseif s.page=="art" and not k["row"..i] then
        focusRow(g,s,i%#s.rows+1)
    end
end
return S
