-- The opening carries its own voices, score and subtitles. Start its clock only
-- after the HUD has bound the texture over the first rendered harbour frame.
---@class TideOpening
---@field player VideoPlayer
---@field context? NVGContextWrapper
---@field image? integer
---@field warmup integer
---@field started boolean
---@field listen boolean
---@field position number
---@field stalled number
local O={live=false};O.__index=O

---@param game TideVoyage
---@return TideOpening|TideKnock|nil
function O.new(game)
    -- The real-time close-ups are mounted separately from the web assets.
    if cache:Exists("Models/TrialIce.mdl") and cache:Exists("Models/TrialSun.mdl")
        and cache:Exists("Sounds/SeaKnock.wav") then
        return require("knock").new(game)
    end
    if not VideoPlayer or not nvgCreateVideo then return end
    local player=VideoPlayer:new()
    if not player:AsyncLoad("Videos/Knock.mp4",1920,1080) then player:Dispose();return end
    return setmetatable({player=player,warmup=0,started=false,listen=GetPlatform()=="Web",position=0.0,stalled=0.0},O)
end

function O:close()
    if self.context and self.image then nvgDeleteVideo(self.context,self.image) end
    self.player:Dispose()
end

function O:step(dt)
    local player=self.player
    -- Browsers mute autoplay until the first gesture. Don't lose the knock.
    if self.listen and (input:GetMouseButtonPress(MOUSEB_LEFT) or input:GetNumTouches()>0) then self.listen=false end
    -- Let the first harbour cut and its motion blur pass settle before the mixer starts.
    if self.warmup>=3 and not self.started and not self.listen then
        player:Play();self.started=true
    end
    player:Update()
    if player:GetState()==VIDEO_ENDED then return "ended" end
    if not self.started and not player:IsAsyncLoading() and not player:IsReady() then return "failed" end
    if self.listen and self.image then return end
    local t=player:GetCurrentTime()
    self.stalled=t>self.position and 0 or self.stalled+dt
    self.position=t
    if self.stalled>=3 then return "failed" end
end

---@param vg NVGContextWrapper
function O:draw(vg,w,h)
    if not self.image and self.player:IsReady() then
        local image=nvgCreateVideo(vg,self.player:GetTexture())
        if image>0 then self.context=vg;self.image=image end
    end
    if not self.image then return false end
    if self.position<=0 then self.warmup=self.warmup+1;return false end
    local width=math.min(w,h*16/9)
    local height=width*9/16
    local x,y=(w-width)/2,(h-height)/2
    nvgBeginPath(vg);nvgRect(vg,x,y,width,height)
    nvgFillPaint(vg,nvgImagePattern(vg,x,y,width,height,0,self.image,1));nvgFill(vg)
    return true
end
return O
