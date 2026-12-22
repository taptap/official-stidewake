-- Contacts own their original control until release. The view and hit boxes
-- use the same design coordinates, even on a high-DPI letterboxed display.
local platform=GetNativePlatform()
local mobile=platform=="Android" or platform=="iOS" or platform=="HarmonyOS"
local T={mobile=mobile,active=mobile or input.touchEmulation,menu=false,hold=0.0}
local regions={}
local fingers,pressed={},{}
local mode,hidden,scale
local cursorX,cursorY
local knockStart
local LONG_MS=350
local dx,dy,zoom=0.0,0.0,0.0
local function clear()
    fingers,pressed={},{}
    cursorX,cursorY=nil,nil
    knockStart,T.knockProgress=nil,nil
    T.hold,dx,dy,zoom=0,0,0,0
end

function T.layout(g,k)
    if mode~=g.mode or hidden~=g.hide or scale~=k then
        clear();T.menu=false
        mode,hidden,scale=g.mode,g.hide,k
    end
    regions={}
end

function T.region(key,x,y,w,h)
    regions[#regions+1]={key=key,x=x,y=y,w=w,h=h}
end

function T.down(key)
    for _,f in pairs(fingers) do if f.key==key then return true end end
    return false
end

function T.stick()
    for _,f in pairs(fingers) do
        if f.key=="helm" then
            local x,y=f.x-f.area.x,f.y-f.area.y
            local len=math.max(76,math.sqrt(x*x+y*y))
            return x/len,y/len
        end
    end
    return 0,0
end

local function hit(r,x,y)
    return math.abs(r.x-x)<=r.w*.5 and math.abs(r.y-y)<=r.h*.5
end
local holds={fast=true,brake=true,deeper=true,rise=true,sink=true,home=true,reset=true}
local function begin(_,e)
    T.active=true
    if not scale then return end
    if hidden then pressed.hide=true;return end
    local x,y=e:GetInt("X")/scale,e:GetInt("Y")/scale
    local id=e:GetInt("TouchID")
    for i=#regions,1,-1 do
        local r=regions[i]
        if hit(r,x,y) then
            local key=r.key
            if T.down(key) or T.down("home") or T.down("reset") then return end
            fingers[id]={key=key,x=x,y=y,area=r}
            if key=="home" or key=="reset" then T.hold=0 end
            if key~="helm" and not holds[key] then pressed[key]=true end
            return
        end
    end
    if T.menu then pressed.menu=true
    elseif mode=="play" or mode=="photo" or mode=="dive" then
        fingers[id]={key="look",x=x,y=y}
    end
end
local function move(_,e)
    local id=e:GetInt("TouchID")
    local f=fingers[id];if not f then return end
    local x,y=e:GetInt("X")/scale,e:GetInt("Y")/scale
    if f.key=="look" then
        local other
        for _,v in pairs(fingers) do if v~=f and v.key=="look" then other=v;break end end
        if other then
            local function span(a,b) return math.sqrt((a-other.x)^2+(b-other.y)^2) end
            zoom=zoom+(span(x,y)-span(f.x,f.y))/23
        else dx,dy=dx+x-f.x,dy+y-f.y end
    elseif holds[f.key] and not hit(f.area,x,y) then
        fingers[id]=nil
    end
    f.x,f.y=x,y
end

function T.init()
    SubscribeToEvent("TouchBegin",begin)
    SubscribeToEvent("TouchMove",move)
    SubscribeToEvent("TouchEnd",function(_,e) fingers[e:GetInt("TouchID")]=nil end)
    SubscribeToEvent("InputFocus",function(_,e) if not e:GetBool("Focus") then clear() end end)
    SubscribeToEvent("ScreenMode",function() clear();scale=nil end)
end

function T.read(g,k,dt)
    if g.mode=="knock" then
        -- Only a new press counts. The player may still be braking on arrival.
        k.pick=nil
        if k.space then knockStart=Time:GetSystemTime() end
        if knockStart then
            local ms=(Time:GetSystemTime()-knockStart)&0xffffffff
            T.knockProgress=math.min(1,ms/LONG_MS)
            if ms>=LONG_MS or not k.brake then
                k.pick=ms>=LONG_MS and 2 or 1
                knockStart=nil
            end
        end
        if not k.brake then T.knockProgress=nil end
    end
    if mode==g.mode and scale and (g.mode=="station" or g.mode=="dialogue" and (g.tuning or g.opening)) then
        local click=input:GetMouseButtonPress(MOUSEB_LEFT)
        -- Web can move the visible cursor without reporting a relative mouse delta.
        local p=input:GetMousePosition()
        local moved=cursorX and (cursorX~=p.x or cursorY~=p.y)
        cursorX,cursorY=p.x,p.y
        if click or moved then
            k.pointed=true
            for i=#regions,1,-1 do
                local r=regions[i]
                if hit(r,p.x/scale,p.y/scale) then
                    k.hover=r.key
                    if click then k[r.key]=true end
                    break
                end
            end
        end
    end
    if not T.active or mode~=g.mode then return k end
    if pressed.menu then
        T.menu=not T.menu;clear()
        return k
    end
    for key in pairs(pressed) do
        if key=="one" or key=="two" then k.pick=key=="one" and 1 or 2 else k[key]=true end
        if T.menu then T.menu=false;clear();return k end
    end
    pressed={}
    for key in pairs(holds) do
        if T.down(key) then
            if key=="home" or key=="reset" then
                T.hold=T.hold+dt
                if T.hold>=(key=="home" and 1 or 2) then
                    if key=="reset" then k.restart=true else k.home=true end
                    T.menu=false;clear();return k
                end
            else k[key]=true end
        end
    end
    if not T.down("home") and not T.down("reset") then T.hold=0 end
    if T.down("helm") then
        local x,y=T.stick()
        k.turn=math.abs(x)>.14 and x or 0
        k.up,k.down=y<-.18,y>.18
        k.right,k.left=x>.22,x<-.22
    end
    if T.down("look") or dx~=0 or dy~=0 then k.drag=true;k.dx=dx;k.dy=dy end
    k.wheel=(k.wheel or 0)+zoom
    dx,dy,zoom=0,0,0
    return k
end
return T
