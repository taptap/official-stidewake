local W=require("archipelago")
local A=require("atmosphere")
local E=require("echo")
local T=require("touch")
local Perf=require("perf")
local U={}
---@type NVGContextWrapper|nil, integer, integer, integer
local c,bold,body,mono
---@type table<string,integer>
local portraits={}
local function color(r,g,b,a) return nvgRGBA(r,g,b,math.floor(math.max(0,math.min(a or 255,255)))) end
local bright=color(249,245,226);local sea=color(103,242,232);local gold=color(255,149,59);local gray=color(157,191,195)
local ink=color(5,12,17,207);local edge=color(177,227,226,68);local black=color(2,6,9)
local mid,right=NVG_ALIGN_CENTER,NVG_ALIGN_RIGHT
local function txt(f,s,x,y,str,col,a)
    nvgFontFaceId(c,f);nvgFontSize(c,s);nvgTextAlign(c,(a or NVG_ALIGN_LEFT)|NVG_ALIGN_MIDDLE)
    nvgFillColor(c,col or bright);nvgText(c,x,y,str,nil)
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
    nvgBeginPath(c);nvgRect(c,x,y,w,h);nvgFillPaint(c,nvgLinearGradient(c,x,y,x,y+h,color(2,9,16,k),color(2,9,16,l)));nvgFill(c)
end
local function backing(x,y,w,h,feather,alpha)
    local vg=c --[[@as NVGContextWrapper]]
    local pad=feather*.5+1
    nvgBeginPath(vg);nvgRect(vg,x-pad,y-pad,w+2*pad,h+2*pad)
    nvgFillPaint(vg,nvgBoxGradient(vg,x,y,w,h,h*.45,feather,color(2,9,16,alpha),color(2,9,16,0)))
    nvgFill(vg)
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
    return c
end
function U.close()
    if not c then return end
    for _,image in pairs(portraits) do if image>0 then nvgDeleteImage(c,image) end end
    portraits={};nvgDelete(c);c=nil
end
---@type number, number, number, number
local leftSide,rightSide,bottom,top
local function button(key,label,x,y,w,accent,h)
    h=h or 68
    local on=T.down(key)
    local stroke=accent or color(176,222,220,155)
    T.region(key,x,y,w,h)
    nvgBeginPath(c);nvgRoundedRect(c,x-w/2,y-h/2,w,h,14)
    nvgFillColor(c,on and stroke or ink);nvgFill(c)
    nvgStrokeWidth(c,on and 3 or 1.6);nvgStrokeColor(c,stroke);nvgStroke(c)
    txt(bold,23,x,y,label,on and black or accent or bright,mid)
    if on and (key=="home" or key=="reset") then
        rect(x-w*.43,y+h*.34,w*.86*T.hold/(key=="home" and 1 or 2),4,black)
    end
end
local function dial(key,label,x,y,r,accent)
    local on=T.down(key)
    local stroke=accent or color(212,241,236,198)
    T.region(key,x,y,r*2+8,r*2+8)
    circle(x,y,r,on and stroke or color(2,18,26,176),true)
    circle(x,y,r,stroke);circle(x,y,r-5,edge)
    txt(bold,r>52 and 25 or 22,x,y,label,on and black or accent or bright,mid)
end
local function helm()
    local x,y=leftSide+141,bottom-144
    T.region("helm",x,y,260,260)
    circle(x,y,105,color(2,17,24,104),true);circle(x,y,105,edge);circle(x,y,71,edge)
    for i=0,3 do
        local a=i*math.pi/2;local u,v=math.sin(a),-math.cos(a)
        for j=-1,1,2 do line(x+92*u,y+92*v,x+82*u+v*j*10,y+82*v-u*j*10,i==0 and sea or bright,3) end
    end
    local u,v=T.stick();x,y=x+u*76,y+v*76
    circle(x,y,44,color(7,32,39,216),true);circle(x,y,44,sea);circle(x,y,39,edge)
    emblem(x,y,19,T.down("helm") and sea or bright)
end
local function menu(g,w,h)
    local x,y=w/2,h/2
    local photo=g.mode=="photo"
    local items
    if photo then
        local p=g.photo
        items={{"setting","下一项"},{"toggle","开关对比"},{"hour","时刻"},{"weather","天气"},
            {"native","切换天空"},{"still",p.still and "继续海况" or "暂停海况"},{"auto",p.auto and "固定曝光" or "自动曝光"}}
        if p.proxy.submerged then items[8]={"lamp",p.proxy.dive.dark and "开灯" or "关灯"} end
    else
        items={{"story",E.target(g) and "切回主线" or g.seed>0 and "回看尾声" or "第七十三声"},{"photo","摄影模式"},
            {"cycle","切换信标"},{"replay","重播序章"},{"hide","隐藏界面"},{"home","长按拖回起点"}}
        if g.lastTalk>0 then items[#items+1]={"repeatTalk","回看通话"} end
        if g.ending>0 then items[#items+1]={"reset","长按重新启航"} end
    end
    rect(0,0,w,h,color(1,10,15,158));rect(x-308,y-257,616,514,ink);rect(x-308,y-257,616,3,sea)
    txt(bold,29,x-268,y-201,photo and "摄影设置" or "航行菜单",bright)
    button("menu","返回",x+202,y-201,124,sea,60)
    for i,item in ipairs(items) do
        button(item[1],item[2],x+(i%2==1 and -139 or 139),y-109+math.floor((i-1)/2)*83,256,(item[1]=="reset" or item[1]=="home") and gold or nil)
    end
    if not photo and not g.showOnly then
        button("station","保存并返回主界面",x,y+211,534,sea,60)
    else
        txt(body,18,x,y+211,photo and "拖动环视   /   双指变焦   /   轻触画面恢复界面" or "拖回起点消耗 1 个零件   /   隐藏界面后轻触恢复",gray,mid)
    end
end
local function portraitImage(path)
    local image=portraits[path]
    if not image then
        image=nvgCreateImage(c,path,0)
        portraits[path]=image
    end
    return image
end
local function drawPortrait(image,x,y,w,h)
    if image<=0 then return end
    nvgBeginPath(c);nvgRect(c,x,y,w,h)
    nvgFillPaint(c,nvgImagePattern(c,x,y,w,h,0,image,1));nvgFill(c)
end
---@param speech TideRadioLine
local function transmission(g,x,speech)
    local vg=c --[[@as NVGContextWrapper]]
    local image=portraitImage(speech.image)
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
        drawPortrait(image,left,py,w,h)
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
    backing(-50,-96,span+96,136,110,228)
    txt(bold,27,0,-61,lin and "林澈" or "乔岚",accent)
    rect(73,-62,6,3,accent);rect(84,-62,6,3,accent);rect(95,-62,18,3,accent)
    txt(mono,17,126,-60,"CH 09",gray)
    nvgBeginPath(vg);nvgRect(vg,0,-36,span,1.5)
    nvgFillPaint(vg,nvgLinearGradient(vg,0,0,span,0,accent,color(150,213,215,0)));nvgFill(vg)
    txt(bold,size,0,2,speech.text,black)
    txt(bold,size,0,0,speech.text,bright)
    nvgRestore(vg)
end
local function notice(g,x,y,hint)
    local msg=hint or (g.msgTime>0 and g.msg)
    local extra
    if g.rxTime>0 and type(g.rx)=="table" then
        transmission(g,x,g.rx)
        y=top+115
    elseif g.rxTime>0 then
        extra=msg;msg=g.rx
    end
    if not msg then return end
    -- Keep the subtitle in place and grow toward the centre of the screen.
    local width,height,size=506,44,16
    if T.active then width,height,size=548,48,20 end
    local offset=extra and size+8 or 0
    local start=y-height/2-(T.active and 0 or offset)
    rect(x-width/2,start,width,height+offset,ink)
    rect(x-width/2,start,T.active and 4 or 3,height+offset,gold)
    txt(body,size,x,y,msg,bright,mid)
    if extra then txt(body,size-1,x,y+(T.active and offset or -offset),extra,sea,mid) end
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
    button("map","航图",r-211,top+121,114,sea);button("menu","菜单",r-82,top+121,114)
    dial("brake","制动",r-219,b-90,49)
    dial("fast","加速",r-99,b-106,61,gold)
    dial("scan",g.cool>0 and math.ceil(g.cool).."s" or "声呐",r-218,b-206,48,g.cool==0 and sea or gray)
    dial("use",action or "交互",r-99,b-232,50,action and gold or sea)
    if canDive then button("dive","潜航",r-101,b-340,112,sea) end
    local hr=math.floor(A.tod)
    txt(mono,24,r-31,top+187,string.format("%02d:%02d",hr,math.floor((A.tod-hr)*60)),bright,right)
    txt(body,19,r-117,top+187,A.weather>.55 and "风暴 · 减速" or "东海 · 旧岸区",A.weather>.55 and gold or bright,right)
    txt(mono,38,leftSide+69,b-292,string.format("%03d",math.floor(math.abs(g.speed)*3.6)),bright)
    txt(mono,18,leftSide+147,b-285,"KM/H",sea)
    txt(body,18,x,b-80,"推进 "..g.upgrade.." 级     /     零件 "..g.parts,bright,mid)
    for i,v in ipairs({g.hull,g.water,g.charge}) do
        local a=x+(i-2)*156
        txt(body,19,a-66,b-42,({"船体","淡水","电量"})[i],bright)
        rect(a-18,b-45,78,6,edge);rect(a-18,b-45,math.max(0,v)*.78,6,v<24 and gold or sea)
    end
    notice(g,x,top+115,hint)
end
local function movie(g,w,h)
    local t=g.movie;local bar=math.max(38,(h-w/2.39)/2)
    rect(0,0,w,bar,black);rect(0,h-bar,w,bar,black)
    if g.cut==7 then
        rect(0,0,w,h,color(0,8,12,116))
        local x,y=w/2,h*.46
        emblem(x,y-89,21,gold)
        txt(bold,60,x,y,"九 号 台",bright,mid)
        txt(mono,22,x,y+64,"S T A T I O N   9",bright,mid)
        line(x-32,y+105,x+32,y+105,gold,2)
    elseif g.cut and t%6>.4 and t%6<5.55 then
        txt(body,18,w/2,h-bar*.54,g.sub,bright,mid)
        if g.cut==1 then
            txt(mono,14,46,bar+54,"31° 14' N    /    121° 29' E",bright)
            rect(46,bar+71,28,2,gold)
            txt(bold,23,45,bar+103,"东海旧岸    2189 年",bright)
        end
    end
    if not g.master and not T.active then txt(body,12,w-30,bar*.5,"空格  跳过",gray,right) end
    if g.fade>0 then rect(0,0,w,h,color(0,0,0,g.fade*255)) end
end
local function map(g,w,h)
    rect(0,0,w,h,color(3,15,22,236))
    local x,y=w*.37,h*.51
    local k=math.min(w*.00045,h*.00078)
    for j=-6,6 do
        line(x+j*100*k,y-600*k,x+j*100*k,y+600*k,edge)
        line(x-600*k,y+j*100*k,x+600*k,y+j*100*k,edge)
    end
    local function xy(b) return x+b.x*k,y-(b.z-360)*k end
    for _,b in ipairs(W.blocks) do
        local a,d=xy(b)
        if b.r>0 and math.abs(b.x)<640 and math.abs(b.z-360)<640 then circle(a,d,math.max(2,b.r*k),color(61,90,98),true) end
    end
    for _,b in ipairs(W.loot) do if b.node.enabled then local a,d=xy(b);mark(a,d,3,gold) end end
    for _,b in ipairs(W.towns) do local a,d=xy(b);rect(a-4,d-4,8,8,gold) end
    local px,py=xy(g)
    local mission=E.target(g)
    local dx,dy=xy(mission or g.goal)
    if g.ending==0 or mission then line(px,py,dx,dy,sea) end
    if mission then
        mark(dx,dy,15,gold)
        txt(body,15,dx+18,dy-21,mission.name.."   "..math.floor(g:distance(mission)).." m",gold)
    end
    for i,b in ipairs(W.sites) do
        local a,d=xy(b);local col=b.done and gray or sea
        circle(a,d,12,black,true);circle(a,d,12,col)
        txt(mono,16,a,d,tostring(i),col,mid)
        if T.active and i<=3 and not b.done then T.region(({"one","two","third"})[i],a,d,70,70) end
    end
    circle(px,py,5,bright,true);circle(px,py,9,bright)
    line(px,py,px+math.sin(math.rad(g.yaw))*22,py-math.cos(math.rad(g.yaw))*22,bright,2)
    local a=T.active and rightSide-329 or w*.715
    txt(mono,15,a,87,"EAST SEA  /  SECTOR 09",gold)
    txt(bold,35,a,132,"旧岸航图",bright)
    txt(body,14,a,179,"北向上    /    每格 100 米",gray)
    if T.active then
        for i,b in ipairs(W.sites) do
            local info=(b.done or i==4 and g.ending>0) and "已连通" or i==4 and g.count<3 and "锁定" or math.floor(g:distance(b)).." m"
            local y=247+(i-1)*79
            if i<=3 and not b.done then button(({"one","two","third"})[i],b.name.."    "..info,a+139,y,278,sea)
            else txt(body,22,a+139,y,b.name.."    "..info,gray,mid) end
        end
        txt(body,18,a+139,548,"方块  浮港    /    菱形  漂流物资",gold,mid)
        button("map","返回驾驶",a+139,bottom-83,278,bright)
        return
    end
    for i,b in ipairs(W.sites) do
        local z=216+i*43
        txt(mono,17,a,z,"0"..i,sea)
        txt(bold,17,a+42,z,b.name,b.done and gray or bright)
        txt(body,13,a+156,z,(b.done or (i==4 and g.ending>0)) and "已连通" or (i==4 and g.count<3 and "锁定" or math.floor(g:distance(b)).." m"),gray)
    end
    rect(a,431,9,9,gold);txt(body,15,a+24,436,"浮港  /  补给与改装",bright)
    mark(a+5,470,5,gold);txt(body,15,a+24,470,"漂流物资",bright)
    txt(body,15,a,521,"J  驾驶时切换故事航线",gold)
    txt(body,15,a,550,"1 – 3  选择主线信标",sea)
    txt(body,15,a,584,"M  返回驾驶",bright)
    txt(body,13,a,629,"退格  拖回起点，消耗 1 个零件",gray)
end
local function choice(g,w,h)
    if g.mode=="choice" then rect(0,0,w,h,color(1,10,16,187)) else gradient(0,h*.48,w,h*.52,0,241) end
    local x=w/2;local y=g.mode=="ending" and (T.active and bottom*.67 or h*.72) or h*.39
    txt(mono,16,x,y-88,"ARK  /  09       +       FINAL UPLINK",gold,mid)
    txt(bold,37,x,y-27,g.mode=="choice" and "只剩一次传输" or (g.ending==1 and "万家灯火" or "第一次呼吸"),bright,mid)
    if g.mode=="choice" then
        txt(body,18,x,y+22,g.rx,bright,mid)
        txt(body,17,x,y+57,"七十二个孩子在水下等我们。",bright,mid)
        for i=-1,1,2 do
            local a=x+i*183;rect(a-167,y+100,334,96,ink);rect(a-167,y+100,334,2,i<0 and sea or gold)
            if T.active then T.region(i<0 and "one" or "two",a,y+148,334,96) end
            txt(bold,20,a,y+130,i<0 and "1   公开航道" or "2   紧急浮升",bright,mid)
            txt(body,15,a,y+165,i<0 and "召集所有船只，保留水下医院" or "抛弃医院，立刻送育儿舱上浮",gray,mid)
        end
    else
        txt(body,20,x,y+42,g.rx or "",bright,mid)
        if T.active then button("skip","继续自由航行",x,bottom-72,260,sea)
        else txt(body,16,x,y+152,"空格   继续自由航行",sea,mid) end
    end
end
local function dive(g,w,h)
    local q=g.dive
    gradient(0,0,w,142,200,0);gradient(0,h-145,w,145,0,207)
    local x,y=w*.5,h*.5
    nvgSave(c);nvgTranslate(c,leftSide,top)
    txt(mono,17,38,41,"R O V   /   0"..q.index,sea)
    txt(bold,23,36,79,W.sites[q.index].name.."   ·   水下救生舱",bright)
    nvgRestore(c);nvgSave(c);nvgTranslate(c,T.active and x-w+112 or 0,top)
    txt(mono,26,w-39,41,string.format("-%04.1f M", -q.y),bright,right)
    txt(body,16,w-39,76,"潜航电量   "..math.ceil(q.life).." s",q.life<20 and gold or sea,right)
    txt(body,16,w-39,102,string.format("%04.1f m/s   /   ",q.speed or 0)..(q.dark and "灯灭" or "灯亮"),sea,right)
    nvgRestore(c)
    for i=-6,6 do line(48,y+i*21,i%3==0 and 74 or 60,y+i*21,gray) end
    local p=W.eye:WorldToScreenPoint(Vector3(W.sites[q.index].x,-23,W.sites[q.index].z))
    if p.x>.06 and p.x<.94 and p.y>.14 and p.y<.82 then
        mark(p.x*w,p.y*h,10,sea)
        txt(mono,16,p.x*w,p.y*h+27,math.ceil(q.range).." M",bright,mid)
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
    mark(bearing,top+64,6,sea)
    -- Keep one readout beside the bearing when the target leaves the view.
    local x,y=bearing+(dd>0 and -58 or 58),top+65
    if math.abs(dd)<40 and math.abs(g.orbit)<15 then
        local p=W.eye:WorldToScreenPoint(Vector3(goal.x,height,goal.z))
        local px,py=p.x*w,p.y*h
        if p.x>.05 and p.x<.95 and p.y>.14 and p.y<.83 then
            mark(px,py,10,ink);mark(px,py,7,sea)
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
    nvgBeginPath(c);nvgRoundedRect(c,x-half,y-15,half*2,30,5)
    nvgFillColor(c,ink);nvgFill(c)
    txt(mono,size,x,y,meters,sea,mid)
end
local function hud(g,w,h)
    local x=w*.5
    local mission=E.target(g)
    local goal=mission or g.goal
    local task=mission and ({"去听音浮标回敲","启动潮汐发电机","拖带黄色救生艇","穿过两盏蓝灯之间","送乔岚回橙帆浮港"})[g.chapter] or "前往"..goal.name
    local meters=math.floor(g:distance(goal)).." m"
    local destination=task.."    "..meters
    -- Leave the horizon and wake clear between the instruments.
    backing(x-203,top-30,406,82,106,95)
    if T.active then
        backing(leftSide-42,top-35,336,146,145,109)
        backing(rightSide-256,top+149,280,66,105,125)
        backing(leftSide+45,bottom-321,174,60,108,138)
        backing(x-232,bottom-95,464,100,110,131)
        emblem(leftSide+49,top+51,18,gold)
        txt(bold,26,leftSide+82,top+48,mission and E.title(g) or g.ending>0 and "自由航行" or "海面以下  ·  "..g.count.." / 3",bright)
        txt(bold,20,leftSide+33,top+94,not mission and g.ending>0 and "救援完成" or destination,sea)
    else
        backing(-42,-42,270,197,148,125)
        backing(w-161,-28,202,110,116,102)
        backing(-33,h-108,250,130,120,127)
        backing(w-249,h-121,280,148,112,131)
        backing(x-280,h-43,560,24,34,86)
        emblem(43,47,15,gold)
        txt(bold,21,70,42,mission and E.title(g) or g.ending>0 and "余潮  /  自由航行" or "海面以下",bright)
        txt(mono,13,70,68,mission and "73   /   AFTER THE TIDE" or "09    /    PETREL     +     0"..g.count.." / 03",sea)
        txt(body,14,29,102,not mission and g.ending>0 and "救援完成  /  长按 N 两秒重开" or destination,bright)
        txt(body,13,29,129,mission and "J   切回主线     K   回看对话" or (g.seed>0 and "J   回看尾声" or "J   第七十三声")..(g.lastTalk>0 and "      K   回看对话" or ""),gold)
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
    rect(x-1,42,2,14,gold)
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
    txt(mono,20,w-31,39,string.format("%02d:%02d",hr,math.floor((A.tod-hr)*60)),bright,right)
    txt(body,14,w-31,67,A.weather>.55 and "风暴  /  建议减速" or "东海    ·    旧岸区",A.weather>.55 and gold or bright,right)
    txt(mono,39,32,h-84,string.format("%03d",math.floor(math.abs(g.speed)*3.6)),bright)
    txt(mono,14,111,h-73,"KM/H",sea)
    txt(body,13,32,h-43,"推进 "..g.upgrade.." 级     零件 "..g.parts.."     "..(g.cool>0 and "声呐 "..math.ceil(g.cool).."s" or "声呐就绪"),bright)
    for i,v in ipairs({g.hull,g.water,g.charge}) do
        local y=h-128+i*28
        txt(body,13,w-230,y,({"船体","淡水","电量"})[i],bright)
        rect(w-185,y-2,118,4,edge);rect(w-185,y-2,math.max(0,v)*1.18,4,v<24 and gold or sea)
        txt(mono,14,w-26,y,tostring(math.ceil(v)),bright,right)
    end
    local near=nil
    for i,b in ipairs(W.sites) do if g:distance(b)<32 then near=math.abs(g.speed)>9 and "空格   制动接入" or "E  接入   /   F  下潜" end end
    for _,b in ipairs(W.loot) do if b.node.enabled and g:distance(b)<19 then near="E   打捞物资" end end
    for _,b in ipairs(W.towns) do if g:distance(b)<42 then near="E   修复、补给与改装" end end
    if mission and g:distance(mission)<=mission.radius then
        near=math.abs(g.speed)>8 and "空格   制动靠泊" or ({"E   回应敲击","E   恢复供电","E   接上拖缆","穿过两盏蓝灯之间","E   送乔岚上岸"})[g.chapter]
        if g.chapter==4 then near="穿过两盏蓝灯之间" end
    end
    if near then rect(x-118,h*.63,236,37,ink);txt(bold,16,x,h*.63+18,near,sea,mid) end
    notice(g,x,h-91)
    local keys="WASD  驾驶     Shift  加速     空格  制动     Q  扫描     E  交互     Tab  切换     M  航图     F1  摄影"
    if not g.showOnly then keys=keys.."     Esc  主界面" end
    local vg=c --[[@as NVGContextWrapper]]
    nvgFontBlur(vg,1.5);txt(body,13,x,h-30,keys,black,mid)
    nvgFontBlur(vg,0);txt(body,13,x,h-31,keys,bright,mid)
end
local function rhythm(x,y,heard,answered)
    for i,v in ipairs({-84,-27,54}) do
        rect(x+v-(i==3 and 44 or 15),y,i==3 and 88 or 30,7,i<=answered and gold or i<=heard and sea or gray)
    end
end
local function story(g,w,h)
    local x=w*.5
    if g.mode=="dialogue" then
        if g.opening or g.tuning then
            if g.opening and g.opening.started then
                g.opening:draw(c,w,h)
            else
                rect(0,0,w,h,black)
                local y=h*.5
                emblem(x,y-55,24,sea)
                line(x-98,y-55,x-46,y-55,edge);line(x+46,y-55,x+98,y-55,edge)
                -- Queue even a tap that begins and ends between two updates.
                if g.awaitAnswer then T.region("answer",x,y,w,h) end
                txt(bold,23,x,y+5,g.awaitAnswer and "点击接听九号台" or "正在接入九号台",bright,mid)
                rhythm(x,y+53,g.opening and g.opening.warmup//4 or g.tuning//4,0)
            end
            if not T.active and not g.master then
                txt(body,15,w-36,41,"空格    跳过",black,right)
                txt(body,15,w-36,40,"空格    跳过",bright,right)
            end
            return
        end
        local p=g.panel
        if not p then rect(0,0,w,h,black);return end
        local b=math.max(54,(h-w/2.33)/2)
        rect(0,0,w,b,black);rect(0,h-b,w,b,black)
        local call=g.calls[g.episode]
        if call.epilogue then
            txt(bold,16,38,b*.5,"搜救名单     /     073     乔岚",gold)
        else
            txt(mono,14,38,b*.5,"73    /    "..string.format("%02d",math.min(3,g.episode)).."       +       CH 09",gold)
        end
        if not g.master and not T.active then txt(body,13,w-34,b*.5,"空格    跳过",gray,right) end
        local z=h-b*.5
        txt(bold,16,38,z,p.speaker,sea)
        for i=1,9 do local d=3+p.level*(6+5*math.sin(g.lineTime*17+i*2));rect(209+i*4,z-d,1.94,2*d,sea) end
        if p.row==0 then rhythm(x,z-3,g.echoIndex,0)
        else txt(body,call.clip and 22 or 18,x,z,p.line,bright,mid) end
        if p.fade>0 then rect(0,0,w,h,color(0,0,0,255*p.fade)) end
    elseif g.mode=="seed" then
        gradient(0,0,w,h,48,252)
        txt(mono,16,x,h*.48,"73      /      HOME PORT",gold,mid)
        txt(bold,32,x,h*.55,"乔岚带回的种子，种在哪里？",bright,mid)
        for j=1,2 do
            local u=x+(j-1.5)*345
            if T.active then T.region(j==1 and "one" or "two",u,h*.67+37,316,74) end
            rect(u-158,h*.67,316,74,ink);rect(u-158,h*.67,316,2,j==1 and gold or sea)
            txt(bold,19,u,h*.67+36,j==1 and "1    留在橙帆浮港" or "2    带上海燕号",bright,mid)
        end
    else
        if T.active then h=bottom-38 end
        gradient(0,h-239,w,239,0,241)
        local knock=g.mode=="knock"
        txt(mono,16,x,h-183,"0"..g.chapter.."   /   "..(knock and "HYDROPHONE" or "SYNCHRONISE"),gold,mid)
        local title=knock and "回敲两短一长" or g.syncCount==2 and "并网完成" or (T.active and "光标进青色区，点锁相    " or "光标进青色区，按 E 锁相    ")..g.syncCount.." / 2"
        txt(bold,23,x,h-141,g.wrong>0 and (knock and "再听一次" or "等指针对准") or title,bright,mid)
        if knock then
            rhythm(x,h-100,g.echoIndex,#g.answer)
            if T.knockProgress then
                rect(x-99,h-81,198,4,edge)
                rect(x-99,h-81,198*T.knockProgress,4,T.knockProgress==1 and gold or sea)
            end
        else
            rect(x-180,h-106,360,12,ink);rect(x-53,h-106,106,12,sea)
            rect(x-183+g.cursor*360,h-113,6,26,bright)
        end
        if T.active then
            button("cancel","离开",leftSide+108,bottom-65,139)
            if knock then
                button("one","短音",x-108,bottom-65,188,sea);button("two","长音",x+108,bottom-65,188,gold)
            else button("use","锁相",x,bottom-65,244,g.window and gold or sea) end
        else txt(body,17,x,h-48,knock and "空格短按   短音       长按 0.35 秒   长音       B   离开" or "E   确认        B   离开",bright,mid) end
    end
end
local function lens(p,w,h)
    local row=require("gallery").features[p.feature]
    local info=p.index~=row[3] and "待对比" or p.disabled[row[1]] and "关" or "开"
    gradient(0,0,w,164,220,0);gradient(0,h-156,w,156,0,204)
    txt(bold,26,leftSide+35,top+43,p.name,bright)
    txt(body,20,leftSide+35,top+84,row[2].."  /  "..info,sea)
    txt(body,20,w/2,top+43,string.format("%02d:%02d    /    %d°    /    ",p.tod//1,(p.tod*60)//1%60,p.fov//1)..(p.rain>.7 and "雷雨" or p.rain>0 and "微雨" or "晴")..(p.still and "  暂停" or ""),bright,mid)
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
    rect(x-14,y,220,476,ink)
    txt(mono,25,x,y+23,number("fps","%.1f").." FPS",sea)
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
local function station(g,w,h)
    local s=g.station
    local home,art,radio=s.page=="home",s.page=="art",s.page=="radio"
    local span=rightSide-leftSide
    local x=leftSide+span*.082
    local y=(top+bottom)/2-360
    local width=390
    local hero=rightSide-span*.265
    local function figure(speech,cx,size)
        drawPortrait(portraitImage(speech.image),cx-size*.4,h-size,size*.8,size)
    end
    -- Keep the title legible at sunset without tinting the sky behind the crew.
    nvgBeginPath(c);nvgRect(c,0,0,w,h)
    nvgFillPaint(c,nvgLinearGradient(c,x+50,0,x+span*.59,0,color(3,16,24,241),color(4,23,34,12)));nvgFill(c)
    local speech
    if radio or art then
        local call=g.calls[s.focus]
        speech=art and s.art[s.focus] or (s.elapsed<call.at and call.lead or call.tail)
        figure(speech,hero,math.min(h*.96,span*.75))
    else
        local size=math.min(h*.90,span*.55)
        figure(s.art[5],hero+size*.227,size)
        figure(s.art[1],hero-size*.225,size*.87)
    end
    gradient(0,h*.69,w,h*.31,0,246)
    if not home and s.page~="confirm" then
        button("back",radio and "结束回看" or "返回",rightSide-108,top+60,154,bright,58)
    end
    if radio then
        local call=g.calls[s.focus]
        txt(mono,19,x,y+248,"CH 09    /    0"..s.focus,gray)
        txt(bold,56,x-3,y+315,speech.who==0 and "林澈" or "乔岚",speech.who==0 and sea or gold)
        txt(bold,29,x,y+392,speech.text,bright)
        rect(x,y+458,410,3,edge);rect(x,y+458,410*s.elapsed/call.duration,3,sea)
        return
    end
    local start,step=324,74
    if home then
        emblem(x+17,y+89,16,sea)
        txt(mono,21,x+54,y+90,"S T A T I O N   0 9",sea)
        for i,glyph in ipairs({"九","号","台"}) do
            txt(bold,116,x-5+(i-1)*129,y+185,glyph,bright)
        end
        rect(x+2,y+265,12,4,gold);rect(x+21,y+265,12,4,gold);rect(x+40,y+265,34,4,gold)
        line(x+89,y+267,x+width,y+267,edge)
    elseif s.page=="confirm" then
        start=409
        txt(mono,20,x,y+201,"STATION 09    /    NEW VOYAGE",gold)
        txt(bold,47,x,y+265,"重新启航？",bright)
        txt(body,22,x,y+332,"新游戏会覆盖当前存档，无法撤销。",bright)
    else
        start=art and 226 or 254;step=art and 65 or 71
        txt(mono,19,x,y+81,art and "STATION 09    /    CREW" or "STATION 09    /    REPLAY",sea)
        txt(bold,54,x-3,y+143,art and "立绘鉴赏" or "重温剧情",bright)
        if art then
            txt(bold,25,hero,bottom-73,speech.text,bright,mid)
        else
            txt(body,18,x,y+192,"回看不会改变航程进度",gray)
        end
    end
    for i,label in ipairs(s.rows) do
        local cy=y+start+(i-1)*step
        local selected=s.focus==i
        local disabled=home and i==1 and not s.loaded
        local fg=selected and black or disabled and color(133,155,161) or bright
        if not disabled then T.region("row"..i,x+width/2,cy,width,step-2) end
        if selected then
            local accent=s.page=="confirm" and i==2 and gold or sea
            rect(x,cy-step/2+4,width,step-8,accent)
            line(x+width-31,cy-7,x+width-24,cy,black,2.4)
            line(x+width-31,cy+7,x+width-24,cy,black,2.4)
        else
            line(x,cy+step/2-1,x+width,cy+step/2-1,edge)
        end
        txt(mono,17,x+19,cy+1,"0"..i,selected and black or disabled and gray or sea)
        txt(bold,25,x+63,cy,label,fg)
        local note
        if home and i==1 then note=s.progress
        elseif s.page=="story" then note=i==1 and "开场" or i==5 and "影片 · 闪光" or "通话" end
        if note then txt(body,16,x+width-48,cy,note,selected and black or gray,right) end
    end
    if not T.active then
        txt(body,16,x,y+655,art and "方向键   切换立绘          Esc   返回" or "方向键   选择          Enter   确认"..(home and "" or "          Esc   返回"),gray)
    end
    if home then
        local endX=rightSide-64
        for i=0,26 do
            local v=2+math.abs(math.sin(i*5.1+W.t*2.2)*math.sin(i*.33-W.t))*12
            rect(endX-334+i*5,bottom-62-v,2,v*2,sea)
        end
        txt(body,18,endX,bottom-62,"东海旧岸     /     2189 年",bright,right)
    end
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
    elseif g.mode=="station" then station(g,w/k,h/k)
    elseif T.menu then menu(g,w/k,h/k)
    elseif g.mode=="photo" and T.active then lens(g.photo,w/k,h/k)
    elseif g.mode=="photo" then
        local w,h=w/k,h/k
        local p=g.photo
        local row=require("gallery").features[p.feature]
        local off=p.disabled[row[1]]
        gradient(0,0,w,134,192,0)
        txt(mono,14,36,31,string.format("STATION 9   /   LENS    %02d   +   %02d°",p.index,p.fov//1),gold)
        txt(bold,23,36,64,p.name,bright)
        txt(body,14,w-36,31,string.format("%02d : %02d     /     ",p.tod//1,(p.tod*60)//1%60)..(p.native and "物理大气" or "海上天穹").."    ·    "..(p.rain>.7 and "雷雨" or p.rain>0 and "微雨" or "晴")..(p.still and "    ·    暂停" or ""),bright,right)
        txt(bold,19,w-36,64,row[2].."     /     "..(p.index~=row[3] and "Shift+F3  切至对比" or off and "关" or "开"),off and gold or sea,right)
        gradient(0,h-143,w,143,0,237)
        txt(body,15,w*.5,h-66,"F1  返回航行    F2  下一项    F3  性能    Shift+F3  对比    F4  时刻    F5  天气    F6  下一机位    F7  天空    F8  暂停海况    U  海底巡游    L  探照灯",bright,mid)
        txt(body,14,w*.5,h-32,"WASD  移动       E / Q  升降       Shift  加速       右键  环视       滚轮  变焦       H  隐藏界面       F9  自动曝光  "..(p.auto and "开" or "关"),sea,mid)
    elseif g.mode=="film" then movie(g,w/k,h/k)
    elseif g.mode=="epilogue" then local w,h=w/k,h/k;gradient(0,h-180,w,180,0,205);txt(bold,24,w*.5,h-77,g.seed==1 and "一年后    /    第一座岛" or "一年后    /    会航行的森林",bright,mid)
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
