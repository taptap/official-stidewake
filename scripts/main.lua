local root=""
for _,arg in ipairs(GetArguments()) do
    root=arg:match("^%-engine_project=(.+)$") or arg:match("^%-tapcode_dir=(.+)$") or root
end
root=root:gsub("\\","/"):gsub("/+$","")
if root~="" then
    cache:AddResourceDir(root.."/assets",false)
    cache:AddResourceDir(root.."/scripts",false)
    cache:AddResourceDir(root,false)
end
local W=require("archipelago")
local U=require("instruments")
local G=require("voyage")
local T=require("touch")
local Station=require("station")
local Perf=require("perf")
---@type TideVoyage, TideReview|nil
local g,review
local function keys()
    local function tap(k) return input:GetKeyPress(k) end
    local function held(k) return input:GetKeyDown(k) end
    local shift=held(KEY_SHIFT) or held(KEY_LSHIFT) or held(KEY_RSHIFT)
    local f3=tap(KEY_F3)
    local space=tap(KEY_SPACE)
    local compare=shift and g.mode=="photo"
    return {reef=tap(KEY_U),lamp=tap(KEY_L),photo=tap(KEY_F1),setting=tap(KEY_F2),toggle=f3 and compare,stats=f3 and not compare,hour=tap(KEY_F4),weather=tap(KEY_F5),
        preset=tap(KEY_F6),native=tap(KEY_F7),rise=held(KEY_E),sink=held(KEY_Q),auto=tap(KEY_F9),still=tap(KEY_F8),story=tap(KEY_J),repeatTalk=tap(KEY_K),cancel=tap(KEY_B),dive=tap(KEY_F),deeper=held(KEY_C),reset=held(KEY_N),up=held(KEY_W),down=held(KEY_S),left=held(KEY_A),right=held(KEY_D),fast=shift,
        brake=held(KEY_SPACE),space=space,skip=space or tap(KEY_RETURN),scan=tap(KEY_Q),use=tap(KEY_E),
        station=tap(KEY_ESCAPE),listen=tap(KEY_R),prev=tap(KEY_UP) or tap(KEY_LEFT) or tap(KEY_W) or tap(KEY_A),
        next=tap(KEY_DOWN) or tap(KEY_RIGHT) or tap(KEY_S) or tap(KEY_D),
        hide=tap(KEY_H),map=tap(KEY_M),cycle=tap(KEY_TAB),home=tap(KEY_BACKSPACE),replay=tap(KEY_P),
        wheel=input.mouseMoveWheel,drag=input:GetMouseButtonDown(MOUSEB_RIGHT),dx=input.mouseMoveX,dy=input.mouseMoveY,
        pick=tap(KEY_1) and 1 or tap(KEY_2) and 2 or nil,third=tap(KEY_3),trial=tap(KEY_4)}
end
local boot
local function prepare(dir,show)
    fileSystem:CreateDir(dir,true)
    g=G.new(dir)
    if not review then T.init() end
    g.master=review and (review.mode=="-seafilm" or review.mode=="-master" or review.mode=="-storyfilm")
    if show then
        g.showOnly=true;g.path=nil;g:start(false);require("gallery").enter(g)
        if show=="-undersea" then g:step(0,{reef=true}) end
    else
        if review then g:start(true) else Station.open(g) end
    end
    if review and review.mode=="-screen" then
        local sample=keys()
        assert(type(sample.photo)=="boolean" and type(sample.auto)=="boolean")
    end
end
function Start()
    graphics.windowTitle="九号台"
    engine.pauseMinimized=false;engine.maxInactiveFps=60
    local dir,show="EastSea",nil
    for _,a in ipairs(GetArguments()) do
        if a:match("^%-engine_project=") then dir=fileSystem:GetAppPreferencesDir("Tidewake","EastSea") end
        if a=="-show" or a=="-undersea" then show=a end
        if a=="-trialfilm" then
            dir=root.."/.cache/sea-look"
            review=require("review").new(a,dir)
        elseif a=="-wake" or a=="-wakefilm" then
            dir=root.."/.cache/wake"
            review=require("review").new(a,dir)
        elseif a=="-reef" or a=="-seafilm" or a=="-seacheck" or a=="-seapairs" or a=="-takes" or a=="-echo" or a=="-pairs" or a=="-screen" or a=="-storyfilm" or a=="-cast" or a=="-studio" or a=="-plunge" or a=="-rushes" or a=="-master" or a=="-trials" then
            dir=root.."/.cache/look"
            review=require("review").new(a,dir)
        end
    end
    SubscribeToEvent(U.init(),"NanoVGRender","TideFrame")
    if review or show then
        W.create()
        if review and review.mode=="-trialfilm" then W.scene:SetUpdateEnabled(false) end
        prepare(dir,show)
    else
        -- Let the first drawing of the receiver reach the screen before building the port.
        renderer:SetNumViewports(0)
        boot={mode="boot",stage=1,dir=dir,advance=coroutine.wrap(function() W.create(coroutine.yield) end)}
    end
    SubscribeToEvent("Update","TideUpdate")
end
function TideFrame()
    if boot then U.draw(boot)
    elseif g then U.draw(g) end
end
-- The velocity buffer spans frames, never let it smear a hard edit.
local previous,previousMode,previousShot,blurState,cutGuard,shortShutter
function TideUpdate(_,data)
    if boot then
        boot.stage=boot.advance()
        if not boot.stage then
            prepare(boot.dir)
            boot=nil
        end
        return
    end
    local raw=data["TimeStep"]:GetFloat()
    local dt=math.min(.08,raw)
    local started
    if review then review.raw=raw;review:frame(g,dt)
    else
        local k=T.read(g,keys(),dt)
        if k.stats then Perf.toggle() end
        if Perf.enabled then
            Perf.beginFrame()
            started=Time:GetSystemTime()
        end
        -- Loading and slow frames cap simulation time, but the mixer keeps going.
        -- Leave one audio buffer of slack and let silent devices advance by dt.
        if g.mode=="film" then
            g.movie=math.max(g.movie,g.music.timePosition-dt-.022)
        elseif g.mode=="dialogue" and not g.tuning and not g.opening then
            g.lineTime=math.max(g.lineTime,g.voice.timePosition-dt-.022)
        end
        if g.station then Station.step(g,dt,k)
        elseif k.station and g.mode=="play" and not g.showOnly then
            T.menu=false
            if g:save() then Station.open(g) else g:alert("存档失败，已保留当前航程") end
        elseif not T.menu then g:step(dt,k) end
    end
    if g.mode=="station" then
        previous=nil
        if started then Perf.endUpdate(started) end
        return
    end
    -- WaterWorld advances with the scene even when the photo controls pass dt=0.
    local advance=not T.menu and not (g.mode=="photo" and g.photo.still) and not (review and review.mode=="-trialfilm")
    if W.scene:IsUpdateEnabled()~=advance then W.scene:SetUpdateEnabled(advance) end
    local here=W.cam.position
    local shot=(g.mode=="film" and g.cut) or (g.mode=="dialogue" and g.panel and g.panel.row)
        or (g.mode=="photo" and g.photo.index) or 0
    if not previous or previousMode~=g.mode or previousShot~=shot or (previous-here):Length()>5 then cutGuard=2 end
    -- Preserve fine wave reflections on fast passes. Keep the longer shutter
    -- for character and story shots, which have their own camera timing.
    local fastView=g.mode=="play" or (g.mode=="photo" and g.photo.run~=nil)
    if fastView~=shortShutter then
        require("atmosphere").zone:SetMotionBlurAmount(fastView and .055 or .18)
        shortShutter=fastView
    end
    local enable=cutGuard<=0 and not g.opening
    if enable~=blurState then require("atmosphere").zone:SetMotionBlurEnabled(enable);blurState=enable end
    cutGuard=math.max(0,cutGuard-1)
    previous,previousMode,previousShot=here,g.mode,shot
    if started then Perf.endUpdate(started) end
end
function Stop()
    if Perf.enabled then Perf.toggle() end
    if g and not review then g:save() end
    if g and g.opening then g.opening:close() end
    U.close();g=nil;boot=nil
end
