"""Cut the floating port's two sail patterns, windows, deck transfers and airship gores.
Run `python -B art/loft.py` from the project root, independently of the ocean bake.
"""
from math import cos, sin, pi, tau
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd
from surface_fields import out, noise, grad, limit, save


def bird(draw, x, y, size, color, slope=0):
    # Forked tail, swept primaries and a white throat. Shared registration mark.
    def pt(u,v):
        return x+size*(u*cos(slope)-v*sin(slope)), y+size*(v*cos(slope)+u*sin(slope))
    outline = [(-.49,-.39),(-.245,-.308),(-.071,-.204),(.028,-.061),
               (.113,-.074),(.214,-.133),(.266,-.128),(.316,-.092),(.402,-.093),
               (.303,-.053),(.208,.023),(.095,.071),(.025,.185),(-.038,.34),
               (-.247,.503),(-.151,.32),(-.212,.394),(-.123,.215),(-.107,.104),
               (-.22,.147),(-.439,.336),(-.314,.129),(-.511,.123),(-.255,.025),
               (-.13,-.011),(-.226,-.169),(-.396,-.288),(-.275,-.239)]
    draw.polygon([pt(*p) for p in outline], color)


def wheel(draw, x, y, r, color, width):
    draw.ellipse((x-r,y-r,x+r,y+r), outline=color, width=width)


def sail(petrel):
    # Print plates in fabric coordinates. Channels = rice white, indigo, ochre, relief.
    w,h=1024,1536
    rng=np.random.default_rng(90+petrel)
    image=Image.new('RGB',(w,h))
    d=ImageDraw.Draw(image)
    ivory,navy,gold=(255,0,0),(0,255,0),(0,0,255)
    cx,cy,r=(493,618,297) if petrel else (546,633,237)
    for j in range(72):
        a=tau*j/72
        def point(radius):return (cx+radius*cos(a),cy+radius*sin(a))
        d.line([point(r+27),point(r+61 if j%6==0 else r+38)],ivory,5 if j%6==0 else 2)
    wheel(d,cx,cy,r+21,ivory,5)
    wheel(d,cx,cy,r+9,ivory,2)
    d.ellipse((cx-r,cy-r,cx+r,cy+r),ivory)
    if petrel:
        bird(d,cx+27,cy-12,689,navy,-.13)
        d.polygon([(419,608),(551,597),(690,535),(607,604),(528,626)],gold)
        d.ellipse((650,530,662,542),ivory)
    else:
        for j in range(10):
            y=cy+17+j*25
            d.line([(cx-r,y),(cx+r,y)],(0,0,0),j*2+4)
        for x,y,s in [(268,647,122),(756,335,87),(685,430,53),(328,423,59),(555,532,180)]:
            bird(d,x,y,s,navy,-.31)
    # Three overlapping wave cuts. Unequal wavelength and curling crests break the repeat.
    for row in range(3):
        x=np.arange(-18,w+20,2)
        a=x*.0072+row*2.23+petrel*1.9
        y=992+row*129+85*np.sin(a)+23*np.sin(2*a+.37)+9*np.sin(3*a)
        col=[(0,0,165), (0,158,28),navy][row]
        wave=list(zip(x,y))
        d.polygon([(-18,h)]+wave+[(w+18,h)],col)
        d.line(wave,ivory,15)
        for k in range(1,6):
            d.line(list(zip(x,y+k*15+np.cos(a)*k*6)),ivory if k==1 else (48,88,40),4)
        for k in rng.integers(0,len(x),96):
            if y[k]>964+row*129:continue
            xx=x[k]+rng.uniform(-27,27); yy=y[k]-rng.exponential(22)
            q=rng.uniform(1,7)
            d.ellipse((xx-q,yy-q,xx+q,yy+q),ivory)
    for y,thick in [(62,6),(85,18),(117,3),(1415,7),(1446,21),(1472,3)]:
        d.line((0,y,w,y),ivory,thick)
    for x in [23,w-24]:
        d.line((x,0,x,h),ivory,7)
    for j in range(1,14):
        x=j*73
        d.polygon([(x-12,1381),(x,1370),(x+12,1381),(x,1392)],gold)

    # Sewn gore edges, doubled hems and corner reinforcements. In the model v=0 is the foot.
    relief=Image.new('L',(w,h),157)
    d=ImageDraw.Draw(relief)
    for x,y in [(0,0),(w,0),(0,h),(w,h)]:
        for r in (212,154,97):
            d.ellipse((x-r,y-r,x+r,y+r),fill=111+r//8,outline=69,width=5)
    for _ in range(6):
        x,y=rng.integers(35,875),rng.choice([rng.integers(36,263),rng.integers(918,1400)])
        a,b=rng.integers(43,113),rng.integers(37,91)
        d.rectangle((x,y,x+a,y+b),int(rng.integers(112,178)),74,3)
        d.line([(x,y),(x+a,y+b)],116,2)
    for j in range(9):
        y=j*192
        d.line((0,y,w,y),72,15);d.line((0,y+9,w,y+9),211,3)
        for x in range(0,w,11):d.line((x,y-6,x+6,y-6),178,2)
    for x in [8,153,327,520,711,889,w-10]:
        d.line((x,0,x,h),102,5);d.line((x+3,0,x+3,h),203,2)
        for y in range(0,h,10):d.line((x-2,y,x-2,y+5),172,1)
    def field(y,x):
        return nd.zoom(rng.standard_normal((y,x)).astype('f'), (h/y,w/x), order=1)
    age=field(12,8)*.4+field(91,73)*.33+field(383,280)*.24+field(h,w)*.26
    press=1-limit((age-.77)*1.7)*.84
    weave=field(770,7)*4+field(7,702)*4
    cloth=np.asarray(relief)+age*20+weave+field(15,76)*10
    plate=np.dstack((np.asarray(image)*press[:,:,None],cloth))
    name='Petrel' if petrel else 'Daybreak'
    Image.fromarray(np.clip(plate[::-1],0,255).astype('uint8')).save(out/(name+'.png'))


def quarters():
    # One layer behind the glass, a second at the sill. Each bay gets its own crop.
    rng=np.random.default_rng(2803)
    atlas=Image.new('RGB',(1024,512))
    y,x=np.mgrid[:256,:256]
    for i in range(8):
        mid=int(rng.integers(62,192))
        light=.22+.78*np.exp(-((x-mid)**2+(y-81)**2)/17820)
        light+=.61*np.exp(-((x-mid)**2+(y-79)**2)/1062)
        back=Image.fromarray(np.uint8(255*limit(light)))
        d=ImageDraw.Draw(back)
        d.line((mid,0,mid,53),36,4)
        d.polygon([(mid-13,50),(mid+13,50),(mid+34,70),(mid-34,70)],39)
        for shelf in [141,206]:
            start=0 if i%2 else 188
            d.rectangle((start,shelf,start+75,shelf+6),21)
            for k in range(5):
                a=start+13*k
                d.rectangle((a,shelf-int(rng.integers(11,52)),a+10,shelf),int(rng.integers(19,101)))
        if i%3==0:
            for j in range(17,126,12):d.line((0,j,255,j),78,5)
        near=Image.new('L',(256,256),255)
        d=ImageDraw.Draw(near)
        if i%3!=0:
            for j in range(19):
                v=int(rng.integers(10,118)); dx,dy=int(rng.integers(-56,46)),int(rng.integers(7,84))
                d.line((63,223,63+dx,205-dy),v,3)
                d.ellipse((53+dx,196-dy,74+dx,211-dy),v)
            d.polygon([(36,206),(88,206),(80,246),(45,246)],10)
        if i in (1,4,7):d.rectangle((118,0,127,255),7)
        if i in (3,5,6):d.rectangle((0,82,255,87),10)
        edge=nd.gaussian_filter(np.minimum.reduce([y,x,255-y,255-x]).astype('f'),1.)
        tile=Image.merge('RGB',(back.filter(ImageFilter.GaussianBlur(2)),near,
                                Image.fromarray(np.uint8(255*limit((edge-7)/3)))))
        atlas.paste(tile,(i%4*256,i//4*256))
    atlas.save(out/'Quarters.png')


def station():
    # The raised rescue cross sits inside the dial. Paint, phosphor and
    # salt-burned lacquer need independent responses to the harbour lights.
    mask=Image.new('L',(512,1024))
    d=ImageDraw.Draw(mask)
    d.rounded_rectangle((16,13,495,1010),31,outline=144,width=7)
    wheel(d,256,259,198,190,9)
    for i in range(36):
        a=i*tau/36
        d.line([(256+r*cos(a),259+r*sin(a)) for r in (167 if i%3==0 else 179,189)],149,6)
    font=ImageFont.truetype('msyhbd.ttc',196)
    for j,title in enumerate(('橙帆','浮港')):
        d.text((256,579+j*215),title,font=font,anchor='mm',fill=255,stroke_width=2,stroke_fill=255)
    for x,w in [(65,66),(157,66),(249,197)]:
        d.rectangle((x,950,x+w,967),197)
    paint=np.asarray(mask,dtype='f')/255.
    grain=noise(7,91)[:,:512]*.11+noise(189)[:,:512]*.19
    save('Station',paint,nd.gaussian_filter(paint,13),.57+grain)


def condensate():
    # Periodic spherical caps. Settlement on the glass stretches some drops into runs.
    rng=np.random.default_rng(317)
    height=np.zeros((1024,1024),'f')
    for _ in range(6100):
        radius=1.1+min(10,rng.exponential(1.82))
        length=radius*(1.+rng.exponential(.42))
        a,b=np.ceil([radius,length]).astype(int)
        y,x=np.mgrid[-b:b+1,-a:a+1]
        cx,cy=rng.integers(0,1024,2)
        region=(cy+y)%1024,(cx+x)%1024
        cap=limit(1-(x/radius)**2-(y/length)**2)**.66
        height[region]=np.maximum(height[region],cap)
    height=nd.gaussian_filter(height,.55,mode='wrap')
    save('Condensate',.5+grad(height,1)*.66,.5+grad(height,0)*.66,height,
         .48+.16*noise(5,142)+.09*noise(26,256))


def transfers():
    # Each graphic has a gutter for mipmaps. Only the painted area is drawn on the hull.
    image=Image.new('RGBA',(2048,1024))
    d=ImageDraw.Draw(image)
    bone,navy,red,gold='#fff5d7','#102637','#e93b19','#ffbd2d'
    def label(x,y,word,height,ink=bone,zh=False):
        font=ImageFont.truetype('msyhbd.ttc' if zh else 'bahnschrift.ttf',height)
        d.text((x,y),word,font=font,fill=ink,anchor='lm',stroke_width=max(1,height//50),stroke_fill=ink)
    def bars(x,y,n,color):
        for j in range(n):
            dx=x+j*74
            d.polygon([(dx,y),(dx+44,y),(dx+108,y-162),(dx+64,y-162)],color)
    d.polygon([(14,235),(100,20),(1010,20),(924,235)],bone)
    bird(d,200,121,189,navy,-.145)
    label(298,122,'海 燕',135,navy,True)
    label(675,87,'PETREL',70,navy)
    label(674,171,'SAR   /   09',47,navy)
    d.rectangle((629,48,641,202),red)
    bars(1041,210,3,bone)
    label(1333,100,'RESCUE',167)
    label(1350,209,'E A S T    S E A    /    0 9',40)
    # Swallowtail on the port whip.
    d.rectangle((0,256,1023,767),red)
    d.rectangle((0,256,1023,286),bone);d.rectangle((0,737,1023,767),bone)
    d.rectangle((0,256,52,767),navy)
    d.ellipse((112,315,506,709),bone)
    bird(d,336,503,396,navy,-.15)
    for j in range(2):
        d.line([(int(x),int(581-58*j+29*sin(x*.012))) for x in range(510,1024)],gold if j else bone,24)
    for j,name in enumerate(('MED','SAR')):
        x=1024+512*j
        d.rounded_rectangle((x+12,268,x+500,499),19,navy,bone,9)
        label(x+37,386,name,140,bone,True)
        for y in (323,368,413):d.rectangle((x+404,y,x+463,y+24),gold)
    d.rounded_rectangle((1040,524,2032,756),29,navy,bone,8)
    label(1087,637,'OXYGEN',141)
    bars(1736,720,3,gold)
    d.rectangle((16,789,1008,1003),navy)
    label(43,897,'09',172,gold)
    label(302,899,'海 燕  /  救 援',95,bone,True)
    d.rectangle((20,974,1004,993),bone)
    bars(1040,974,12,bone)
    rgba=np.array(image)
    rng=np.random.default_rng(901)
    cut=nd.zoom(rng.standard_normal((128,256)),8,order=1)+rng.normal(0,.47,rgba.shape[:2])
    rgba[:,:,3]=rgba[:,:,3]*limit(3.21-cut*1.36)
    # Extend ink beneath transparent texels so the smaller mips don't grow black rims.
    distance,(y,x)=nd.distance_transform_edt(rgba[:,:,3]==0,return_indices=True)
    edge=(distance>0)&(distance<=12)
    rgba[edge,:3]=rgba[y[edge],x[edge],:3]
    Image.fromarray(rgba).save(out/'Transfers.png')


def envelope():
    # Unroll from the crown down to the keel and back up the opposite side.
    # The serial reads left to right on both flanks; the bird always flies forward.
    rng=np.random.default_rng(2198)
    w,h=2048,1024
    navy,bone,red,gold='#132e3b','#ffe8b5','#ed481b','#ffad29'
    silk=Image.new('RGB',(w,h),bone)
    d=ImageDraw.Draw(silk)
    d.polygon([(0,0),(768,0),(384,478),(218,520),(0,526)],red)
    d.polygon([(w,0),(1770,0),(1651,317),(1497,622),(w,714)],red)
    for x in [196,252,1654]:
        d.polygon([(x,0),(x+32,0),(x-141,h),(x-173,h)],gold)
    keel=[(x,612-100*cos((x-113)*.0029)+32*sin(x*.006)) for x in range(0,w+2,2)]
    d.polygon(keel+[(w,h),(0,h)],navy)
    d.line(keel,red,43)
    d.line([(x,y+37) for x,y in keel],gold,8)
    d.line([(x,y-40) for x,y in keel],navy,7)
    d.rectangle((0,0,w,63),navy)
    d.rectangle((0,72,w,89),gold)
    d.ellipse((785,297,1167,715),red)
    wheel(d,976,506,170,gold,6)
    bird(d,996,511,390,navy,-.2)
    d.polygon([(943,503),(1085,469),(991,514)],bone)
    for i in range(3):
        x=561+i*56
        d.polygon([(x,431),(x+32,431),(x-53,563),(x-85,563)],navy)
    serial=Image.new('RGB',(296,253),bone)
    tag=ImageDraw.Draw(serial)
    tag.text((148,111),'09',font=ImageFont.truetype('bahnschrift.ttf',222),anchor='mm',fill=navy,stroke_width=7)
    tag.text((148,223),'E A S T    S E A',font=ImageFont.truetype('bahnschrift.ttf',43),anchor='mm',fill=navy)
    # Reinforced stitching and discoloured patches catch the light along the ribs.
    seams=Image.new('L',(w,h),158)
    d=ImageDraw.Draw(seams)
    for _ in range(46):
        x,y=rng.integers(17,w-120),rng.integers(0,h-44)
        a,b=x+rng.integers(20,137),y+rng.integers(19,69)
        d.rectangle((x,y,a,b),int(rng.integers(108,199)),86,3)
        d.line((x,y,a,b),128,2)
    for y in range(0,h+1,64):
        d.line((0,y,w,y),77,5)
        d.line((0,y+3,w,y+3),210,2)
    for x in range(0,w,128):
        d.line((x,0,x,h),86,6)
        d.line((x+4,0,x+4,h),213,3)
        for y in range(0,h,13):d.line((x-5,y,x-5,y+7),82,2)
    def weather(rows,columns):
        return nd.zoom(rng.normal(size=(rows,columns)).astype('f'),(h/rows,w/columns),order=1)
    dust=weather(14,17)*9+weather(9,342)*8+weather(227,327)*7+weather(h,w)*5
    relief=np.uint8(np.clip(np.asarray(seams)+dust,0,255))
    sheet=Image.new('RGBA',(w,2*h))
    for side in range(2):
        skin=silk.copy()
        skin.paste(serial.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if side else serial,(1194,353))
        skin.putalpha(Image.fromarray(relief))
        sheet.paste(skin.transpose(Image.Transpose.FLIP_TOP_BOTTOM) if side else skin,(0,side*h))
    sheet.save(out/'AirPost.png')


if __name__=='__main__':
    sail(True)
    sail(False)
    quarters()
    condensate()
    transfers()
    station()
    envelope()
