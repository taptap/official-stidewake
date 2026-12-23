local W=require("archipelago")
local A=require("atmosphere")
local E=require("echo")
local T=require("touch")
local Perf=require("perf")
local U={}
---@type NVGContextWrapper|nil, integer, integer, integer, integer
local c,bold,body,mono,serif
---@type table<string,integer>
local images={}
local function color(r,g,b,a) return nvgRGBA(r,g,b,math.floor(math.max(0,math.min(a or 255,255)))) end
local bright=color(255,246,224);local sea=color(149,222,231);local gold=color(255,194,108);local gray=color(198,202,220)
local ink=color(14,17,32,222);local edge=color(235,210,181,76);local black=color(9,10,19)
local brass=color(241,177,106,144);local danger=color(255,132,104);local glass=color(25,30,51,209)
-- Wheelhouse only. Leave the navigation and rescue HUD colours intact.
local deck={
    paper=color(237,246,241),mist=color(183,215,218),ice=color(135,210,214),
    rule=color(126,197,203,131),hairline=color(144,204,208,61),quiet=color(111,166,175,164),
    amber=color(255,181,91),light=color(255,231,181),deep=color(7,28,33),key=color(6,24,29,217),
}
local mid,right=NVG_ALIGN_CENTER,NVG_ALIGN_RIGHT
local function txt(f,s,x,y,str,col,a)
    nvgFontFaceId(c,f);nvgFontSize(c,s);nvgTextAlign(c,(a or NVG_ALIGN_LEFT)|NVG_ALIGN_MIDDLE)
    nvgFillColor(c,col or bright);nvgText(c,x,y,str,nil)
end
local function lettering(size,spacing,x,y,label,col,align)
    nvgTextLetterSpacing(c,spacing)
    txt(serif,size,x,y,label,col,align)
    nvgTextLetterSpacing(c,0)
end
local function rect(x,y,w,h,col)
    nvgBeginPath(c);nvgRect(c,x,y,w,h);nvgFillColor(c,col);nvgFill(c)
end
local function line(x,y,X,Y,col,l)
    nvgBeginPath(c);nvgMoveTo(c,x,y);nvgLineTo(c,X,Y);nvgStrokeColor(c,col);nvgStrokeWidth(c,l or 1);nvgStroke(c)
end
local function circle(x,y,r,col,fill)
    nvgBeginPath(c);nvgCircle(c,x,y,r)
    if fill then nvgFillColor(c,col);nvgFill(c) else nvgStrokeWidth(c,1.2);nvgStrokeColor(c,col);nvgStroke(c) end
end
local function mark(x,y,r,col)
    for i=-1,1,2 do for j=-1,1,2 do line(x+i*r,y,x,y+j*r,col,1.6) end end
end
local function gradient(x,y,w,h,k,l)
    nvgBeginPath(c);nvgRect(c,x,y,w,h);nvgFillPaint(c,nvgLinearGradient(c,x,y,x,y+h,color(9,10,23,k),color(9,10,23,l)));nvgFill(c)
end
local function backing(x,y,w,h,feather,alpha)
    local vg=c --[[@as NVGContextWrapper]]
    local pad=feather*.5+1
    nvgBeginPath(vg);nvgRect(vg,x-pad,y-pad,w+2*pad,h+2*pad)
    nvgFillPaint(vg,nvgBoxGradient(vg,x,y,w,h,h*.45,feather,color(9,10,23,alpha),color(9,10,23,0)))
    nvgFill(vg)
end
-- The receiver's two short lights and one long light repeat on every live channel.
local function signal(x,y,col)
    rect(x,y-1.5,6,3,col);rect(x+11,y-1.5,6,3,col);rect(x+22,y-1.5,18,3,col)
end
local function plate(x,y,w,h,fill,stroke)
    local cut=math.min(12,h*.22)
    nvgBeginPath(c);nvgMoveTo(c,x+cut,y);nvgLineTo(c,x+w,y);nvgLineTo(c,x+w,y+h-cut)
    nvgLineTo(c,x+w-cut,y+h);nvgLineTo(c,x,y+h);nvgLineTo(c,x,y+cut);nvgClosePath(c)
    nvgFillColor(c,fill);nvgFill(c);nvgStrokeColor(c,stroke or edge);nvgStrokeWidth(c,1);nvgStroke(c)
end
local function arc(x,y,r,a,b,col,width)
    nvgBeginPath(c);nvgArc(c,x,y,r,a,b,NVG_CW)
    nvgStrokeWidth(c,width);nvgStrokeColor(c,col);nvgStroke(c)
end
local function keycap(x,y,width,label,palette)
    local fg=palette and palette.paper or bright
    plate(x,y-12,width,24,palette and palette.key or ink,palette and palette.rule or brass)
    if label then txt(body,14,x+width/2,y,label,fg,mid);return end
    for dir=-1,1,2 do
        local cx=x+width/2+dir*9
        line(cx-5,y-dir*2,cx,y+dir*3,fg,1.6)
        line(cx,y+dir*3,cx+5,y-dir*2,fg,1.6)
    end
end
local function emblem(x,y,s,col)
    for j=-1,1,2 do
        line(x,y+s*.77,x+s*j,y-s*.62,col,s*.14)
        line(x+s*j,y-s*.62,x+s*.35*j,y-s*.32,col,s*.14)
    end
    line(x,y-s*.74,x,y+s*.14,col,s*.105)
end
function U.init()
    c=assert(nvgCreate(1))
    bold=nvgCreateFont(c,"Tide Heading","Fonts/MiSans-Bold.ttf")
    body=nvgCreateFont(c,"Tide Reading","Fonts/MiSans-Regular.ttf")
    mono=nvgCreateFont(c,"Tide Dial","Fonts/Anonymous Pro.ttf")
    serif=nvgCreateFont(c,"Station Serif","Radio/StationSerif.ttf")
    if serif>=0 then nvgAddFallbackFontId(c,serif,bold) else serif=bold end
    return c
end
function U.close()
    if not c then return end
    for _,image in pairs(images) do if image>0 then nvgDeleteImage(c,image) end end
    images={};nvgDelete(c);c=nil
end
---@type number, number, number, number
local leftSide,rightSide,bottom,top
local function button(key,label,x,y,w,accent,h)
    h=h or 68
    local on=T.down(key)
    local stroke=accent or gold
    T.region(key,x,y,w,h)
    plate(x-w/2,y-h/2,w,h,on and stroke or glass,accent or edge)
    rect(x-w/2,y-9,3,18,on and black or stroke)
    txt(bold,21,x,y,label,on and black or accent or bright,mid)
    if on and (key=="home" or key=="reset") then
        rect(x-w*.43,y+h*.34,w*.86*T.hold/(key=="home" and 1 or 2),4,black)
    end
end
local function dial(key,label,x,y,r,accent)
    local on=T.down(key)
    local stroke=accent or bright
    T.region(key,x,y,r*2+8,r*2+8)
    circle(x,y,r,on and stroke or ink,true)
    circle(x,y,r,edge);circle(x,y,r-6,on and black or edge)
    arc(x,y,r-2,3.55,5.88,stroke,3)
    signal(x-20,y+24,on and black or stroke)
    txt(bold,r>52 and 25 or 22,x,y,label,on and black or accent or bright,mid)
end
local function helm()
    local x,y=leftSide+141,bottom-144
    T.region("helm",x,y,260,260)
    circle(x,y,105,color(14,17,32,130),true);circle(x,y,105,edge);circle(x,y,71,edge)
    for i=0,23 do
        local a=i*math.pi/12
        arc(x,y,101,a-.014,a+.014,i%6==0 and gold or edge,5)
    end
    for i=0,3 do
        local a=i*math.pi/2;local u,v=math.sin(a),-math.cos(a)
        for j=-1,1,2 do line(x+92*u,y+92*v,x+82*u+v*j*10,y+82*v-u*j*10,i==0 and gold or bright,3) end
    end
    local u,v=T.stick();x,y=x+u*76,y+v*76
    circle(x,y,44,ink,true);circle(x,y,44,gold);circle(x,y,39,edge)
    emblem(x,y,19,T.down("helm") and gold or bright)
end
local function menu(g,w,h)
    local x,y=w/2,h/2
    local photo=g.mode=="photo"
    local items
    if photo then
        local p=g.photo
        items={{"setting","下一项"},{"toggle","开关对比"},{"hour","时刻"},{"weather","天气"},
            {"native","切换天空"},{"still",p.still and "继续海况" or "暂停海况"},{"auto",p.auto and "固定曝光" or "自动曝光"}}
        if p.proxy.submerged then items[8]={"lamp",p.proxy.dive.dark and "开灯" or "关灯"}
        else items[8]={"trial","海上试航"} end
    else
        items={{"story",E.target(g) and "切回主线" or g.seed>0 and "回看尾声" or "第七十三声"},{"photo","摄影模式"},
            {"cycle","切换信标"},{"replay","重播序章"},{"hide","隐藏界面"},{"home","长按拖回起点"}}
        if g.lastTalk>0 then items[#items+1]={"repeatTalk","回看通话"} end
        if g.ending>0 then items[#items+1]={"reset","长按重新启航"} end
    end
    rect(0,0,w,h,color(9,10,23,154));plate(x-306,y-266,612,532,ink,brass)
    signal(x-267,y-236,gold);txt(mono,15,x-214,y-236,photo and "VIEWFINDER" or "PETREL  /  09",gold)
    lettering(32,4,x-267,y-196,photo and "摄影设置" or "航行菜单",bright)
    button("menu","返回",x+202,y-208,124,gold,60)
    for i,item in ipairs(items) do
        button(item[1],item[2],x+(i%2==1 and -139 or 139),y-115+math.floor((i-1)/2)*80,256,(item[1]=="reset" or item[1]=="home") and danger or nil)
    end
    if not photo and not g.showOnly then
        button("station","保存并返回主界面",x,y+211,534,gold,60)
    else
        txt(body,18,x,y+211,photo and "拖动环视   /   双指变焦   /   轻触画面恢复界面" or "拖回起点消耗 1 个零件   /   隐藏界面后轻触恢复",gray,mid)
    end
end
local function loadImage(path)
    local image=images[path]
    if not image then
        image=nvgCreateImage(c,path,0)
        images[path]=image
    end
    return image
end
local function drawImage(image,x,y,w,h)
    if image<=0 then return end
    nvgBeginPath(c);nvgRect(c,x,y,w,h)
    nvgFillPaint(c,nvgImagePattern(c,x,y,w,h,0,image,1));nvgFill(c)
end
local function glow(x,y,r,alpha)
    nvgBeginPath(c);nvgCircle(c,x,y,r)
    nvgFillPaint(c,nvgRadialGradient(c,x,y,0,r,color(255,178,92,alpha),color(255,125,50,0)))
    nvgFill(c)
end
local beats=require("signals")[1].beats
local function knockLight(t)
    for i,beat in ipairs(beats) do
        local d=(t-beat)/(i==3 and .81 or .32)
        if d>=0 and d<1 then return (1-d)^2 end
    end
    return 0
end
local function stationX()
    return leftSide+math.min(172,(rightSide-leftSide)*.087)
end
local function mastLabel(bx,by)
    -- Move the caption to the clear side of the aerial on narrow displays.
    local side=bx-195<stationX()+395 and 1 or -1
    local y=by<top+90 and by+37 or by-37
    local x=bx+42*side
    local left=x-(side<0 and 142 or 0)
    line(bx+23*side,(by+y)/2,x,y,deck.rule)
    line(x,y,x+142*side,y,deck.rule)
    backing(left-5,y-27,152,25,28,165)
    txt(body,15,left+5,y-16,"东海旧岸",deck.paper)
    txt(mono,16,left+137,y-16,"2189",deck.amber,right)
end
-- Normalized anchors in Wheelhouse.jpg. Light, reflection and input share the crop.
local lampU,lampV=.8502,.4251
local function tower(x,y,width,height,t,s)
    local bx,by=x+width*lampU,y+height*lampV
    local listening=s and (s.preview or s.listening)
    local phase=s and s.preview or t%4.6
    local pulse=knockLight(phase)
    local lens=height*.014
    glow(bx,by,lens*(3.2+2*pulse),52+125*pulse)
    if pulse>0 then circle(bx,by,lens*.71,color(255,250,215,218*pulse),true) end
    for _,beat in ipairs(beats) do
        local d=(phase-beat)/1.35
        if d>=0 and d<1 then
            circle(bx,by,lens+d*(listening and 95 or 54),color(255,214,145,(listening and 218 or 95)*(1-d)^2))
        end
    end
    if s then
        T.region("listen",bx,by,math.max(96,width*.071),height*.205)
        if listening then
            for a=0,3 do arc(bx,by,23,a*1.571+.22,a*1.571+1.35,deck.light,1.4) end
            mastLabel(bx,by)
        end
    end
    -- Follow the short diagonal glint on the wave below the lamp.
    for i=1,14 do
        local v=(i*9%17)/17
        local u=.89-.034*v+.006*math.sin(t*1.7+i*4)
        local d=math.max(0,math.cos(t*2.1+23*i))^3
        if d>.025 then
            local px,py=x+width*u,y+height*(.756+.042*v+.002*math.cos(t+i))
            line(px-2,py+1,px+3+6*d,py-1,color(255,206,128,(115+90*pulse)*d),1.3)
        end
    end
end
local function wheelhouse(w,h,shade,t,s)
    local image=loadImage("Radio/Wheelhouse.jpg")
    if image<=0 then
        nvgBeginPath(c);nvgRect(c,0,0,w,h)
        nvgFillPaint(c,nvgLinearGradient(c,0,0,w,h,deck.deep,color(58,101,111)));nvgFill(c)
    else
        local iw,ih=nvgImageSize(c,image)
        local scale=math.max(w/iw,h/ih)*(1.009+.003*math.sin(.44*t))
        local width,height=iw*scale,ih*scale
        local x=(w-width)*lampU
        local y=math.min(0,math.max((h-height)*.80,top+62-height*lampV))
        y=math.min(0,math.max(h-height,y+1.8*math.sin(t*.85)))
        drawImage(image,x,y,width,height)
        tower(x,y,width,height,t,s)
    end
    nvgBeginPath(c);nvgRect(c,0,0,w,h)
    nvgFillPaint(c,nvgLinearGradient(c,w*.16,0,w*.57,0,color(4,18,25,shade),color(4,18,25,0)));nvgFill(c)
    nvgBeginPath(c);nvgRect(c,0,h-112,w,112)
    nvgFillPaint(c,nvgLinearGradient(c,0,h-112,0,h,color(2,13,18,0),color(2,13,18,195)));nvgFill(c)
end
---@param speech TideRadioLine
local function transmission(g,x,speech)
    local vg=c --[[@as NVGContextWrapper]]
    local image=loadImage(speech.image)
    local lin=speech.who==0
    local accent=lin and sea or gold
    -- Keep the face left of the bow and the caption inside the two control banks.
    local h=T.active and 470 or 530
    local w=h*.8
    local left=math.max(leftSide+(T.active and 194 or 142),x-(T.active and 500 or 550))
    local y=bottom-(T.active and 106 or 20)
    local a=math.min(1,(g.cue.duration-g.rxTime)/.22,g.rxTime/.22)
    a=a*a*(3-2*a)
    nvgSave(vg);nvgGlobalAlpha(vg,a)
    if image>0 then
        local py=y-h+18*(1-a)
        backing(left+w*.23,py+h*.18,w*.58,h*.68,206,145)
        drawImage(image,left,py,w,h)
    end
    -- The longest line needs 15 full-width glyphs even beside the tablet controls.
    local edgeX=rightSide-(T.active and 285 or 248)
    local start=image>0 and math.min(left+w*.8,edgeX-15*25) or x-215
    local room=edgeX-start
    nvgTranslate(vg,start,bottom-(T.active and 157 or 102))
    nvgFontFaceId(vg,bold);nvgFontSize(vg,31)
    local width=nvgTextBounds(vg,0,0,speech.text)
    local size=31*math.min(1,room/width)
    local span=math.min(room,math.max(324,width))
    plate(-24,-94,span+44,130,ink)
    lettering(26,3,0,-61,lin and "林澈" or "乔岚",accent)
    signal(82,-60,accent);txt(mono,16,span,-60,"CH 09",gray,right)
    rect(0,-34,span,1,edge);rect(0,-35,span*(1-g.rxTime/g.cue.duration),2,accent)
    txt(bold,size,0,2,speech.text,black)
    txt(bold,size,0,0,speech.text,bright)
    nvgRestore(vg)
end
local function notice(g,x,y,hint)
    local msg=hint or (g.msgTime>0 and (T.active and g.touchMsg or g.msg))
    local extra
    if g.rxTime>0 and type(g.rx)=="table" then
        transmission(g,x,g.rx)
        y=top+115
    elseif g.rxTime>0 then
        extra=msg;msg=g.rx
    end
    if not msg then return end
    -- Keep the subtitle in place and grow toward the centre of the screen.
    local height,size=T.active and 48 or 44,T.active and 19 or 17
    local width=math.min(548,math.max(242,math.max(utf8.len(msg),extra and utf8.len(extra) or 0)*size+56))
    local offset=extra and size+8 or 0
    local start=y-height/2-(T.active and 0 or offset)
    plate(x-width/2,start,width,height+offset,ink,brass)
    mark(x-width/2+14,start+(height+offset)/2,4,gold)
    txt(body,size,x,y,msg,bright,mid)
    if extra then txt(body,size-1,x,y+(T.active and offset or -offset),extra,sea,mid) end
end
local labels={"船体","淡水","电量"}
local function reserves(g,x,y)
    for i,v in ipairs({g.hull,g.water,g.charge}) do
        local u=x+(T.active and (i-2)*157 or 0)
        local z=y+(T.active and 0 or (i-2)*28)
        local width=T.active and 80 or 119
        local col=v<24 and danger or i==2 and sea or gold
        txt(body,T.active and 18 or 14,u-46,z,labels[i],v<24 and danger or bright)
        rect(u,z-3,width,6,edge)
        if v>0 then rect(u,z-3,width*v/100,6,col) end
        for j=1,9 do rect(u+width*j/10-1,z-3,2,6,black) end
        if not T.active then txt(mono,17,u+159,z,tostring(math.ceil(v)),col,right) end
    end
end
local function speedometer(g,x,y)
    local speed=math.abs(g.speed)*3.6
    local angle=2.58+4.26*math.min(1,speed/144)
    circle(x,y,57,ink,true);circle(x,y,57,edge)
    arc(x,y,51,2.58,6.84,edge,3)
    if speed>.1 then arc(x,y,51,2.58,angle,gold,3) end
    for i=0,18 do
        local a=2.58+4.26*i/18
        arc(x,y,45,a-.018,a+.018,i%3==0 and bright or edge,i%3==0 and 6 or 3)
    end
    circle(x+51*math.cos(angle),y+51*math.sin(angle),3.5,gold,true)
    txt(mono,36,x,y-3,string.format("%03d",math.floor(speed)),bright,mid)
    txt(mono,14,x,y+24,g.speed<-.1 and "REV" or "KM/H",gold,mid)
end
local function sailing(g,w,h,mission)
    local x,r,b=w/2,rightSide,bottom
    local action,canDive,hint
    for _,site in ipairs(W.sites) do
        local d=g:distance(site)
        if d<38 then canDive=true end
        if d<32 then action="接入";if math.abs(g.speed)>9 then hint="长按制动后接入" end end
    end
    for _,loot in ipairs(W.loot) do if not action and loot.node.enabled and g:distance(loot)<19 then action="打捞" end end
    for _,port in ipairs(W.towns) do if not action and g:distance(port)<42 then action="补给" end end
    if mission and g:distance(mission)<=mission.radius then
        if g.chapter==4 then hint="穿过两盏蓝灯之间"
        else
            action=({"回敲","供电","拖带",nil,"靠岸"})[g.chapter]
            if math.abs(g.speed)>8 then hint="长按制动后靠泊" end
        end
    end
    helm()
    button("map","航图",r-211,top+63,114,gold);button("menu","菜单",r-82,top+63,114)
    dial("brake","制动",r-219,b-90,49)
    dial("fast","加速",r-99,b-106,61,gold)
    dial("scan",g.cool>0 and math.ceil(g.cool).."s" or "声呐",r-218,b-206,48,g.cool==0 and sea or gray)
    dial("use",action or "交互",r-99,b-232,50,action and gold or sea)
    if canDive then button("dive","潜航",r-101,b-340,112,sea) end
    local hr=math.floor(A.tod)
    txt(mono,23,r-31,top+124,string.format("%02d:%02d",hr,math.floor((A.tod-hr)*60)),gold,right)
    txt(body,18,r-117,top+124,A.weather>.55 and "风暴 · 减速" or "东海 · 旧岸区",A.weather>.55 and danger or bright,right)
    plate(leftSide+55,b-316,172,47,ink)
    txt(mono,32,leftSide+78,b-292,string.format("%03d",math.floor(math.abs(g.speed)*3.6)),bright)
    txt(mono,17,leftSide+154,b-289,g.speed<-.1 and "REV" or "KM/H",gold)
    txt(body,17,x,b-78,"推进 "..g.upgrade.." 级     /     零件 "..g.parts,bright,mid)
    reserves(g,x-16,b-42)
    notice(g,x,top+115,hint)
end
local function movie(g,w,h)
    local t=g.movie;local bar=math.max(38,(h-w/2.39)/2)
    rect(0,0,w,bar,black);rect(0,h-bar,w,bar,black)
    if g.cut==7 then
        rect(0,0,w,h,color(14,12,31,143))
        local x,y=w/2,h*.46
        local title=loadImage("Radio/Station9.png")
        if title>0 then drawImage(title,x-182,y-88,364,161)
        else lettering(98,9,x,y,"九号台",bright,mid) end
        lettering(18,7,x,y+99,"STATION 9",bright,mid);signal(x-20,y+140,gold)
    elseif g.cut and t%6>.4 and t%6<5.55 then
        txt(body,18,w/2,h-bar*.54,g.sub,bright,mid)
        if g.cut==1 then
            backing(leftSide+10,bar+22,312,120,109,150)
            signal(leftSide+46,bar+54,gold)
            txt(mono,15,leftSide+102,bar+54,"31° 14' N    /    121° 29' E",bright)
            lettering(24,3,leftSide+45,bar+97,"东海旧岸    2189 年",bright)
        end
    end
    if not g.master and not T.active then txt(body,12,w-30,bar*.5,"空格  跳过",gray,right) end
    if g.fade>0 then rect(0,0,w,h,color(0,0,0,g.fade*255)) end
end
local function map(g,w,h)
    rect(0,0,w,h,color(11,13,28,241))
    local a=rightSide-math.max(342,(rightSide-leftSide)*.293)
    local x,y=(leftSide+a-38)/2,(top+bottom)/2
    local radius=math.min((bottom-top)*.4,x-leftSide-58)
    -- Fit the boat even at the outer current. Grid squares always measure 100 m.
    local extent=math.max(6,math.ceil(math.max(math.abs(g.x),math.abs(g.z-360))/100))
    local k=radius/(extent*100)
    local grid=color(137,164,215,35)
    nvgBeginPath(c);nvgCircle(c,x,y,radius)
    nvgFillPaint(c,nvgRadialGradient(c,x,y,0,radius,color(49,59,91,184),color(25,33,55,124)));nvgFill(c)
    for j=-extent,extent do
        line(x+j*100*k,y-radius,x+j*100*k,y+radius,grid)
        line(x-radius,y+j*100*k,x+radius,y+j*100*k,grid)
    end
    for j=2,extent,2 do circle(x,y,j*100*k,grid) end
    circle(x,y,radius+9,edge)
    for j=0,71 do
        local t=j*math.pi/36
        arc(x,y,radius+9,t-.002,t+.002,j%9==0 and gold or edge,j%9==0 and 15 or 5)
    end
    txt(mono,19,x,y-radius-35,"N",gold,mid);txt(mono,16,x,y+radius+35,"S",gray,mid)
    txt(mono,16,x-radius-36,y,"W",gray,mid);txt(mono,16,x+radius+36,y,"E",gray,mid)
    local function xy(b) return x+b.x*k,y-(b.z-360)*k end
    local land=color(89,99,133,182)
    for _,b in ipairs(W.blocks) do
        local a,d=xy(b)
        if b.r>0 and math.max(math.abs(a-x),math.abs(d-y))<radius then circle(a,d,math.max(2,b.r*k),land,true) end
    end
    for _,b in ipairs(W.loot) do if b.node.enabled then local a,d=xy(b);mark(a,d,3,gold) end end
    for _,b in ipairs(W.towns) do local a,d=xy(b);rect(a-4,d-4,8,8,gold) end
    local px,py=xy(g)
    local mission=E.target(g)
    local dx,dy=xy(mission or g.goal)
    if g.ending==0 or mission then
        line(px,py,dx,dy,gold,1.7);circle(dx,dy,22,brass)
    end
    if mission then
        mark(dx,dy,15,gold)
    end
    for i,b in ipairs(W.sites) do
        local a,d=xy(b);local col=b.done and gray or sea
        circle(a,d,12,black,true);circle(a,d,12,col)
        txt(mono,16,a,d,tostring(i),col,mid)
        if T.active and i<=3 and not b.done then T.region(({"one","two","third"})[i],a,d,70,70) end
    end
    circle(px,py,5,bright,true);circle(px,py,9,bright)
    line(px,py,px+math.sin(math.rad(g.yaw))*22,py-math.cos(math.rad(g.yaw))*22,bright,2)
    local start=y-302
    line(a-30,start,a-30,y+302,edge)
    signal(a,start,gold);txt(mono,16,a+54,start,"EAST SEA  /  09",gold)
    lettering(37,4,a,start+46,"旧岸航图",bright)
    txt(body,15,a,start+91,"北向上    /    每格 100 米",gray)
    local target=mission or g.goal
    txt(bold,18,a,start+138,(mission or g.ending==0) and target.name.."    "..math.floor(g:distance(target)).." m" or "自由航行",gold)
    for i,b in ipairs(W.sites) do
        local z=start+197+(i-1)*68
        local done=b.done or i==4 and g.ending>0
        local info=done and "已连通" or i==4 and g.count<3 and "锁定" or math.floor(g:distance(b)).." m"
        local active=b==target and not done
        if active or (T.active and not done and i<=3) then plate(a-6,z-28,285,56,glass,active and gold or edge) end
        if T.active and i<=3 and not done then T.region(({"one","two","third"})[i],a+136,z,286,64) end
        txt(mono,18,a+10,z,"0"..i,active and gold or sea)
        txt(bold,19,a+52,z,b.name,done and gray or bright)
        txt(body,16,a+262,z,info,active and gold or gray,right)
    end
    rect(a,start+455,9,9,gold);txt(body,15,a+20,start+460,"浮港补给",bright)
    mark(a+142,start+460,5,gold);txt(body,15,a+157,start+460,"漂流物资",bright)
    if T.active then button("map","返回驾驶",a+136,start+558,284,gold);return end
    txt(body,15,a,start+513,"1 – 3   选择主线信标       M   返回驾驶",bright)
    txt(body,15,a,start+548,"J   驾驶时切换故事航线",gray)
    txt(body,15,a,start+581,"退格   拖回起点，消耗 1 个零件",gray)
end
local function fork(x,y,i,title,note)
    local accent=i==1 and gold or sea
    local h=note and 108 or 84
    if T.active then T.region(i==1 and "one" or "two",x,y,356,h) end
    plate(x-178,y-h/2,356,h,ink,brass)
    local row=note and y-17 or y
    mark(x-133,row,19,accent);txt(mono,19,x-133,row,tostring(i),accent,mid)
    lettering(23,2,x-89,row,title,bright)
    if note then txt(body,16,x,y+24,note,gray,mid) end
end
local function choice(g,w,h)
    if g.mode=="choice" then rect(0,0,w,h,color(12,13,30,193)) else gradient(0,h*.39,w,h*.61,0,251) end
    local x=w/2;local y=g.mode=="ending" and (T.active and bottom*.67 or h*.72) or h*.39
    signal(x-20,y-130,gold)
    txt(mono,16,x,y-95,g.mode=="choice" and "ARK  /  FINAL UPLINK" or "ARK  /  72 SURVIVORS",gold,mid)
    lettering(41,5,x,y-32,g.mode=="choice" and "只剩一次传输" or (g.ending==1 and "万家灯火" or "第一次呼吸"),bright,mid)
    if g.mode=="choice" then
        txt(body,18,x,y+22,g.rx,bright,mid)
        txt(body,17,x,y+57,"七十二个孩子在水下等我们。",bright,mid)
        fork(x-190,y+169,1,"公开航道","召集所有船只，保留水下医院")
        fork(x+190,y+169,2,"紧急浮升","抛弃医院，立刻送育儿舱上浮")
    else
        txt(body,20,x,y+42,g.rx or "",bright,mid)
        if T.active then button("skip","继续自由航行",x,bottom-72,260,gold)
        else keycap(x-87,y+140,48,"空格");txt(body,17,x+32,y+140,"继续自由航行",gold,mid) end
    end
end
local function dive(g,w,h)
    local q=g.dive
    gradient(0,0,w,top+176,218,0);gradient(0,bottom-156,w,h-bottom+156,0,228)
    local x,y=w*.5,h*.5
    local l,r=leftSide+36,rightSide-36
    signal(l,top+38,gold);txt(mono,17,l+54,top+38,"ROV   /   0"..q.index,gold)
    txt(bold,22,l,top+75,W.sites[q.index].name.."   ·   水下救生舱",bright)
    local power=q.life<20 and danger or gold
    txt(body,18,r,top+38,"潜航电量   "..math.ceil(q.life).." s",power,right)
    rect(r-166,top+60,166,4,edge);rect(r-166,top+60,166*q.life/90,4,power)
    txt(body,16,r,top+89,string.format("%04.1f m/s   /   ",q.speed or 0)..(q.dark and "灯灭" or "灯亮"),bright,right)
    local depth=-q.y
    local centre=T.active and top+267 or y
    for i=math.max(0,math.ceil(depth-7)),math.floor(depth+7) do
        local z=centre+(i-depth)*17
        line(l,z,l+(i%5==0 and 27 or 10),z,i%5==0 and sea or edge,1.5)
        if i%5==0 and math.abs(z-centre)>26 then txt(mono,16,l+35,z,tostring(i),bright) end
    end
    plate(l-9,centre-19,108,38,ink,brass);txt(mono,21,l+44,centre,string.format("%.1f M",depth),gold,mid)
    local p=W.eye:WorldToScreenPoint(Vector3(W.sites[q.index].x,-23,W.sites[q.index].z))
    if p.x>.06 and p.x<.94 and p.y>.14 and p.y<.82 then
        local accent=q.range<16 and gold or sea
        mark(p.x*w,p.y*h,10,accent);circle(p.x*w,p.y*h,17,edge)
        txt(mono,18,p.x*w,p.y*h+34,math.ceil(q.range).." M",bright,mid)
    end
    local scanned=(g.archive & (1<<(q.index-1)))~=0
    if T.active then
        helm()
        dial("brake","上浮",rightSide-98,bottom-226,52,sea)
        dial("deeper","下潜",rightSide-98,bottom-99,59,gold)
        dial("lamp",q.dark and "开灯" or "关灯",rightSide-218,bottom-106,48)
        button("dive","收回",rightSide-96,top+166,120)
        if q.range<16 then button("use",scanned and "查看日志" or "提取日志",x,bottom-149,194,sea) end
        txt(bold,19,x,bottom-64,g.msgTime>0 and g.msg or q.range>=16 and "靠近舱体 16 米内提取日志" or "",bright,mid)
        return
    end
    local s=q.range<16 and (scanned and "E   查看护士日志" or "E   提取日志与零件") or "靠近舱体 16 米内提取日志"
    txt(bold,17,x,h-89,g.msgTime>0 and g.msg or s,bright,mid)
    txt(body,15,x,h-42,"W S  前后     A D  转向     C  下潜     空格  上浮     右键  环视     L  探照灯     F  收回",sea,mid)
end
local function waypoint(g,w,h,goal,height,meters)
    local angle=math.deg(math.atan(goal.x-g.x,goal.z-g.z))
    local dd=(angle-g.yaw+540)%360-180
    local bearing=w*.5+math.min(89,math.max(-89,dd))*2.23
    mark(bearing,top+64,6,gold)
    -- Keep one readout beside the bearing when the target leaves the view.
    local x,y=bearing+(dd>0 and -58 or 58),top+65
    if math.abs(dd)<40 and math.abs(g.orbit)<15 then
        local p=W.eye:WorldToScreenPoint(Vector3(goal.x,height,goal.z))
        local px,py=p.x*w,p.y*h
        if p.x>.05 and p.x<.95 and p.y>.14 and p.y<.83 then
            mark(px,py,12,ink);mark(px,py,10,gold);circle(px,py,2.5,bright,true)
            local labelY=py+(py<top+215 and 32 or -32)
            local side=px<leftSide+310 or px>rightSide-310
            local blocked=T.active and side and (labelY<top+220 or labelY>bottom-390)
            if not blocked and labelY>top+154 and labelY<bottom-130 then
                x,y=math.max(leftSide+48,math.min(rightSide-48,px)),labelY
            end
        end
    end
    local size=T.active and 22 or 19
    local half=math.floor(#meters*size*.3)+10
    plate(x-half,y-14,half*2,28,ink,brass)
    txt(mono,size,x,y,meters,gold,mid)
end
local function hud(g,w,h)
    local x=w*.5
    local mission=E.target(g)
    local goal=mission or g.goal
    local task=mission and ({"去听音浮标回应姐姐","启动潮汐发电机","拖带黄色救生艇","穿过两盏蓝灯之间","送乔岚回橙帆浮港"})[g.chapter] or "前往"..goal.name
    local meters=math.floor(g:distance(goal)).." m"
    -- Leave the horizon and wake clear between the instruments.
    gradient(0,0,w,top+166,193,0);gradient(0,bottom-156,w,h-bottom+156,0,209)
    local l=leftSide+33
    backing(l-37,top-26,330,164,115,118)
    emblem(l+12,top+43,13,gold)
    local title=mission and E.title(g) or g.ending>0 and "自由航行" or "海面以下   /   "..g.count.." / 3"
    txt(bold,T.active and 23 or 21,l+39,top+42,title,bright)
    signal(l,top+67,gold);line(l+51,top+67,l+256,top+67,edge)
    if not mission and g.ending>0 then task=T.active and "救援完成" or "救援完成  /  长按 N 两秒重开" end
    txt(bold,T.active and 20 or 17,l,top+92,task,gold)
    if T.active then
        backing(rightSide-265,top+85,280,63,90,135)
        backing(x-235,bottom-95,470,100,90,123)
    else
        local route=mission and "J   切回主线" or g.seed>0 and "J   回看尾声" or "J   第七十三声"
        txt(body,13,l,top+121,route..(g.lastTalk>0 and "      K   回看对话" or ""),gray)
        backing(w-240,h-128,260,138,98,130)
    end
    nvgSave(c);nvgTranslate(c,0,top)
    for i=-20,20 do
        local delta=(math.floor(g.yaw/5)+i)*5-g.yaw
        if math.abs(delta)<89 then
            local xx=x+delta*2.23;local deg=(delta+g.yaw)%360
            local major=math.floor(deg+.5)%45==0
            line(xx,36,xx,major and 48 or 41,major and bright or edge)
            if major then txt(mono,13,xx,22,({"N","NE","E","SE","S","SW","W","NW"})[math.floor(deg/45+.5)%8+1],bright,mid) end
        end
    end
    line(x-197,49,x+197,49,edge);line(x-6,44,x,52,gold,2);line(x,52,x+6,44,gold,2)
    nvgRestore(c)
    if mission or g.ending==0 then
        waypoint(g,w,h,goal,mission and (g.chapter==2 and 35 or 13) or 21,meters)
    end
    if g.ping>=0 then
        for _,b in ipairs(W.loot) do
            if b.node.enabled and g:distance(b)<g.ping+25 then
                local p=W.eye:WorldToScreenPoint(Vector3(b.x,4,b.z))
                if p.x>.04 and p.x<.96 and p.y>.12 and p.y<.82 then mark(p.x*w,p.y*h,6,gold) end
            end
        end
    end
    if T.active then sailing(g,w,h,mission);return end
    local hr=math.floor(A.tod)
    txt(mono,25,w-31,39,string.format("%02d:%02d",hr,math.floor((A.tod-hr)*60)),gold,right)
    txt(body,15,w-31,69,A.weather>.55 and "风暴  /  建议减速" or "东海    ·    旧岸区",A.weather>.55 and danger or bright,right)
    speedometer(g,87,h-84)
    txt(body,14,161,h-107,"推进  "..g.upgrade.." 级",bright)
    txt(body,14,161,h-81,"零件  "..g.parts,bright)
    txt(body,14,161,h-55,g.cool>0 and "声呐  "..math.ceil(g.cool).."s" or "声呐就绪",gold)
    reserves(g,w-190,h-78)
    local near=nil
    for i,b in ipairs(W.sites) do if g:distance(b)<32 then near=math.abs(g.speed)>9 and "空格   制动接入" or "E  接入   /   F  下潜" end end
    for _,b in ipairs(W.loot) do if b.node.enabled and g:distance(b)<19 then near="E   打捞物资" end end
    for _,b in ipairs(W.towns) do if g:distance(b)<42 then near="E   修复、补给与改装" end end
    if mission and g:distance(mission)<=mission.radius then
        near=math.abs(g.speed)>8 and "空格   制动靠泊" or ({"E   回应敲击","E   恢复供电","E   接上拖缆","穿过两盏蓝灯之间","E   送乔岚上岸"})[g.chapter]
        if g.chapter==4 then near="穿过两盏蓝灯之间" end
    end
    if near then plate(x-118,h*.59,236,40,ink,brass);txt(bold,17,x,h*.59+20,near,gold,mid) end
    notice(g,x,h-91)
    local keys="WASD  驾驶     Shift  加速     空格  制动     Q  扫描     E  交互     Tab  切换     M  航图     F1  摄影"
    if not g.showOnly then keys=keys.."     Esc  主界面" end
    local vg=c --[[@as NVGContextWrapper]]
    nvgFontBlur(vg,1.5);txt(body,13,x,h-30,keys,black,mid)
    nvgFontBlur(vg,0);txt(body,13,x,h-31,keys,bright,mid)
end
local function rhythm(x,y,heard,answered)
    for i,v in ipairs({-99,-42,15}) do
        local width=i==3 and 84 or 36
        rect(x+v,y,width,7,i<=answered and gold or i<=heard and sea or edge)
        if i<=answered then line(x+v,y+12,x+v+width,y+12,gold,1.5) end
    end
end
local function stationTitle(x,y)
    local title=loadImage("Radio/Station9.png")
    if title>0 then drawImage(title,x-16,y-98,393,174)
    else lettering(100,10,x+176,y-9,"九号台",deck.paper,mid) end
    lettering(18,8,x+181,y+96,"STATION 9",deck.mist,mid)
    for i=-1,1,2 do
        line(x+181+i*108,y+96,x+181+i*159,y+96,deck.rule)
        mark(x+181+i*164,y+96,3,deck.ice)
    end
end

-- Two short groups and one sustained group. The playhead tracks the real
-- log reading time or the current build stage, never a download estimate.
local function waveform(x,y,w,t,progress,small)
    local count=small and 31 or 112
    for i=0,count do
        local u=i/count
        local shape=math.max(0,1-math.abs(u-.19)*13,1-math.abs(u-.41)*13,1-math.abs(u-.72)*5.7)
        local noise=.5+.5*math.sin(29*i+.81*t)*math.cos(i*1.81-2*t)
        local height=1+(small and 10 or 24)*(.09+shape)*(.27+.8*noise)
        local col=u<=progress and deck.amber or deck.quiet
        rect(x+u*w-1,y-height,small and 1.65 or 2.3,height*2,col)
    end
    if small then return end
    local head=x+w*progress
    line(x,y+36,x+w,y+36,deck.rule)
    for i=0,40 do
        local px=x+i*w/40
        line(px,y+36,px,y+(i%5==0 and 44 or 40),deck.rule)
    end
    line(x,y+36,head,y+36,deck.amber,1.5)
    line(head,y-29,head,y+36,deck.light,1.4)
    glow(head,y+36,16,195);circle(head,y+36,3,deck.paper,true)
end
local phases={"校准天光","检查海燕号","读取旧岸航图","探测水下遗址","同步海况"}
local function connect(w,h,g,logbook)
    local now=Time:GetSystemTime()
    local t=now*.001
    local x=stationX()
    local y=(top+bottom)*.5
    local stage=g.stage
    wheelhouse(w,h,logbook and 151 or 93,t)
    local listen=g.awaitAnswer
    local progress,caption
    if logbook then
        local elapsed=g.logStart and ((now-g.logStart)&0xffffffff)*.001 or (g.mode=="station" and 0 or E.logDuration)
        progress=math.min(1,elapsed/E.logDuration)
        caption=listen and "点击接听九号台" or progress<1 and "正在接入九号台" or "正在同步通话"
        if listen then T.region("answer",w*.5,h*.5,w,h) end
        emblem(x+12,y-201,12,deck.ice)
        txt(mono,17,x+39,y-201,"PETREL    /    2189",deck.ice)
        lettering(50,6,x-3,y-143,"航行日志",deck.paper)
        line(x+249,y-150,x+249,y-125,deck.rule)
        lettering(19,2,x+273,y-136,"海燕号  ·  林澈",deck.mist)
        line(x,y-94,x+444,y-94,deck.hairline);rect(x,y-95,48,2,deck.ice)
        txt(body,26,x,y-43,"旧岸沉没那天，姐姐乔岚失踪了。",deck.paper)
        txt(body,26,x,y+4,"刚才，听音浮标传来了我俩的暗号。",deck.paper)
    else
        stationTitle(x,y-104)
        progress=stage and (stage-1)/#phases or 1
        caption=stage and phases[stage] or "正在接入九号台"
    end
    local width=logbook and 444 or 362
    local cy=y+(logbook and 95 or 70)
    waveform(x,cy,width,t,progress,false)
    local pulse=knockLight(t%3.1)
    glow(x+5,cy+80,16,115+125*pulse)
    circle(x+5,cy+80,4,deck.amber,true)
    txt(bold,19,x+24,cy+80,caption,deck.amber)
    if stage then
        txt(mono,18,x+width,cy+80,string.format("%02d / %02d",stage,#phases),deck.mist,right)
    else
        txt(mono,17,x+width-59,cy+80,"CH 09",deck.mist,right)
        signal(x+width-40,cy+80,deck.amber)
    end
end
-- The buoy and the harbour stay live behind the illustrated radio call.
local function illustratedCall(g,w,h)
    local p=g.panel
    if not p then return end
    local span=rightSide-leftSide
    local x=stationX()
    local cy=(top+bottom)*.5
    local ending=g.calls[g.episode].epilogue
    local lin=p.who==0
    local accent=lin and deck.ice or deck.amber
    local hero=leftSide+span*.72
    local size=math.min(h*.94,span*.625,820)
    local textWidth=math.min(520,hero-size*.39-x-24)
    rect(0,0,w,h,color(6,18,30,60))
    nvgBeginPath(c);nvgRect(c,0,0,w,h)
    nvgFillPaint(c,nvgLinearGradient(c,x,0,hero,0,color(4,16,25,218),color(4,16,25,0)));nvgFill(c)
    if p.image then
        local a=p.opacity
        nvgSave(c);nvgGlobalAlpha(c,a)
        local radius=size*.405
        backing(hero-size*.245,h-size*.77,size*.49,size*.58,190,131)
        arc(hero,h-size*.465,radius,2.83,5.85,accent,1.2)
        arc(hero,h-size*.465,radius-11,3.06,4.11,deck.rule,4)
        drawImage(loadImage(p.image),hero-size*.4,h-size+10*(1-a),size*.8,size)
        nvgRestore(c)
    end
    gradient(0,h-150,w,150,0,178)
    signal(x,cy-130,accent)
    txt(mono,18,x+58,cy-130,ending and "PETREL    /    073" or "CH 09    /    073",accent)
    txt(body,18,x+textWidth,cy-130,ending and "搜救名单" or "两短一长",deck.paper,right)
    line(x,cy-102,x+textWidth,cy-102,deck.rule)
    if p.row==0 then
        lettering(48,6,x-3,cy-37,"听音浮标",deck.paper)
        rhythm(x+105,cy+36,g.echoIndex,0)
    else
        lettering(56,6,x-3,cy-39,lin and "林澈" or "乔岚",deck.paper)
        txt(body,21,x+147,cy-29,(lin or ending) and "海燕号" or "九号台",accent)
        nvgFontFaceId(c,bold);nvgFontSize(c,32)
        local width=nvgTextBounds(c,0,0,p.line)
        txt(bold,math.min(32,32*textWidth/math.max(width,1)),x,cy+40,p.line,bright)
    end
    waveform(x,cy+125,textWidth,g.lineTime,g.lineTime/g.calls[g.episode].duration,false)
    if p.fade>0 then rect(0,0,w,h,color(0,0,0,255*p.fade)) end
end
local function story(g,w,h)
    local x=w*.5
    if g.mode=="dialogue" then
        if g.tuning then connect(w,h,g,true)
        else illustratedCall(g,w,h) end
        if not T.active and not g.master then
            T.region("skip",rightSide-85,top+41,136,58)
            keycap(rightSide-139,top+41,52,"空格",deck);txt(bold,16,rightSide-37,top+41,"跳过",deck.paper,right)
        end
    elseif g.mode=="seed" then
        gradient(0,0,w,h,48,252)
        signal(x-20,h*.4,gold);txt(mono,16,x,h*.46,"73    /    HOME PORT",gold,mid)
        lettering(32,2,x,h*.55,"乔岚带回的种子，种在哪里？",bright,mid)
        fork(x-190,h*.72,1,"留在橙帆浮港");fork(x+190,h*.72,2,"带上海燕号")
    else
        gradient(0,bottom-290,w,h-bottom+290,0,249)
        h=bottom-(T.active and 47 or 0)
        local knock=g.mode=="knock"
        plate(x-244,h-217,488,157,ink,brass)
        line(x-207,h-189,x-108,h-189,edge);line(x+108,h-189,x+207,h-189,edge)
        txt(mono,16,x,h-189,"0"..g.chapter.."   /   "..(knock and "HYDROPHONE" or "SYNCHRONISE"),gold,mid)
        local title=knock and "回敲两短一长" or g.syncCount==2 and "并网完成" or (T.active and "光标进青色区，点锁相    " or "光标进青色区，按 E 锁相    ")..g.syncCount.." / 2"
        txt(bold,23,x,h-147,g.wrong>0 and (knock and "再听一次" or "等指针对准") or title,g.wrong>0 and danger or bright,mid)
        if knock then
            rhythm(x,h-100,g.echoIndex,#g.answer)
            if T.knockProgress then
                rect(x-99,h-81,198,4,edge)
                rect(x-99,h-81,198*T.knockProgress,4,T.knockProgress==1 and gold or sea)
            end
        else
            rect(x-180,h-106,360,12,edge);rect(x-53,h-106,106,12,sea)
            for j=-10,10 do rect(x+j*18,h-92,1,j%5==0 and 9 or 4,gray) end
            local pointer=x-180+g.cursor*360
            rect(pointer-3,h-114,6,26,black);rect(pointer-1.5,h-114,3,26,g.window and gold or bright)
        end
        if T.active then
            button("cancel","离开",leftSide+108,bottom-65,139)
            if knock then
                button("one","短音",x-108,bottom-65,188,sea);button("two","长音",x+108,bottom-65,188,gold)
            else button("use","锁相",x,bottom-65,244,g.window and gold or sea) end
        else txt(body,17,x,h-32,knock and "空格短按   短音       长按 0.35 秒   长音       B   离开" or "E   确认        B   离开",bright,mid) end
    end
end
local function lens(p,w,h)
    local gallery=require("gallery")
    local row=gallery.subject(p)
    local matches=gallery.matches(p)
    local info=not matches and "待对比" or p.disabled[row[1]] and "关" or "开"
    gradient(0,0,w,top+166,222,0);gradient(0,bottom-158,w,h-bottom+158,0,227)
    local x,y=w/2,h/2
    for i=-1,1,2 do for j=-1,1,2 do
        local a,b=x+i*w*.32,y+j*h*.26
        line(a,b,a-24*i,b,brass,1.5);line(a,b,a,b-24*j,brass,1.5)
    end end
    signal(leftSide+35,top+34,gold)
    txt(mono,16,leftSide+90,top+34,string.format("LENS  %02d   /   %02d°",p.index,p.fov//1),gold)
    txt(bold,24,leftSide+35,top+72,p.name,bright)
    local time=string.format("%02d:%02d   /   ",p.tod//1,(p.tod*60)//1%60)..(p.rain>.7 and "雷雨" or p.rain>0 and "微雨" or "晴")..(p.still and "  暂停" or "")
    if not T.active then
        txt(body,16,w-36,34,time..(p.native and "   /   物理大气" or "   /   海上天穹"),bright,right)
        txt(bold,18,w-36,72,row[2].."    /    "..(not matches and "Shift+F3  切至对比" or info),gold,right)
        txt(body,15,x,h-74,"F1  返航     F2  下一项     F3  性能     Shift+F3  对比     F4  时刻     F5  天气     F6  机位     F7  天空     F8  暂停海况     F9  自动曝光  "..(p.auto and "开" or "关"),bright,mid)
        local guide=p.run and not p.still and "4  重新试航    F8  暂停后自由取景    Shift+F3  开关船浪    F5  变换海况    H  隐藏界面"
            or "WASD  移动    E/Q  升降    右键  环视    滚轮  变焦    1  船首    2  尾流    3  帆布    4  海上试航    U  海底    L  探照灯    H  隐藏"
        txt(body,15,x,h-36,guide,gray,mid)
        return
    end
    txt(body,19,leftSide+35,top+111,row[2].."  /  "..info,sea)
    txt(body,20,x,top+43,time,bright,mid)
    button("photo","返航",rightSide-92,top+118,116,sea);button("menu","设置",rightSide-222,top+118,116)
    helm();dial("rise","上升",rightSide-101,bottom-224,51,sea);dial("sink","下降",rightSide-101,bottom-99,51,sea)
    dial("fast","加速",rightSide-218,bottom-101,49,gold)
    button("preset","换机位",w/2-160,bottom-69,142);button("reef","海底巡游",w/2,bottom-69,150,sea)
    button("hide","隐藏",w/2+160,bottom-69,142)
end
local statsRows={
    {"frame","整帧"},{"main","CPU 主线程"},{"update","Lua 更新"},
    {"submit","渲染提交"},{"present","呈现 / 含等待"},{"gpu","GPU 整帧"},
    {"scene","场景绘制"},{"shadow","时域阴影"},{"lights","灯光"},
    {"water","水面与介质"},{"fog","体积雾"},{"HiZ","深度金字塔"},
    {"SSGI","间接光"},{"SSR","屏幕反射"},{"Bloom","泛光"},
}
local function stats(x,y)
    local values,history,cursor=Perf.snapshot()
    local function number(key,fmt)
        return values[key] and string.format(fmt or "%.2f",values[key]) or "--"
    end
    plate(x-14,y,220,478,ink,brass)
    txt(mono,25,x,y+23,number("fps","%.1f").." FPS",gold)
    txt(mono,14,x+192,y+23,"F3 / STAT",gray,right)
    for i=1,#history do
        local ms=history[(cursor+i-1)%#history+1]
        local height=math.min(ms,36)
        rect(x+(96-#history+i-1)*2,y+76-height,1.6,height,ms>17 and gold or sea)
    end
    rect(x,y+76-1000/60,192,1,gray)
    txt(mono,15,x,y+94,"DC "..number("dc","%.0f"),bright)
    txt(mono,15,x+192,y+94,values.prims and string.format("%.2fM prim",values.prims/1e6) or "-- prim",bright,right)
    rect(x,y+109,192,1,edge)
    for i,row in ipairs(statsRows) do
        local key=row[1]
        local cy=y+127+(i-1)*20+(i>=6 and 8 or 0)
        if i==6 then rect(x,cy-15,192,1,edge) end
        local accent=i==1 or i==6
        local col=accent and sea or i>6 and gray or bright
        txt(body,14,x+(i>6 and 10 or 0),cy,row[2],col)
        txt(mono,16,x+192,cy,number(key).." ms",accent and (values[key] or 0)>1000/60 and gold or col,right)
    end
    rect(x,y+429,192,1,edge)
    local csm=renderer:GetTemporalShadows() and A.sunLamp.temporalShadows and A.sunLamp.castShadows
    txt(mono,14,x,y+442,csm and "CSM ON" or "CSM OFF",gray)
    txt(body,13,x+192,y+442,"复用 "..number("reuse").." / 帧",gray,right)
    txt(mono,14,x,y+462,renderer:GetTemporalShadowStaticCache() and "CACHE ON" or "CACHE OFF",gray)
    txt(body,13,x+192,y+462,"复制 "..number("copies").." / 帧",gray,right)
end
local function menuIcon(i,x,y,col)
    if i==1 then
        circle(x,y,11,col);line(x,y,x,y-7,col,2);line(x,y,x+5,y+3,col,2)
    elseif i==2 then
        -- Folded paper boat on the instrument panel.
        line(x-15,y-3,x+15,y-3,col,1.8);line(x-15,y-4,x-8,y+9,col,1.8)
        line(x+15,y-4,x+8,y+9,col,1.8);line(x-8,y+9,x+8,y+9,col,1.8)
        line(x-8,y-3,x,y-13,col,1.8);line(x,y-13,x+8,y-3,col,1.8)
        line(x,y-12,x,y+6,col,1.4)
        line(x-14,y-3,x,y+6,col,1.5);line(x+14,y-3,x,y+6,col,1.5)
    elseif i==3 then
        for j=-2,2 do local d=11-4*math.abs(j);line(x+j*5,y-d,x+j*5,y+d,col,2.2) end
    else
        circle(x,y-6,5,col);arc(x,y+10,10,math.pi,2*math.pi,col,1.8);line(x-10,y+10,x+10,y+10,col,1.8)
    end
end
local function homeLight(x,y,w,s)
    local u=1-(1-s.stroke)^3
    local tip=x+w-12*(1-u)
    nvgBeginPath(c);nvgMoveTo(c,x+9,y-30);nvgLineTo(c,tip-17,y-30)
    nvgLineTo(c,tip,y);nvgLineTo(c,tip-17,y+30);nvgLineTo(c,x-3,y+30);nvgClosePath(c)
    nvgFillPaint(c,nvgLinearGradient(c,x,y-25,tip,y+24,deck.light,deck.amber))
    nvgFill(c)
    line(x+10,y-30,tip-17,y-30,deck.paper,1.6)
    line(x-3,y+30,tip-17,y+30,deck.amber)
    line(x+2,y-29,x-10,y+29,deck.amber,2.5)
    line(x+74,y-16,x+68,y+16,color(7,28,33,94))
    line(tip-10,y-29,tip+7,y,deck.amber,1.5);line(tip+7,y,tip-10,y+29,deck.amber,1.5)
    local a=tip-41+3*math.sin(3*s.time)
    for i=0,1 do
        local col=i==0 and color(7,28,33,119) or deck.deep
        line(a+i*8,y-6,a+6+i*8,y,col,2);line(a+6+i*8,y,a+i*8,y+6,col,2)
    end
    if u<1 then glow(x+12+(w-40)*u,y-29,17,160) end
end
local function receiver(x,y,s)
    local active=s.listening or s.preview
    local col=active and deck.amber or deck.ice
    T.region("listen",x+132,y,303,73)
    local cx=x+22
    local progress=s.preview and s.preview/s.previewLength
    circle(cx,y,22,deck.key,true);circle(cx,y,22,col)
    arc(cx,y,26,-1.57,-1.57+6.28*(progress or .27),col,2)
    if s.preview then
        for i=-1,1 do
            local d=3+6*math.abs(math.sin(s.preview*11+i))
            rect(cx+i*5-1,y-d,2,2*d,col)
        end
    else
        nvgBeginPath(c);nvgMoveTo(c,cx-4,y-8);nvgLineTo(c,cx+8,y);nvgLineTo(c,cx-4,y+8)
        nvgClosePath(c);nvgFillColor(c,col);nvgFill(c)
    end
    txt(mono,15,x+62,y-12,"CH 09",col)
    waveform(x+124,y-12,81,s.time,progress or -1,true)
    txt(body,17,x+61,y+12,s.preview and "两短，一长" or "收听暗号",active and deck.amber or deck.paper)
    if not T.active then keycap(x+173,y+12,31,"R",deck) end
end
local function selector(x,y,width,progress)
    -- Animate the light, not the labels or hit regions.
    local endX=x+width*(1-.82*(1-progress)^2)
    nvgBeginPath(c);nvgMoveTo(c,x+9,y-27);nvgLineTo(c,endX,y-27)
    nvgLineTo(c,endX-18,y+27);nvgLineTo(c,x-9,y+27);nvgClosePath(c)
    nvgFillPaint(c,nvgLinearGradient(c,x+57,y,endX,y,color(112,62,35,234),color(81,44,36,43)));nvgFill(c)
    nvgBeginPath(c);nvgMoveTo(c,x+9,y-27);nvgLineTo(c,x+72,y-27)
    nvgLineTo(c,x+54,y+27);nvgLineTo(c,x-9,y+27);nvgClosePath(c)
    nvgFillPaint(c,nvgLinearGradient(c,x,y-27,x+58,y+27,bright,gold));nvgFill(c)
    line(x+10,y-27,x-8,y+27,bright,2);line(x+3,y-26,x-14,y+25,gold,2)
    line(x+11,y-27,endX,y-27,brass);line(x-7,y+27,endX-18,y+27,brass)
    mark(endX-5,y,6,gold);circle(endX-5,y,2,bright,true)
end
local function station(g,w,h)
    local s=g.station
    if s.launch then connect(w,h,g,s.launch=="fresh" or s.launch=="opening");return end
    local home,art,radio=s.page=="home",s.page=="art",s.page=="radio"
    local span=rightSide-leftSide
    local x=stationX()
    local y=(top+bottom)/2-360
    local hero=rightSide-span*.29
    wheelhouse(w,h,home and 62 or 160,Time:GetSystemTime()*.001,home and s or nil)
    local speech
    if radio or art then
        local call=g.calls[s.focus]
        speech=art and s.art[s.focus] or (s.elapsed<call.at and call.lead or call.tail)
        local size=math.min(h*.94,span*.66)
        rect(0,0,w,h,color(13,14,31,76))
        arc(hero,h*.53,size*.43,2.7,5.97,brass,1)
        arc(hero,h*.53,size*.416,3.3,4.6,edge,4)
        drawImage(loadImage(speech.image),hero-size*.4,h-size,size*.8,size)
        gradient(0,h-200,w,200,0,242)
    end
    if not home and s.page~="confirm" then
        local bx,by=rightSide-106,top+57
        T.region("back",bx,by,160,68)
        plate(bx-76,by-23,152,46,ink,brass)
        local tip=bx-(radio and 57 or 35)
        line(tip,by,tip+8,by-8,gold,2);line(tip,by,tip+8,by+8,gold,2)
        txt(body,19,bx+12,by,radio and "结束回看" or "返回",bright,mid)
    end
    if radio then
        local call=g.calls[s.focus]
        local accent=speech.who==0 and sea or gold
        signal(x,y+215,accent);txt(mono,17,x+56,y+215,"CH 09    /    0"..s.focus,accent)
        lettering(53,5,x-3,y+289,speech.who==0 and "林澈" or "乔岚",bright)
        txt(body,28,x,y+370,speech.text,bright)
        local playhead=s.elapsed/call.duration
        for j=0,78 do
            local d=3+math.abs(math.sin(.71*j)*math.cos(.27*j))*13
            rect(x+j*5,y+450-d,2,2*d,j/78<=playhead and accent or edge)
        end
        line(x+390*playhead,y+429,x+390*playhead,y+471,bright,2)
        return
    end
    local start,step=349,76
    if home then
        -- Rise from the boot position. The controls stay in their final hit boxes.
        local rise=1-(1-math.min(1,s.time/.38))^3
        stationTitle(x,y+256-(s.loaded and 124 or 99)*rise)
        nvgSave(c);nvgGlobalAlpha(c,math.min(1,s.time/.29))
        if s.loaded then start=292;step=68
        elseif s.exists then txt(bold,17,x+54,y+290,s.progress,danger) end
    elseif s.page=="confirm" then
        start=409
        rect(0,0,w,h,color(14,13,30,72))
        signal(x,y+172,danger);txt(mono,17,x+53,y+172,"NEW VOYAGE",danger)
        lettering(48,5,x-3,y+243,"重新启航？",bright)
        txt(body,21,x,y+310,"新游戏会覆盖当前存档，无法撤销。",gray)
    else
        start=art and 225 or 269;step=art and 65 or 71
        signal(x,y+83,gold);txt(mono,17,x+55,y+83,art and "CREW  /  PETREL" or "ARCHIVE  /  09",gold)
        lettering(47,6,x-3,y+141,art and "立绘鉴赏" or "重温剧情",bright)
        if art then
            txt(bold,24,hero,bottom-101,speech.text,bright,mid)
        else
            txt(body,17,x,y+200,"回看不会改变航程进度",gray)
        end
    end
    local replay=s.page=="story"
    local width=home and 350 or replay and 384 or 316
    local cy=y+start
    for i=s.first,#s.rows do
        local label=home and i==2 and not s.exists and "开始游戏" or s.rows[i]
        local extra=home and i==1 and 31 or 0
        local selected=s.focus==i
        T.region("row"..i,x+width/2,cy+extra/2,width+24,step+extra-2)
        if selected then
            if home then homeLight(x,cy,width,s) else selector(x,cy,width,s.stroke) end
        end
        local icon=home and (selected and deck.deep or deck.ice) or (selected and black or gold)
        if home then menuIcon(i,x+39,cy,icon)
        else txt(mono,18,x+32,cy,"0"..i,icon,mid) end
        if not selected then
            if home then
                line(x+73,cy-12,x+69,cy+12,deck.rule)
                line(x+14,cy+30,x+width-17,cy+30,deck.hairline)
            else line(x+61,cy-10,x+61,cy+10,brass) end
        end
        local size,spacing=home and 28 or 24,home and 7 or 2
        local tx=x+(home and 98 or 81)
        if not (home and selected) then lettering(size,spacing,tx,cy+2,label,black) end
        lettering(size,spacing,tx,cy,label,home and (selected and deck.deep or deck.paper) or bright)
        if replay then txt(body,16,x+334,cy,i==1 and "开场" or i==5 and "影片 · 闪光" or "通话",bright,right) end
        if extra>0 then txt(body,16,x+98,cy+46,s.progress,deck.mist) end
        cy=cy+step+extra
    end
    local fy=bottom-55
    if home then receiver(x,fy,s)
    else
        signal(x,fy,gold);lettering(16,3,x+55,fy,"东海旧岸",bright)
        line(x+150,fy-7,x+150,fy+7,brass);txt(mono,18,x+167,fy,"2189",gold)
    end
    if not T.active then
        local bx=rightSide-271
        keycap(bx,fy,46,nil,deck);txt(body,16,bx+56,fy,art and "切换" or "选择",deck.mist)
        keycap(bx+115,fy,56,art and "Esc" or "Enter",deck);txt(body,16,bx+182,fy,art and "返回" or "确认",deck.mist)
    end
    if home then nvgRestore(c) end
end
function U.draw(g)
    if not c then return end
    local w,h=graphics.width,graphics.height
    if w<2 or h<2 then return end
    local insets=T.active and GetSafeAreaInsets(false)
    local l,r=insets and insets.min.x or 0,insets and insets.max.x or 0
    local t,b=insets and insets.min.y or 0,insets and insets.max.y or 0
    local k=math.min((w-2*math.max(l,r))/1130,(h-t-b)/720)
    if k<=0 then return end
    leftSide,rightSide,top,bottom=l/k,(w-r)/k,t/k,(h-b)/k
    T.layout(g,k)
    if g.hide and not Perf.enabled then return end
    local dpr=graphics:GetDPR()
    nvgBeginFrame(c,w/dpr,h/dpr,dpr);nvgSave(c);nvgScale(c,k/dpr,k/dpr)
    if g.hide then -- F3 is independent of the regular HUD.
    elseif g.mode=="boot" then connect(w/k,h/k,g,false)
    elseif g.mode=="station" then station(g,w/k,h/k)
    elseif T.menu then menu(g,w/k,h/k)
    elseif g.mode=="photo" then lens(g.photo,w/k,h/k)
    elseif g.mode=="film" then movie(g,w/k,h/k)
    elseif g.mode=="epilogue" then
        local x=w/k*.5
        gradient(0,bottom-245,w/k,h/k-bottom+245,0,221)
        signal(x-20,bottom-154,gold);txt(body,17,x,bottom-120,"一年后",gold,mid)
        lettering(31,5,x,bottom-73,g.seed==1 and "第一座岛" or "会航行的森林",bright,mid)
    elseif g.mode=="dialogue" or g.mode=="sync" or g.mode=="knock" or g.mode=="seed" then story(g,w/k,h/k)
    elseif g.mode=="map" then map(g,w/k,h/k)
    elseif g.mode=="dive" then dive(g,w/k,h/k)
    elseif g.mode=="play" then hud(g,w/k,h/k)
    else choice(g,w/k,h/k) end
    if not g.hide and T.active and not g.master and (g.mode=="film" or g.mode=="dialogue" or g.mode=="epilogue") then
        button("skip","跳过",rightSide-102,top+110,132,bright)
    end
    if Perf.enabled then stats(rightSide-230,top+(g.mode=="dive" and 126 or 96)) end
    nvgRestore(c);nvgEndFrame(c)
end
return U
