local W=require("archipelago")
local E=require("echo")
local S={}

local pages={
    home={"继续航程","开始新游戏","重温剧情","立绘鉴赏"},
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
---@field focus integer
---@field elapsed number
---@field art TideRadioLine[]
---@field cursor boolean

---@param s TideStation
local function selectPage(s,page,focus)
    s.page,s.rows,s.focus=page,pages[page],focus
end

local function harbour(g,dt)
    local drift=math.sin(W.t*.09)
    W.cam.position=Vector3(-9+drift,6.5+.35*drift,-30)
    W.cam:LookAt(Vector3(4,19,109));W.eye.fov=57
    W.tick(dt,g)
end

local function idle(g)
    g.mode="station";g.engine.gain=0;g.wind.gain=.05
    g.music.attenuation=.56
    harbour(g,0)
end

function S.open(g)
    local loaded=g:start(false)
    local calls=g.calls
    local s={path=g.path,loaded=loaded,exists=fileSystem:FileExists(g.path),cursor=input.mouseVisible,
        elapsed=0.0,art={calls[2].lead,calls[2].tail,calls[3].tail,calls[4].tail,calls[4].lead,calls[3].lead}}
    s.progress=loaded and (g.track==1 and E.title(g) or g.ending>0 and "自由航行" or "海面以下")
        or (s.exists and "存档无法读取" or "暂无存档")
    selectPage(s,"home",loaded and 1 or 2)
    -- Replays and Stop both call save(). Keep the slot detached until embarkation.
    g.station=s;g.path=nil;input.mouseVisible=true
    g:reset();g:guide();idle(g)
end

local function embark(g,s,fresh)
    if fresh then
        g:start(false)
        g.path=s.path
        E.choose(g)
    else
        g.path=s.path
        if not g:start(false) then
            g.path=nil;s.loaded=false;s.progress="存档无法读取";s.focus=2
            idle(g);return
        end
        g:camera(0);W.eye.fov=54;W.tick(0,g)
    end
    g.station=nil;input.mouseVisible=s.cursor
end

function S.step(g,dt,k)
    local s=g.station
    local back=k.station or k.cancel or k.back
    if g.mode~="station" then
        g:step(dt,{skip=back or k.skip})
        if g.mode=="play" then idle(g) end
        return
    end
    harbour(g,dt)
    if s.page=="radio" then
        s.elapsed=s.elapsed+dt
        if back or k.skip or s.elapsed>=g.calls[s.focus].duration then s.page="story" end
        return
    end
    if back then
        if s.page~="home" then selectPage(s,"home",s.page=="story" and 3 or s.page=="art" and 4 or 2) end
        return
    end
    local first=s.page=="home" and not s.loaded and 2 or 1
    local delta=k.prev and -1 or (k.next or k.cycle) and 1 or 0
    local activate=k.skip or k.use
    if delta~=0 then s.focus=first+(s.focus-first+delta)%(#s.rows-first+1) end
    for i=first,#s.rows do
        local key="row"..i
        if k[key] then s.focus=i;activate=true;break end
        if k.hover==key and delta==0 then s.focus=i end
    end
    if not activate then return end
    local i=s.focus
    if s.page=="home" then
        if i==1 then embark(g,s,false)
        elseif i==2 and s.exists then selectPage(s,"confirm",1)
        elseif i==2 then embark(g,s,true)
        else selectPage(s,i==3 and "story" or "art",1) end
    elseif s.page=="confirm" then
        if i==1 then selectPage(s,"home",2) else embark(g,s,true) end
    elseif s.page=="story" then
        if i==1 then E.talk(g,1)
        elseif i==5 then g:start(true)
        else s.page="radio";s.elapsed=0 end
    elseif s.page=="art" and not k["row"..i] then
        s.focus=i%#s.rows+1
    end
end
return S
