"""Flooded civil works. Local origin on the bed, south face looks towards -Z.
Run after nacre.py. Finish codes are shared with Salvage.shader.
"""
from math import cos, sin, pi, tau
import xml.etree.ElementTree as ET
import littoral as l
from mesh import ASSETS, add, mul
from harbour import meta, ref, save

BLACK,IVORY,IRON,BRASS,RED,YELLOW,COPPER,JADE,GLASS,AMBER,ICE,KELP=range(12)
RUST,STRIP,STOP,WARNING=13,14,15,16


def cable(a,b,sag,radius,c=BLACK):
    pts=[]
    for i in range(19):
        t=i/18
        p=add(mul(a,1-t),mul(b,t))
        pts.append(add(p,(0,-4*sag*t*(1-t),.18*sin(pi*t))))
    l.tube(pts,[radius]*len(pts),c,6)


def fillet(x,y,z,w,h,d,r,c):
    # Rolled corners on bulkheads, bezels and windows. One continuous UV per face.
    ring=[]
    for i,(a,b) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
        for j in range(6):
            t=(i+j/5)*pi/2
            ring.append(((w/2-r)*a+r*cos(t),(h/2-r)*b+r*sin(t)))
    for sign in (-1,1):
        loop=ring[::sign]
        m.polygon([(x+u,y+v,z+sign*d/2) for u,v in loop],c,
                  [(.5-u/w*sign,.5-v/h) for u,v in loop],(0,0,sign))
    for (u,v),(s,t) in zip(ring,ring[1:]+ring[:1]):
        m.face((x+u,y+v,z-d/2),(x+s,y+t,z-d/2),(x+s,y+t,z+d/2),(x+u,y+v,z+d/2),c if c<20 else BLACK)


def level(x,y,z,w,d,r):
    return [(x+(w*.5-r)*a+r*cos(t),y,z+(d*.5-r)*b+r*sin(t))
            for i,(a,b) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1)))
            for t in [(i+j/6)*pi/2 for j in range(7)]]


def deck(x,y,z,w,h,d,r,c):
    lip=min(h*.33,r*.45,.16)
    m.ringwall([level(x,y+v,z,w-2*k,d-2*k,r-k) for v,k in
                ((0,lip),(lip,0),(h-lip,0),(h,lip))],c)


def hoop(x,y,z,r,t,c,tilt=0.,start=0.,span=tau):
    rows=[]
    count=max(9,int(span*r*4),int(span*6))
    for i in range(count+1):
        a=start+span*i/count
        row=[]
        for j in range(9):
            u=tau*j/8
            rad=r+t*cos(u);v=sin(a)*rad;w=t*sin(u)
            row.append((x+cos(a)*rad,y+v*cos(tilt)-w*sin(tilt),z+v*sin(tilt)+w*cos(tilt)))
        rows.append(row)
    l.ribbon(rows,c,False,True)


def boxlight(x,y,z,k,w=5.1):
    h=w*.308
    fillet(x,y,z,w+.33,h+.33,.33,.17,BRASS)
    fillet(x,y,z-.186,w+.19,h+.19,.122,.131,BLACK)
    fillet(x,y,z-.257,w,h,.036,.09,28+k)
    for side in (-1,1):
        u=x+side*w*.399
        T((u,y+h*.52,z),(u,y+h*.52+.55,z),.063,IRON)


def window(x,y,z,w,h,tile,trim):
    s=1 if z>0 else -1
    r=min(w,h)*.21
    fillet(x,y,z,w+.226,h+.226,.22,r+.101,trim)
    fillet(x,y,z+s*.111,w+.109,h+.109,.104,r+.05,BLACK)
    fillet(x,y,z+s*.172,w,h,.033,r,20+tile)
    B(x,y+h*.206,z+s*.232,w,.051,.063,IRON)
    B(x,y-h*.5-.123,z+s*.15,w+.19,.077,.31,trim)
    if w>1.72:B(x,y-h*.5,z+s*.213,.059,h,.072,IRON)


def gallery(x,y,z,span,trim):
    # Grated service walk with a kick plate, knee rail and marker lamps.
    deck(x,y-.17,z,span,.17,.989,.21,IRON)
    front=z-.46
    B(x,y-.11,front,span,.142,.095,trim)
    count=round(span/1.18)
    for i in range(count+1):
        u=x+span*(i/count-.5)
        T((u,y,front),(u,y+.83,front),.038,trim)
        if i%2==0:T((u,y-.9,z+.64),(u,y-.13,front),.072,IRON)
        if i in (0,count):
            T((u,y+.86,front),(u,y+1.12,front),.087,AMBER,8)
        if i%3==0:l.frond((u,y-.16,front),-l.r(.56,1.77),.092,u,KELP)
    for v in (.37,.83):T((x-span*.5,y+v,front),(x+span*.5,y+v,front),.043,trim)


def lifeline(k):
    # Braided winch trailing off-centre so that it doesn't bisect every view.
    x=(-5.76,6.5,-6.16,5.1)[k]
    for j in range(3):
        pts=[]
        for i in range(32):
            t=i/31
            pts.append((x*(1-t)**1.38+(j-1)*.28,6.4+t*16.62,1.41-1.34*t+sin(pi*t)*1.06))
        l.tube(pts,[.095 if j==1 else .043]*32,BLACK if j!=1 else IRON,8)
        if j==1:
            for i in range(4,30,6):
                T(pts[i],pts[i+1],.148,BRASS,9)
                T(pts[i],add(mul(pts[i],.77),mul(pts[i+1],.23)),.16,STRIP,9)
    for side in (-1,1):
        cable((3*side,23,1.25),(side*8.2,5.46,1.2),2.29,.043)
        for z in (-1.87,1.87):
            x=side*6.3
            T((x,-.65,z),(x,4,z),.446,IRON,12)
            for y in (.5,2.38):T((x,y,z),(x,y+.213,z),.591,RUST,14)
            T((x,.52,z),(x-side*2.51,3.22,z),.184,RUST)
    for j in range(3):cable((-5,3.5,-2+j*.19),(5,3.29,-2.28+j*.12),1.17+.311*j,.072)


def railway():
    # Two bogies, traction boxes, flush doors and a cream observation car.
    for x in (-6.35,6.35):
        deck(x,1.13,0,5.19,1.18,4.68,.49,IRON)
        for side in (-1,1):
            for u in (x-1.46,x+1.46):
                for r,z,c in ((.909,2.33,BLACK),(.68,2.51,IRON),(.239,2.62,BRASS)):
                    T((u,1.76,side*(z-.22)),(u,1.76,side*z),r,c,24)
            B(x,1.61,2.57*side,3.4,.234,.183,RUST)
    for y,w,h,d,c in [(2.51,20.13,.453,5.93,BLACK),(2.93,20.62,1.75,5.76,RED),
                      (4.53,20.55,2.51,5.72,IVORY),(6.87,20.91,.38,6.11,RED),
                      (7.19,20.67,.53,5.82,IRON),(7.55,19.76,.28,4.2,COPPER)]:
        deck(0,y,0,w,h,d,1.34,c)
    for s in (-1,1):
        for y in (3.32,3.55,4.43,6.64):B(0,y,s*2.895,18.2,.061,.084,BRASS)
        for i,x in enumerate((-8.25,-4.33,-2.18,0,2.18,4.33,8.25)):
            window(x,5.511,s*2.89,1.56 if abs(x)>7 else 1.772,1.719,i%8,IRON)
            B(x,3.06,s*2.944,1.411,.061,.052,AMBER if i in (0,6) else IVORY)
            for v in range(6):
                m.sphere((x-.78+v*.312,4.17,s*2.916),(.034,.034,.038),BRASS,6,4)
        for x in (-6.37,6.37):
            fillet(x,4.951,s*2.889,1.871,3.812,.173,.24,RED)
            for j in (-1,1):
                u=x+.431*j
                fillet(u,4.96,s*3.009,.822,3.38,.081,.09,IRON)
                window(u,5.53,s*3.073,.492,1.271,3,BRASS)
            for v in range(3):B(x,2.51+v*.196,s*(3.59-v*.217),2.09,.1,.484,WARNING if v==0 else IRON)
        for x in (-9.23,9.23):
            for i in range(3):
                y=3.52+.295*i
                T((x,y,s*2.37),(x,y,s*2.96),.119,AMBER if i==1 else BRASS,12)
    for x in (-7.38,-2.47,2.47,7.38):
        deck(x,7.72,.04,3.07,.621,2.74,.37,JADE)
        for i in range(13):B(x-1.25+.205*i,8.32,.04,.109,.073,2.01,IRON)
    # Bent station canopy and a stopped mechanical clock.
    for x in (-10.91,10.91):
        T((x,-.32,-3.1),(x,11.83,-3.1),.256,COPPER,12)
        for i in (1,3,8,10,11):T((x,i,-3.1),(x,i+.171,-3.1),.349,BRASS,12)
        T((x,8.31,-3.1),(x*.72,11.58,-3.1),.152,IRON)
    for j in range(2):
        z=-3.09+j*.71
        for h in (11.38,11.98):B(-.65,h,z,23.83,.174,.182,COPPER)
        cable((-10.94,11.45,z),(10.91,11.46,z),1.95-j*.62,.044)
    for i in range(32):
        x=i*.739-12.57
        T((x,11.42,-3.1),(x+.73,12.03,-3.1),.058,BRASS,6)
        if i<11 or i>26:B(x,12.07,-2.81,.729,.136,3.27,COPPER)
        if i<6 or i>25:l.frond((x,11.4,-3.07),-l.r(.83,3.29),.133,i,KELP)
    boxlight(4.74,9.87,-3.75,0,6.21)
    x,y,z=-7.54,9.89,-3.58
    T((x,y,-2.63),(x,y,z),1.422,IRON,44)
    T((x,y,z),(x,y,z-.121),1.224,AMBER,48)
    hoop(x,y,z-.147,1.293,.112,BRASS)
    for i in range(12):
        a=i*tau/12
        T((x+.89*cos(a),y+.89*sin(a),z-.147),(x+1.146*cos(a),y+1.146*sin(a),z-.147),.052,BLACK)
    for u,v in ((-.896,.316),(.126,.71)):
        T((x,y,z-.201),(x+u,y+v,z-.201),.067,BLACK,7)
    for i in range(3):
        y=8.94-i*.692
        T((10.18,y,-3.09),(10.18,y,-3.98),.374,IRON,16)
        T((10.18,y,-3.98),(10.18,y,-4.09),.253,STOP if i==0 else GLASS,16)
    for z in (-1.87,1.87,-5.35,-6.91):
        T((-25,1.06,z),(25,.571,z),.121,IRON,8)
        T((-25,.898,z),(25,.413,z),.146,RUST,8)
    for i in range(-22,23):B(i,.53-i*.01,-6.13,.315,.103,2.94,12)


def intake(x,y,z,r):
    T((x,y,z+1.06),(x,y,z),r,IRON,40)
    T((x,y,z),(x,y,z-.07),r*.883,BLACK,40)
    for a,w,c in ((.97,.079,YELLOW),(.86,.032,BRASS),(.648,.029,STRIP),(.238,.053,BRASS)):
        hoop(x,y,z-.109,a*r,w*r,c)
    for i in range(13):
        a=i*tau/13
        def pt(v,u):return (x+r*v*cos(a+u+.604*v),y+r*v*sin(a+u+.604*v),z-.162-.14*u)
        l.ribbon([[pt(j*.074+.178,u) for u in (0,.12,.25)] for j in range(10)],IRON if i%3 else RUST)
    T((x,y,z),(x,y,z-.439),r*.21,YELLOW,18)
    T((x,y,z-.44),(x,y,z-.481),r*.083,AMBER,16)
    for i in range(24):
        a=i*tau/24
        u,v=x+.957*r*cos(a),y+.957*r*sin(a)
        T((u,v,z-.181),(u,v,z-.321),.063,IRON,6)
        if i%6==0:hoop(x,y,z-.161,.775*r,.045,AMBER,0,a+.04,.26)


def powerhouse():
    deck(0,2.13,0,19.3,1.092,6.13,.45,IRON)
    deck(0,3,0,18.22,3.41,5.87,.71,YELLOW)
    for x in (-8.52,8.52):
        h=8.72 if x>0 else 12.15
        T((x,.17,0),(x,h,0),1.92,IRON,24)
        for i in range(10):
            y=.42+(h-.78)*i/9
            T((x,y,0),(x,y+.28,0),2.061,YELLOW if i in (2,6,7,9) else RUST,26)
            if i in (5,8):T((x,y+.286,0),(x,y+.398,0),1.994,STRIP,26)
        for j in range(3):
            z=-1.28+j*.91
            pts=[(x,h-.82,z),(x,h+.55,z),(.94*x,h+1.18,z),(.796*x,h+1.19,z),(.731*x,h+.44,z),(.731*x,5.69,z)]
            l.tube(pts,[.285]*6,BRASS if j==0 else IRON,10)
        for side in (-1,1):
            u=x+side*.298
            T((u,.18,-2.143),(u,h+.69,-2.143),.057,YELLOW)
        for j in range(int(h/.388)+1):
            y=.37+j*.388
            T((x-.31,y,-2.143),(x+.31,y,-2.143),.042,IRON)
            if j%4==0:hoop(x,y,-2.139,.497,.028,YELLOW,pi/2,pi,tau*.5)
        for j in range(9):
            u=(j*.143-.587)*pi
            p=(x+2.11*sin(u),h-1.3,-2.11*cos(u))
            T(p,add(p,(0,.75,0)),.044,IRON)
        for y,c in ((h-1.3,IRON),(h-.55,YELLOW)):hoop(x,y,0,2.11,.072,c,pi/2)
    for x in (-4.52,-.77):intake(x,4.92,-3.292,1.874)
    deck(-2.57,6.281,.0,7.683,2.21,4.62,.46,IRON)
    deck(-2.57,8.43,0,8.15,.27,5.08,.39,WARNING)
    for j in range(4):window(-5.29+j*1.79,7.37,-2.36,1.423,1.34,2+j,YELLOW)
    for j in range(5):
        x=1.63+j*1.07
        T((x,1.22,-2.89),(x,7.21,-2.89),.424,BRASS if j%2 else IRON,11)
        for y in (2.94,4.97,6.71):T((x,y,-2.89),(x,y+.319,-2.89),.493,WARNING if j%2 else RUST,12)
    boxlight(4.27,5.83,-3.59,1,4.83)
    gallery(-2.6,8.67,-2.44,8.62,YELLOW)
    gallery(3.92,3.56,-3.63,5.96,BRASS)
    for i in range(7):
        x=-5.34+i*.98
        l.tube([(x,8.45,-.11),(x,9.09,-.11),(x,9.32,.28),(x,9.32,2.68),(x,8.39,2.87)],
               [.217]*5,IRON if i%2 else RED,8)
    for y in (3.04,3.83,4.38):
        T((-9.83,y,-3.663),(-6.37,y,-3.663),.098,BRASS,8)
    for j in range(11):B(j-5,2.287,-3.124,.986,.257,.269,WARNING)


def ward():
    # Radial surgery wings and a ribbed botanical lantern.
    for x in (-7.01,7.01):
        for y,h,r,c in ((.12,3.2,2.47,IRON),(2.61,3.27,2.893,IVORY),(5.76,3.51,2.46,GLASS),(9.22,.47,2.74,JADE)):
            T((x,y,0),(x,y+h,0),r,c,36)
        m.sphere((x,9.57,0),(2.669,1.327,2.669),IVORY,32,12)
        for i in range(16):
            a=tau*i/16
            u=x+2.515*cos(a);v=2.515*sin(a)
            T((u,5.92,v),(u,9.52,v),.074,JADE)
            if i%2==0:l.frond((u,9.55,v),l.r(.86,2.92),.151,a,KELP)
        for y in (3.23,5.3,5.96,8.45,9.63):hoop(x,y,0,2.91 if y<=5.96 else 2.536,.092,STRIP if y==5.3 else COPPER,pi/2)
        window(x,4.398,-2.91,1.846,1.318,4,COPPER)
        for j in range(16):
            a=j*tau/16
            l.tube([(x+2.683*cos(a)*cos(t*.157),9.58+1.34*sin(t*.157),2.683*sin(a)*cos(t*.157))
                    for t in range(11)],[.041]*11,COPPER,5)
        for j in range(8):
            a=-pi+(j+.5)*pi/8
            p=(x+2.48*cos(a),6.1,2.48*sin(a))
            T(p,add(p,(0,2.02,0)),.054,STRIP if j%3 else AMBER)
        hoop(x,9.59,0,2.681,.055,JADE,pi/2)
        T((x,10.86,0),(x,11.46,0),.17,BRASS,8)
        m.sphere((x,11.46,0),(.142,.174,.142),AMBER,10,6)
    for y,h,w,d,c in ((2.,.62,14.3,6.02,COPPER),(2.55,4.98,12.91,5.89,IVORY),(7.37,.519,13.46,6.48,JADE)):
        deck(0,y,0,w,h,d,1.01,c)
    for i,x in enumerate((-4.17,-2.12,.0,2.12,4.17)):
        window(x,5.41,-2.96,1.697,2.683,(i+3)%8,COPPER)
    for j in range(7):
        z=-2.57+.89*j
        pts=[(5.49*cos(a*pi/32),7.86+4.48*sin(a*pi/32),z) for a in range(33)]
        l.tube(pts,[.143]*33,JADE,8)
        if j<6:
            l.ribbon([[p,add(p,(0,0,.889))] for p in pts],GLASS)
    for i in range(4):
        x=1.441*i-2.17
        T((x,10.13,-2.79),(x,11.28,-2.79),.048,BRASS)
    x,y=.0,9.557
    T((x,y,-2.41),(x,y,-3.06),2.117,COPPER,40)
    hoop(x,y,-3.19,2.02,.139,IVORY)
    hoop(x,y,-3.23,1.78,.043,STRIP)
    B(0,y-.35,-3.27,2.77,.7,.201,AMBER);B(0,y-1.39,-3.269,.7,2.78,.209,AMBER)
    boxlight(-2.719,3.079,-3.23,2,4.34)
    gallery(3.62,3.86,-3.35,6.11,JADE)
    for i in range(12):
        x=1.04*i-5.72
        B(x,7.35,-3.37,.067,.512,.43,COPPER)
        if i in (0,1,2,9,10,11):
            T((x,7.43,-3.594),(x+.82,7.43,-3.594),.043,STRIP)
    for j in range(9):
        a=pi*j/8
        T((5.47*cos(a),7.86+4.48*sin(a),-2.66),(5.47*cos(a),7.86+4.48*sin(a),2.71),.055,COPPER)


def observatory():
    # A deep-keel receiver, built around a gimballed brass armillary.
    m.ringwall([level(0,.1,0,14.,2.,.72),level(0,3.4,0,19.7,6.37,1.08),level(0,4.5,0,20.12,6.64,1.11)],IRON)
    deck(0,4.36,0,20.45,.41,6.82,1.14,BRASS)
    for i in range(-7,8):
        x=i*1.097
        T((x,2.276,-2.21),(x,2.276,-2.568),.317,BLACK,18)
        hoop(x,2.276,-2.571,.286,.065,BRASS)
        T((x,2.276,-2.571),(x,2.276,-2.583),.213,AMBER if i%4==1 else GLASS,18)
        if i%3==0:
            T((x*.836,.15,-1.023),(x,3.4,-3.197),.077,IRON,6)
            T((x,3.4,-3.197),(x,4.35,-3.352),.077,IRON,6)
    for y,z in ((1.531,-1.961),(2.984,-2.921)):
        T((-8.12,y,z),(8.12,y,z),.093,COPPER,8)
    for x in (-6.849,6.849):
        deck(x,4.38,0,5.19,3.17,5.69,.93,COPPER)
        deck(x,7.28,0,5.45,.377,6.06,1.,IVORY)
        gallery(x,7.67,-2.71,5.41,BRASS)
        for j in range(3):
            u=x+.748*j-.748
            T((u,7.52,1.48),(u,8.95+.22*j,1.48),.246,BLACK,12)
            T((u,8.86+.22*j,1.48),(u,9.06+.22*j,1.48),.289,RED,12)
        for j in range(3):window(x+(j-1)*1.463,5.89,-2.81,1.053,1.88,7-j,BRASS)
        h=13.23 if x>0 else 16.1
        T((x,5,.7),(x,h,.7),.349,IRON,13,.101)
        for j in range(5):
            y=h-.72*j
            T((x-1.49,y,.7),(x+1.49,y,.7),.072,BRASS,8)
        T((x,h,.7),(x,h+.61,.7),.111,STOP,9)
        for j in range(3):cable((x,h-.826*j,.73),(x*1.64,1.46,-3.+.731*j),2.71,.074)
    for r,z,c,t,tilt in [(4.47,0,BLACK,.44,0),(4.19,-.37,BRASS,.173,0),(4.021,-.38,STRIP,.067,0),
                         (3.69,0,BRASS,.157,.791),(3.317,0,JADE,.089,-.487),(2.81,0,BRASS,.074,1.237),(1.86,0,STRIP,.1,0)]:
        hoop(0,7.94,z,r,t,c,tilt)
    for i in range(48):
        a=i*tau/48;u,v=cos(a),sin(a);r=3.294 if i%4==0 else 3.721
        T((u*r,7.94+v*r,-.53),(u*4.241,7.94+v*4.241,-.53),.092 if i%4==0 else .049,AMBER if i%12==0 else BRASS)
    m.sphere((0,7.94,0),(1.47,1.47,1.47),GLASS,32,20)
    for i in range(-2,3):hoop(0,7.94+.46*i,0,(1.52**2-(.46*i)**2)**.5,.034,ICE,pi/2)
    T((0,3.04,0),(0,12.54,0),.085,BRASS,10)
    boxlight(0,3.728,-3.41,3,5.45)
    for i in range(-7,8):
        x=i*1.34
        B(x,4.89,3.22,.061,.91,.061,BRASS)
    T((-9.46,5.79,3.22),(9.46,5.79,3.22),.059,BRASS)


def station(k):
    global m,B,T
    l.start(538+k);m=l.m;T=m.beam;B=m.box
    lifeline(k)
    (railway,powerhouse,ward,observatory)[k]()
    l.finish('Annex'+str(k),'Salvage')


if __name__=='__main__':
    material=ASSETS/'Materials/Littoral/Salvage.xml'
    for path in (material,ASSETS/'Shaders/BLGL/Salvage.shader'):
        if not path.with_suffix(path.suffix+'.meta').exists():meta(path)
    for k in range(4):
        station(k);l.landmark(k)
        for kind in ('Annex','Relic'):
            path=ASSETS/f'Prefabs/Littoral/{kind}{k}.xml'
            model=ET.parse(path).getroot()
            model.find("component/attribute[@name='Material']").set('value','Material;'+ref(material))
            save(model,path)
