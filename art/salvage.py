"""Flooded civil works. Local origin on the bed, south face looks towards -Z.
Run after nacre.py. Finish codes are shared with Salvage.shader.
"""
from math import cos, sin, pi, tau
import xml.etree.ElementTree as ET
import littoral as l
from mesh import ASSETS, add, mul, unit, cross
from harbour import meta, ref, save

BLACK,IVORY,IRON,BRASS,RED,YELLOW,COPPER,JADE,GLASS,AMBER,ICE,KELP=range(12)
RUST,STRIP,STOP,WARNING=13,14,15,16
LIME,SPONGE,WEED=17,18,19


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


def settle(first,bank,drop,lean=0.):
    # Rotate around the bed, including normals and attached hardware.
    def turn(x,y,z):
        u=x*cos(bank)-y*sin(bank);v=x*sin(bank)+y*cos(bank)
        return u,v*cos(lean)-z*sin(lean),v*sin(lean)+z*cos(lean)
    for i in range(first,len(m.vertices)):
        x,y,z,nx,ny,nz,u,v=m.vertices[i]
        m.vertices[i]=(*add(turn(x,y,z),(0,drop,0)),*turn(nx,ny,nz),u,v)


def turf(p,size,hang=False):
    # Limp, torn kelp fans out at the root before turning into the current.
    for i in range(l.R.randint(5,11)):
        a=i*2.4;h=size*l.r(.27,1.17)
        start=l.pt(p,a,l.r(.02,.21)*size,0,.019)
        l.frond(start,(-1 if hang else 1)*h,h*l.r(.019,.068),a,KELP)


def accrete(k):
    # Choose actual patches of exposed steel by triangle area. Local tangent
    # frames let the shells grow around curved pipes and tilted window ledges.
    import numpy as np
    rng=np.random.default_rng(400+k)
    faces=np.array([i for c,ix in m.groups.items() if c in (1,2,3,4,5,6,7,12,13) for i in ix]).reshape(-1,3)
    triangles=np.asarray(m.vertices)[faces,:3]
    a,b,c=triangles.transpose(1,0,2)
    normal=np.cross(b-a,c-a)
    area=np.linalg.norm(normal,axis=1)
    normal/=np.maximum(area[:,None],1e-9)
    weight=area*(.07+np.maximum(0,normal[:,1]-.75*normal[:,2]))
    for i in rng.choice(len(a),440,p=weight/weight.sum()):
        p=tuple(rng.dirichlet([1.4]*3)@triangles[i]);x,y,z=p
        if y<.12 or abs(x)>11.7 or z>1.8:continue
        if cos(x*1.48+z)+sin(y*2.47-.92*x)+.6*sin(5.41*x+y)<-.18:continue
        n=tuple(normal[i]);u=unit(cross(n,(1,0,0) if abs(n[0])<.88 else (0,0,1)));v=cross(n,u)
        radius=l.r(.06,.22)
        if n[1]>.45 and l.r(0,1)<.32:turf(p,radius*l.r(2.,6.1))
        for j in range(l.R.randint(4,12)):
            s=radius*l.r(.18,.63);angle=2.4*j
            base=add(p,mul(add(mul(u,sin(angle)),mul(v,cos(angle))),.54*radius*j**.5))
            if j%4:
                m.sphere(base,(s,s*l.r(.35,.86),s*.91),l.pick([LIME,WEED,WEED]),6,4)
            else:
                top=add(base,mul(n,s*l.r(.9,1.66)))
                T(add(base,mul(n,-.31*s)),top,s,LIME,7,.47*s)
                T(top,add(top,mul(n,.042*s)),s*.279,BLACK,6)


def inspection(x,y,z,w,k):
    fillet(x,y,z,w,w,.063,.027,28+k)
    for a in (-1,1):
        for b in (-1,1):
            u=x+a*.438*w;v=y+b*.441*w
            T((u,v,z),(u,v,z-.062),.029,BRASS,6)


def utility(x,y,z,c):
    # Bulkhead light in a rain hood with a wire cage.
    fillet(x,y,z,.683,.246,.188,.08,IRON)
    fillet(x,y,z-.114,.557,.142,.078,.063,c)
    B(x,y+.124,z-.078,.78,.043,.37,RUST)
    for i in range(-2,3):B(x+.115*i,y-.09,z-.168,.014,.18,.028,IRON)


def window(x,y,z,w,h,tile,trim):
    s=1 if z>0 else -1
    r=min(w,h)*.095
    fillet(x,y,z,w+.167,h+.167,.139,r+.071,trim)
    fillet(x,y,z+s*.075,w+.093,h+.093,.081,r+.043,BLACK)
    fillet(x,y,z+s*.116,w,h,.023,r,20+tile)
    B(x,y+h*.181,z+s*.149,w,.041,.046,IRON)
    B(x,y-h*.5-.083,z+s*.074,w+.23,.048,.21,trim)
    if w>1.72:B(x,y-h*.5,z+s*.138,.041,h,.057,IRON)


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
            T((u,y+.82,front),(u,y+.93,front),.063,RUST,8)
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
                T(pts[i],add(mul(pts[i],.77),mul(pts[i+1],.23)),.16,YELLOW,9)
    for side in (-1,1):
        cable((3*side,23,1.25),(side*8.2,5.46,1.2),2.29,.043)
        for z in (-1.87,1.87):
            x=side*6.3
            T((x,-.65,z),(x,4,z),.446,IRON,12)
            for y in (.5,2.38):T((x,y,z),(x,y+.213,z),.591,RUST,14)
            T((x,.52,z),(x-side*2.51,3.22,z),.184,RUST)
    for j in range(3):cable((-5,3.5,-2+j*.19),(5,3.29,-2.28+j*.12),1.17+.311*j,.072)


def railway():
    first=len(m.vertices)
    for x in (-6.35,6.35):
        deck(x,1.13,0,5.19,1.18,4.68,.49,IRON)
        for side in (-1,1):
            for u in (x-1.46,x+1.46):
                for r,z,c in ((.909,2.33,BLACK),(.68,2.51,IRON),(.239,2.62,BRASS)):
                    T((u,1.76,side*(z-.22)),(u,1.76,side*z),r,c,24)
            B(x,1.61,2.57*side,3.4,.234,.183,RUST)
    for y,w,h,d,c in [(2.51,20.13,.453,5.93,BLACK),(2.93,20.62,.26,5.76,RUST),
                      (6.87,20.91,.32,6.11,RED),(7.16,20.67,.47,5.82,IRON),(7.55,19.76,.22,4.2,COPPER)]:
        deck(0,y,0,w,h,d,1.34,c)
    # A torn-open bay reveals a row of seats, overhead grab rings and the far wall.
    for x in (-9.99,9.99):deck(x,3.15,0,.62,3.76,4.78,.294,IVORY)
    for x in (2.01,2.94,3.87,4.8):
        B(x,3.15,-.42,.108,.61,.61,IRON)
        fillet(x,3.81,-.42,.898,.21,.96,.1,JADE)
        fillet(x,4.22,.028,.884,1.164,.17,.13,JADE)
        T((x,6.86,-1.41),(x,6.32,-1.41),.031,BLACK,7)
        hoop(x,6.15,-1.41,.173,.027,IVORY)
    for x in (1.24,5.37):T((x,3.09,-2.46),(x,6.91,-2.21),.069,BRASS)
    for i in range(4):
        cable((1.13,6.81,-2.79+i*.151),(4.92,6.81,-2.74+i*.261),l.r(.49,2.6),l.r(.015,.051))
    for i in range(15):
        x=1.02+i*.303
        tip=(x+.198,4.33+l.r(-.99,.21),-2.82-l.r(0,.55))
        m.polygon([(x,3.12,-2.892),tip,(x+.312,3.12,-2.892)],RED if i%4 else RUST)
        if i%3==1:turf(tip,.51)
    for s in (-1,1):
        for x,w in ([(-4.47,11.04),(7.68,4.65)] if s<0 else [(0,19.98)]):
            B(x,3.09,s*2.74,w,1.47,.27,RED)
            B(x,4.53,s*2.74,w,2.38,.24,IVORY)
            for y in (3.27,3.4,4.43,6.64):B(x,y,s*2.883,w,.042,.084,IRON if y<4 else BRASS)
            for j in range(int(w/.82)):
                B(x-w*.5+.7+j*.82,3.51,s*2.878,.026,.88,.027,RUST)
        for i,x in enumerate((-8.25,-4.33,-2.18,0,2.18,4.33,8.25)):
            if s<0 and i in (4,5):continue
            window(x,5.511,s*2.89,1.56 if abs(x)>7 else 1.772,1.719,(6,3,0,5,1,2,4)[i],IRON)
            for v in range(6):
                m.sphere((x-.78+v*.312,4.17,s*2.916),(.034,.034,.038),BRASS,6,4)
        for x in (-6.37,6.37):
            fillet(x,4.951,s*2.889,1.871,3.812,.173,.24,RED)
            for j in (-1,1):
                u=x+.431*j
                fillet(u,4.96,s*3.009,.822,3.38,.081,.09,IRON)
                window(u,5.53,s*3.073,.492,1.271,6,BRASS)
            for v in range(3):B(x,2.51+v*.196,s*(3.59-v*.217),2.09,.1,.484,WARNING if v==0 else IRON)
        for x in (-9.23,9.23):
            for i in range(3):
                y=3.52+.295*i
                T((x,y,s*2.37),(x,y,s*2.96),.119,GLASS if i==1 else BRASS,12)
    for x in (-7.38,-2.47,7.38):
        deck(x,7.72,.04,3.07,.621,2.74,.37,JADE)
        for i in range(13):B(x-1.25+.205*i,8.32,.04,.109,.073,2.01,IRON)
    inspection(-.43,3.87,-2.941,.87,0)
    utility(-2.21,6.69,-2.974,AMBER)
    for x in (-8.8,-6.1,-1.4,.67,1.06,5.3,6.2,7.9,8.8):
        turf((x,7.44,-2.88),l.r(.52,2.01),True)
        turf((x,7.63,-2.71),l.r(.36,1.79))
    settle(first,-.142,-.51,.059)
    # A single upright carries the clock. The opposite cantilever has folded in.
    for side,h in ((-1,11.68),(1,6.37)):
        x=side*10.91
        for z in (-3.41,-1.41):
            T((x,-.32,z),(x,h,z),.213,IRON,12)
            for y in (.5,h*.67,h-.51):T((x,y,z),(x,y+.14,z),.292,BRASS,12)
            T((x,h-3.1,z),(x-side*3.19,h,z),.14,RUST)
            for j in range(10 if side<0 else 7):
                u=x+side*(1.53-j*.94);v=u-side*.94
                T((u,h,z),(v,h,z),.103,IRON)
                T((u,h+.59,z),(v,h+.59,z),.116,RUST)
                T((u,h,z),(v,h+.59,z),.057,IRON)
                if z< -3:
                    T((u,h+.59,z),(u,h+.59,-1.41),.061,IRON)
                    if j<5:B(u-.27*side,h+.62,-2.57,.99,.089,3.28,COPPER)
                    if j in (0,2,3,6):turf((u,h,z),l.r(.99,3.41),True)
        T((x,h+.61,-3.41),(x,h+.61,-1.41),.14,RUST)
    for j in range(4):
        cable((-4.02,11.72,-3.36+.17*j),(9.72,6.46,-3.36+.23*j),l.r(1.16,3.4),l.r(.025,.055))
    x,y,z=-7.54,9.81,-3.84
    for u in (x-.42,x+.42):T((u,y,-3.61),(u,11.86,-3.42),.071,IRON)
    T((x,y,-3.24),(x,y,z),1.083,IRON,44)
    fillet(x,y,z,2.,2.,.043,.999,32)
    hoop(x,y,z-.031,1.019,.083,BRASS)
    for u,v in ((-.742,.241),(.106,.55)):
        T((x,y,z-.079),(x+u,y+v,z-.079),.037,BLACK,7)
    T((x,y,z),(x,y,z-.135),.096,BRASS,11)
    turf((x+.61,y+.81,z),.59,True)
    for z in (-5.35,-6.91):
        T((-24,1.19,z),(6,.49,z),.093,IRON,8)
        T((6,.49,z),(19,-.39,z+.91),.101,RUST,8)
        T((-24,1.03,z),(6,.33,z),.123,RUST,8)
    for i in range(-22,12):
        if i not in (-7,-4,5,6):B(i,.491-i*.023,-6.13,.31,.19,2.94,12)


def intake(x,y,z,r):
    T((x,y,z+1.06),(x,y,z),r,IRON,40)
    T((x,y,z),(x,y,z-.07),r*.883,BLACK,40)
    for a,w,c in ((.97,.058,YELLOW),(.86,.032,BRASS),(.238,.033,RUST)):
        hoop(x,y,z-.109,a*r,w*r,c)
    for i in range(13):
        if i in (1,9):continue
        a=i*tau/13
        def pt(v,u):return (x+r*v*cos(a+u+.604*v),y+r*v*sin(a+u+.604*v),z-.162-.57*u+.04*v)
        rows=[[pt(j*.074+.178,u) for u in (0,.12,.25)] for j in range(4 if i in (0,10) else 10)]
        l.ribbon(rows,IRON if i%3 else RUST,True)
        l.tube([row[2] for row in rows],[.023]*len(rows),BRASS)
    T((x,y,z),(x,y,z-.439),r*.21,IRON,18,.36)
    T((x,y,z-.42),(x,y,z-.481),.19,BRASS,8)
    for j in range(5):hoop(x,y,z-.51,(.43+j*.106)*r,.022,IRON,0,1.12,4.71-.11*j)
    for i in range(24):
        a=i*tau/24
        u,v=x+.957*r*cos(a),y+.957*r*sin(a)
        T((u,v,z-.181),(u,v,z-.321),.063,IRON,6)
        if i%3==0 and i:T((u,v,z-.199),(x+.34*cos(a),y+.34*sin(a),z-.523),.043,RUST)
        if i in (6,8,10,11,16):turf((u,v,z-.24),l.r(.47,1.78),True)


def powerhouse():
    deck(0,2.13,0,19.3,1.092,6.13,.45,IRON)
    deck(0,3,0,18.22,3.41,5.87,.71,YELLOW)
    for x in (-8.52,8.52):
        first=len(m.vertices)
        h=8.72 if x>0 else 12.15
        T((x,.17,0),(x,h,0),1.92,IRON,24)
        for i in range(10):
            y=.42+(h-.78)*i/9
            T((x,y,0),(x,y+.28,0),2.061,YELLOW if i in (2,6,7,9) else RUST,26)
            if i in (5,8):T((x,y+.286,0),(x,y+.398,0),1.994,IVORY,26)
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
        for j in range(8):turf((x+.81*cos(j),h,-1.47+.26*sin(j)),l.r(.53,2.04),j%2==0)
        if x>0:settle(first,-.244,.24,.072)
    intake(-3.56,4.44,-3.292,2.427)
    # Empty motor cradle: four bolts, shaft and the remains of a cable loom.
    fillet(.21,4.54,-3.04,2.38,3.34,.28,.18,IRON)
    for y in (3.34,5.74):
        for x in (-.61,1.04):T((x,y,-3.03),(x,y,-3.31),.122,BRASS)
    T((.21,4.47,-3.18),(.21,4.47,-3.53),.782,BLACK,24)
    T((.21,4.47,-3.51),(.29,4.34,-4.01),.264,IRON,12)
    hoop(.21,4.47,-3.51,.78,.133,RUST,0,.42,5.61)
    for j in range(5):cable((.21,4.48,-3.53),(3.49+j*.17,6.72,-3.18),1.68+.27*j,.05)
    deck(-2.57,6.281,.0,7.683,2.21,4.62,.46,IRON)
    deck(-2.57,8.43,0,8.15,.27,5.08,.39,WARNING)
    for j in range(4):window(-5.29+j*1.79,7.37,-2.36,1.423,1.34,(4,7,1,6)[j],IRON)
    for j in range(5):
        x=1.63+j*1.07
        T((x,1.22,-2.89),(x,7.21,-2.89),.424,BRASS if j%2 else IRON,11)
        for y in (2.94,4.97,6.71):T((x,y,-2.89),(x,y+.319,-2.89),.493,WARNING if j%2 else RUST,12)
    inspection(4.81,5.94,-3.37,1.24,1)
    utility(-1.69,8.28,-2.482,AMBER)
    for j in range(3):cable((-8.21,11.49,-1.94),(-2.91,8.68,-2.86),1.64+.38*j,.042)
    gallery(-2.6,8.67,-2.44,8.62,YELLOW)
    gallery(3.92,3.56,-3.63,5.96,BRASS)
    for i in range(7):
        x=-5.34+i*.98
        l.tube([(x,8.45,-.11),(x,9.09,-.11),(x,9.32,.28),(x,9.32,2.68),(x,8.39,2.87)],
               [.217]*5,IRON if i%2 else RED,8)
    for y in (3.04,3.83,4.38):
        T((-9.83,y,-3.663),(-6.37,y,-3.663),.098,BRASS,8)
    B(2.82,2.287,-3.124,6.12,.257,.269,WARNING)


def ward():
    # One ward has settled into the reef and lost the roof of its sunroom.
    for x in (-7.01,7.01):
        first=len(m.vertices)
        for y,h,r,c in ((.12,3.2,2.47,IRON),(2.61,3.27,2.893,IVORY),(5.76,3.51,2.46,GLASS),(9.22,.47,2.74,JADE)):
            if x<0 and y>5:continue
            T((x,y,0),(x,y+h,0),r,c,36)
        if x>0:m.sphere((x,9.57,0),(2.669,1.327,2.669),IVORY,32,12)
        for i in range(16):
            a=tau*i/16
            u=x+2.515*cos(a);v=2.515*sin(a)
            h=9.52 if x>0 else l.r(6.53,9.77)
            T((u,5.78,v),(u,h,v),.061,JADE)
            if i%3==0:turf((u,h,v),l.r(.61,2.1),True)
            if x<0:turf((u,5.81,v),l.r(1.46,3.71))
        for y in (3.23,5.3,5.96,8.45,9.63):
            if x>0 or y<6:hoop(x,y,0,2.91 if y<=5.96 else 2.536,.082,RED if y==5.3 else COPPER,pi/2)
        window(x,4.398,-2.91,1.846,1.318,4,COPPER)
        if x<0:settle(first,.215,.39,-.135)
    for y,h,w,d,c in ((2.,.62,14.3,6.02,COPPER),(2.55,4.98,12.91,5.89,IVORY),(7.37,.519,13.46,6.48,JADE)):
        deck(0,y,0,w,h,d,1.01,c)
    for i,x in enumerate((-4.17,-2.12,.0,2.12,4.17)):
        window(x,5.41,-2.96,1.698,2.683,(6,4,7,1,2)[i],JADE)
    def vault(j,a):
        return (5.49*cos(a*pi/32),7.86+4.48*sin(a*pi/32),-2.57+.89*j)
    for j in range(7):
        for a,b in ([(0,18-j),(24+j,32)] if j<3 else [(0,32)]):
            l.tube([vault(j,i) for i in range(a,b+1)],[.095]*(b-a+1),JADE,8)
        if j==6:break
        for a in range(0,32,4):
            if a>=16 and j<3:continue
            if l.r(0,1)<.63:l.ribbon([[vault(j,i),vault(j+1,i)] for i in range(a,a+5)],GLASS)
    for a in range(0,33,4):T(vault(3 if 16<a<28 else 0,a),vault(6,a),.059,COPPER)
    for a in (4,8,12,15,25,28):
        p=vault(0,a)
        T((p[0],7.83,p[2]),p,.049,IVORY)
        turf(p,l.r(.74,2.47),True)
    for j in range(4):cable(vault(0,15),vault(0,27),1.18+.5*j,.033)
    for j in range(16):turf((l.r(-5,4),7.81,l.r(-2.93,1.78)),l.r(1.35,4.13))
    # Enamel emblem on the shuttered bay. Oxygen flasks sit under a pipe header.
    fillet(-2.12,5.41,-3.16,1.79,2.74,.08,.084,IVORY)
    fillet(-2.12,5.58,-3.213,1.71,1.71,.031,.062,33)
    inspection(4.03,3.16,-3.01,.98,2)
    utility(2.09,7.11,-3.06,AMBER)
    for i in range(4):
        x=-5.99+.54*i
        T((x,2.13,-3.34),(x,4.01,-3.34),.231,IVORY,14)
        m.sphere((x,4.01,-3.34),(.231,.197,.231),JADE,14,7)
        T((x,4.01,-3.34),(x,4.46,-3.34),.071,BRASS)
    for h in (2.29,3.49,4.47):B(-5.19,h,-3.34,2.29,.091,.534 if h<4 else .134,IRON)
    gallery(3.62,3.86,-3.35,6.11,JADE)
    for i in range(12):
        x=1.04*i-5.72
        B(x,7.35,-3.37,.067,.512,.43,COPPER)
        if i in (0,1,2,9,10):turf((x,7.43,-3.535),l.r(.69,2.24),True)
    B(0,7.64,-3.56,11.65,.154,.096,RED)


def observatory():
    # Deep-keel receiver with a fractured reflector and a bent mast.
    m.ringwall([level(0,.1,0,14.,2.,.72),level(0,3.4,0,19.7,6.37,1.08),level(0,4.5,0,20.12,6.64,1.11)],IRON)
    deck(0,4.36,0,20.45,.41,6.82,1.14,BRASS)
    for i in range(-7,8):
        x=i*1.097
        T((x,2.276,-2.21),(x,2.276,-2.568),.317,BLACK,18)
        hoop(x,2.276,-2.571,.286,.065,BRASS)
        T((x,2.276,-2.571),(x,2.276,-2.583),.213,GLASS,18)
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
        for j in range(3):window(x+(j-1)*1.463,5.89,-2.87,1.053,1.88,(7,1,2)[j] if x<0 else 6-j,IRON)
        h=9.87 if x>0 else 15.71
        T((x,5,.7),(x,h,.7),.349,IRON,13,.101)
        for j in range(2 if x>0 else 5):
            y=h-.72*j
            T((x-1.49,y,.7),(x+1.49,y,.7),.054,BRASS,8)
            T((x,y-.67,.7),(x+1.42,y,.7),.039,IRON)
        if x>0:T((x,h,.7),(x+3.91,h-1.14,1.22),.164,IRON,10,.063)
        else:T((x,h,.7),(x,h+.24,.7),.078,STOP,9)
        for j in range(3):cable((x,h-.826*j,.73),(x*1.46,.13,-2.04+.731*j),1.53,.036)
        for j in range(5):turf((x-2.01+.47*j,7.47,-2.97),l.r(1.29,3.28),True)
    inspect_y=3.72
    inspection(-2.37,inspect_y,-3.36,1.19,3)
    utility(-6.85,7.07,-2.97,AMBER)
    T((0,4.41,1.28),(0,8.53,1.28),.91,IRON,24,.67)
    T((0,5.26,1.28),(0,5.92,1.28),1.13,RUST,24)
    # Same parabolic section for the panels, ribs and backing truss. The feed
    # hangs on a tripod at the focus, clear of the missing upper sector.
    axis=unit((-.616,.448,-.73));right=unit(cross(axis,(0,1,0)));up=cross(right,axis)
    def dish(i,r,d=0.):
        a=i*tau/24
        radial=add(mul(right,r*cos(a)),mul(up,r*sin(a)))
        return add((0,8.33,.61),add(radial,mul(axis,r*r/13+d)))
    T(dish(0,0,-1.),dish(0,0,.38),.79,IRON,32)
    for i in range(24):
        stop=4 if i in (6,7) else 9
        arc=[dish(i,j*.49) for j in range(stop+1)]
        l.tube(arc,[.073]*len(arc),IRON,7)
        for j in range(1,stop):
            r=j*.49
            if j in (2,5,8):
                T(dish(i,r,-.41),dish(i+1,r,-.41),.046,RUST)
                T(dish(i,r,-.41),dish(i,r),.037,IRON)
                T(dish(i,r,-.41),dish(i+1,r),.028,IRON)
            if j>=3 and (5<=i<=8 or (i in (0,1,10,18,19) and j>=6)):continue
            m.face(dish(i,r),dish(i+1,r),dish(i+1,r+.478),dish(i,r+.478),IVORY if i%5 else JADE)
        if i not in (5,6,7):T(arc[-1],dish(i+1,4.41),.094,IRON)
        if i in (2,10,18):T(dish(i,3.92),dish(0,0,3.25),.063,IRON)
        if i in (4,8,9,10,11,16,21):turf(arc[-1],l.r(.58,1.96),True)
    T(dish(0,0,2.94),dish(0,0,3.33),.45,BLACK,20,.26)
    T(dish(0,0,3.31),dish(0,0,3.67),.243,BRASS,16)
    cable(dish(0,0,3.49),dish(12,4.41),2.44,.058)
    for i in range(-7,8):
        x=i*1.34
        B(x,4.89,3.22,.061,.91,.061,BRASS)
    T((-9.46,5.79,3.22),(9.46,5.79,3.22),.059,BRASS)


def station(k):
    global m,B,T
    l.start(538+k);m=l.m;T=m.beam;B=m.box
    lifeline(k)
    (railway,powerhouse,ward,observatory)[k]()
    # Drifted scree and growth against the footings, outside the fairway.
    for i in range(38):
        x=l.r(-11.9,11.9);z=l.r(-4.32,-2.41);size=l.r(.25,1.52)
        if abs(x)<3.52:size*=.47
        p=(x,l.bed(x,z)-.29*size,z)
        l.rimrock(p,size,size,size*.78,i,12,9)
        if i%3:turf(add(p,(0,size*.91,0)),l.r(.72,1.68))
        else:l.table(add(p,(0,size*.71,0)),size*.81,size*.43,SPONGE)
    accrete(k)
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
