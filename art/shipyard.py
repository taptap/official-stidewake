"""Tidewake hard surface kit. Metres, Y up, bow faces +Z."""
from mesh import *
from math import sin,cos,pi,tau
import random
import erosion
R=random.Random(771)
rand=R.uniform
pick=R.choice
(ASSETS/'Models').mkdir(exist_ok=True)
catalog={}
def begin():
    global m,B,T,S
    m=Mesh()
    B=m.box; T=m.beam; S=m.sphere
def save(key):
    catalog[key]=m.save(key)
def cham(x,y,z,w,d,r):
    a,b=x-w/2,x+w/2;c,e=z-d/2,z+d/2
    return [(a+r,y,c),(b-r,y,c),(b,y,c+r),(b,y,e-r),(b-r,y,e),(a+r,y,e),(a,y,e-r),(a,y,c+r)]
def slab(x,y,z,w,h,d,r,mat,bevel=0):
    v=bevel
    levels=[cham(x,y,z,w,d,r),cham(x,y+h,z,w,d,r)]
    if v: levels=[cham(x,y,z,w-2*v,d-2*v,r*.85),cham(x,y+v,z,w,d,r),cham(x,y+h-v,z,w,d,r),cham(x,y+h,z,w-2*v,d-2*v,r*.85)]
    m.ringwall(levels,mat)
def drum(x,y,z,r,h,mat,n=20,end=None):
    T((x,y,z),(x,y+h,z),r,mat,n,end)
def line(a,b,r,mat,sag=0,N=10):
    p=a
    for j in range(1,N+1):
        t=j/N;q=add(add(a,mul(minus(b,a),t)),(0,-4*t*(1-t)*sag,0))
        T(p,q,r,mat,5);p=q
def deck(x,levels,mat):
    rings=[]
    for y,w,stern,bow in levels:
        rings.append([(x+u*w,y,stern+(bow-stern)*v) for u,v in [(-.78,0),(.78,0),(1,.045),(1,.68),(.66,.89),(.2,1),(-.2,1),(-.66,.89),(-1,.68),(-1,.045)]])
    m.ringwall(rings,mat)
def fin(a,b,c,d,mat):
    m.face(a,b,c,d,mat);m.face(d,c,b,a,mat)
def bay(x,y,z,w,h,d,mat):
    # Offset each window's U range by an even integer. Leave 0..1 for plain
    # glass and narrow running lights, which share these materials.
    first=len(m.vertices)
    B(x,y,z,w,h,d,'portlight' if mat=='warm' else mat)
    if mat=='moss':return
    room=round(3*x+5*z+7*y)%8
    for i in range(first,len(m.vertices)):
        *p,u,v=m.vertices[i]
        m.vertices[i]=(*p,u+2*(1+room),v)
def stencil(x,y,z,w,h,rect):
    left,top,right,bottom=rect
    m.polygon([(x-w/2,y,z),(x-w/2,y+h,z),(x+w/2,y+h,z),(x+w/2,y,z)],'transfers',
              [(u/2048,v/1024) for u,v in ((left,bottom),(left,top),(right,top),(right,bottom))])
def insignia(x,y,z,s,mat):
    for i in (-1,1):
        B(x,y-s*.1,z,s*.72,s*.2,.016,mat)
        B(x,y-s*.36,z,s*.2,s*.72,.017,mat)
def vessel():
    begin()
    deck(0,[(-1,1.05,-3.2,3.8),(.35,1.64,-3.5,4.7),(.73,1.67,-3.45,4.85)],'iron')
    deck(0,[(.73,1.68,-3.45,4.85),(.86,1.68,-3.45,4.85),(.94,1.6,-3.4,4.72)],'bone')
    for i in [-1,1]:
        x=i*1.8
        deck(x,[(-.78,.29,-4.2,3.65),(.32,.66,-4.4,4.9),(.53,.71,-4.35,5)],'tar')
        deck(x,[(.52,.71,-4.36,5),(.66,.71,-4.36,5)],'bone')
        deck(x,[(.65,.71,-4.36,5),(.99,.65,-4.28,5.05),(1.14,.5,-4.12,4.98)],'flare')
        for j in range(4):
            z=-3.4+j*1.65
            slab(x,1.13,z,1.01,.095,1.56,.13,'rust',.03)
            slab(x,1.21,z,.95,.05,1.49,.10,'flare')
            for side in [-1,1]:
                for end in [-1,1]: drum(x+side*.37,1.25,z+end*.62,.034,.02,'tar',8)
        for j in range(9):
            B(x,1.26,-3.93+j*.126,.53,.022,.072,'tar')
        # Thermal housing, stepped induction nozzles and ceramic vanes
        for z,r,d,c in [(-3.94,.58,.53,'iron'),(-4.39,.52,.23,'nickel'),(-4.58,.48,.18,'tar'),(-4.78,.39,.04,'aqua'),(-4.83,.32,.02,'iron'),(-4.86,.21,.03,'cyan')]:
            T((x,.48,z),(x,.48,z-d),r,c,24)
        for j in range(10):
            u=j*tau/10
            T((x,.48,-4.91),(x+.29*cos(u),.48+.29*sin(u),-4.86),.023,'iron')
        for a in [-1,1]:
            T((x+.39*a,1.27,-2.74),(x+.39*a,1.27,-.58),.039,'nickel')
        for z in (-2.3,-1.9,-.7):
            slab(x,1.25,z,.93,.13,.115,.045,'tar',.02)
        T((x,1.47,-2.65),(x,1.47,-.45),.225,'bone',16)
        for z in [-2.43,-.69]:
            T((x,1.47,z),(x,1.47,z+.14),.245,'tar',16)
        T((i*2.32,1.18,-2.33),(i*2.32,1.18,1.85),.048,'nickel')
        for z in [-2.3,-.2,1.85]:
            T((i*2.32,1.19,z),(i*2.32,.86,z+.18),.038,'tar')
        for z in [-1.63,1.26]:
            T((i*.8,1.3,z),(i*1.41,1.34,z),.14,'tar')
        B(x,1.03,-4.26,.74,.078,.08,'red')
    slab(0,.9,-2.23,2.35,.16,2.61,.21,'iron')
    for j in range(22): B(0,1.05,-3.28+j*.091,2.08,.04,.05,'nickel')
    # Raised bridge with panoramic smoked glazing, window pillars and visor
    for low,high,mat in [((.92,2.32,4.3,.47),(1.66,2.17,3.87,.52),'bone'),((1.66,2.19,3.89,.52),(2.45,1.81,2.54,.35),'glass'),((2.45,1.96,2.8,.35),(2.61,1.74,2.55,.34),'flare')]:
        rings=[cham(0,y,z,w,d,.38) for y,w,d,z in (low,high)]
        m.ringwall(rings,mat)
        if mat=='glass':
            for a,b in zip(*rings): T(a,b,.057,'iron')
            for i in [-1,1]: T((1.1*i,1.65,.46),(.91*i,2.45,.35),.063,'tar')
    slab(0,2.6,.46,1.4,.09,1.8,.19,'bone')
    for i in [-1,1]:
        T((.83*i,1.08,-1.91),(.96*i,2.72,-.94),.069,'iron')
        T((1.29*i,1.23,-.42),(.96*i,2.72,-.94),.066,'iron')
        slab(i*.71,2.78,-.94,.49,.19,.23,.065,'tar')
        B(i*.71,2.82,-1.068,.4,.086,.035,'red' if i==-1 else 'aqua')
        T((i*.9,2.71,-.98),(i*1.14,3.63+.7*i,-1.23),.025,'tar',7,.009)
        for z in [-2.27,-2.92]:
            slab(i*.47,1.09,z,.86,.48,.59,.06,'ochre',.04)
            for k in [-1,1]: B(i*.47+.29*k,1.08,z,.064,.51,.61,'tar')
        B(i*.49,1.54,-1.47,.45,.055,.12,'cyan')
    T((-1.04,2.73,-.94),(1.04,2.73,-.94),.09,'tar')
    drum(0,2.69,-.91,.11,.88,'nickel')
    drum(0,3.44,-.91,.34,.16,'bone')
    drum(0,3.61,-.91,.09,.14,'amber')
    slab(0,1.09,-1.66,1.06,.73,.27,.06,'flare',.04)
    insignia(0,1.45,-1.81,.67,'bone')
    for i in [-1,1]:
        T((i*.97,1.15,2.3),(i*.58,1.49,3.85),.037,'nickel')
        T((i*.58,1.49,3.85),(i*.58,.93,3.85),.032,'iron')
    save('Petrel')

def overhang(p,width,drop,seed):
    """Root mats caught on a ledge, trailing into the prevailing wind."""
    rng=random.Random(seed)
    for i in range(15):
        x=(i/14-.5)*width
        u=rng.uniform(.18,1)*(.35+.65*cos(2.7*x/width))
        h=drop*u
        r=width*rng.uniform(.044,.124)
        a=add(p,(x,r*.44,rng.uniform(-.6,.6)))
        if i%2==0:
            S(a,(r*1.97,r*.92,r*1.31),'undergrowth',8,5)
        b=a
        for j in range(1,7):
            t=j/6
            c=add(a,(h*t*t*.093+r*.33*sin(9*t+i),-h*t,-r*sin(3*t)))
            w=r*(1.21-t)
            if i%3==0:T(b,c,r*.051,'tar',4,.018)
            m.face(add(b,(-w,0,w*.41)),add(b,(w,0,-w*.41)),add(c,(w*.54,0,w*.25)),add(c,(-w*.47,0,0)),
                   'undergrowth' if j<4 else 'needles')
            b=c

def bearing(side):
    # The arch leans nine degrees. Its two concrete shoes, tide gauges and
    # lamp rooms are level, centred on the existing navigation exclusions.
    x=side*101
    erosion.caisson(m,cham(x,-13,0,26,25,5),3.3,631+side)
    slab(x,3.13,0,26.8,1.07,25.8,4.94,'iron',.097)
    erosion.collar(m,cham(x,2.98,0,27,26,5),4.12,927+side)
    slab(x+side*1.8,4.2,0,20,8.5,20,3,'breakstone',.72)
    for f in (-1,1):
        for i in range(-3,4):
            X=x+2.53*i
            drum(X,-2,12.48*f,.61,5.3,'tar',9)
            drum(X,1.98,12.48*f,.63,.45,'ochre',9)
        for i in (-1,1):
            T((x+10*i,4,10*f),(x+7*i+3*side,17,6*f),1.13,'ash',8)
    slab(x,6.7,-11.3,17.8,.68,5.6,1,'iron',.14)
    slab(x,7.38,-11.26,13,3.3,4.5,.48,'ochre',.12)
    slab(x,10.68,-11.32,14.6,.46,5.5,.6,'ash',.11)
    for k in range(-4,5):
        bay(x+1.36*k,8.44,-13.57,1.16,1.49,.21,'portlight' if k not in (-3,-2,3) else 'glass')
        T((x+k*2,7.3,-14),(x+k*2,8.44,-14),.062,'nickel')
    for y in (7.83,8.42):T((x-8,y,-14),(x+8,y,-14),.068,'nickel')
    B(x,8.24,-13.71,12.9,.23,.32,'iron')
    B(x,9.64,-13.7,12.6,.083,.11,'iron')
    B(x,10.07,-13.79,12.7,.15,.53,'rust')
    # Tide ladder from the bumpers to the signal deck, with a landing cage.
    for i in (-1,1):
        drum(x+side*7.59+i*.51,1.38,-14.16,.081,6.81,'ochre',7)
        T((x+side*7.59+i*.51,3.3,-12.63),(x+side*7.59+i*.51,3.3,-14.2),.1,'iron')
    for j in range(16):B(x+side*7.59,1.65+j*.345,-14.18,1.04,.087,.11,'nickel')
    slab(x-side*8.1,4.17,-8.47,5,2.59,4.71,.41,'iron',.17)
    for j in range(3):
        B(x-side*8.26,4.59+j*.52,-10.83,3.71,.23,.43,'rust')
        line((x-side*8.64,6.91,-12.2),(x-side*11.64,4.12,-5+j),.134,'tar',2,7)
    B(x,5.09,-10.34,9.43,.32,.86,'tar')
    stencil(x,6.79,-14.14,3.21,.51,(351,811,680,895))
    for k in (-1,1):
        T((x+7*k,4,-10),(x+7*k,6.9,-13.72),.33,'rust')
        B(x+6*k,10.38,-13.93,1.24,.29,.32,'warm')
    # Asymmetric service mast and stayed aerial on the windward corner.
    u=x+4.81*side
    drum(u,11.1,-12.1,.245,10.71,'iron',9,.097)
    for i in (0,1,2):B(u,16.5+1.32*i,-12.1,3.71-.74*i,.16,.17,'bone')
    drum(u,21.8,-12.1,.139,.49,'red',7)
    line((u,20.17,-12.1),(u-10*side,11,-12.33),.049,'tar',.61)
    overhang((x-4*side,11,-13.55),6.5,5.3,side+66)

def wheel():
    from occlusion import bake_structure
    begin()
    def pt(a,r,z):return (r*cos(a),r*sin(a),z)
    def arc(a,b,r,t,z,d,mat):
        # These sectors lie in XY. Unlike a horizontal slab their caps face +/-Z.
        near,far=[[pt(q,k,f) for q,k in ((a,r),(b,r),(b,r+t),(a,r+t))] for f in sorted((z,z+d))]
        m.face(*near,mat);m.face(*reversed(far),mat)
        for i in range(4):m.face(near[i-1],far[i-1],far[i],near[i],mat)
    # Two concentric box chords. The tide ripped the skin off entire bays,
    # exposing the zig-zag web and the insulated bus on the inside edge.
    rng=random.Random(91)
    for j in range(-12,84):
        if 12<=j<26:continue
        a=j*tau/140;b=(j+1)*tau/140
        collar=j%6==1 and j>-10
        bare=-3<=j<=0 or 7<=j<=30 or 40<=j<=44 or 53<=j<=64 or 73<=j<=75
        arc(a,b,111,3.8,-6.6,13.2,'iron')
        arc(a,b,129,3.4,-5.3,10.6,'breakstone')
        if not bare:arc(a,b,114.7,14.5,-5,10,'tar')
        if bare and j%3==0:
            T(pt(a,115,-7),pt(a,129,7),.56,'ash')
            T(pt(a,115,7),pt(a,129,-7),.56,'iron')
        if collar and not bare:arc(a-.004,b+.004,107,29,-10.4,20.8,'iron')
        for f in (-1,1):
            plate=pick(['bone','breakstone','ash','iron'])
            # Narrow running pipes trace the inside face of the main chord.
            if j not in (11,26,27,46,47,68,69,70):
                for z,r in ((3.14,.54),(4.49,.39)):
                    T(pt(a,110.38,f*z),pt(b,110.38,f*z),r,'iron' if z>4 else 'rust',7)
                if j%2==0:T(pt(a,110.31,f*2.41),pt(a,110.31,f*5.28),.77,'ash')
            arc(a,b,113.1,2.1,6.5*f,2.4*f,'ash')
            arc(a,b,128,1.7,5.2*f,2.8*f,'rust')
            T(pt(a,114,7.1*f),pt(b,128,7.1*f),.7,'iron' if j%3 else 'rust',5)
            if not bare:
                arc(a+.001,b-.001,116,11.25,6.4*f,1.62*f,plate)
                arc(a+.002,b-.002,119,5,8*f,.42*f,'tar')
                for k in range(4):arc(a+.004,b-.004,119.6+k*1.21,.45,8.34*f,.44*f,'nickel')
            if j%3==0:
                T(pt(a,114,7.7*f),pt(a,130,7.7*f),.63,'bone',5)
            if j<6 or 30<=j<53 or j>64:
                arc(a+.001,b-.001,113.58,.61,8.82*f,.29*f,'aqua' if j%12 not in (2,3,8) else 'tar')
            if collar and not bare:
                arc(a,b,110,24,10.32*f,1.15*f,'flare')
                arc(a+.007,b-.007,111,18,11.43*f,.65*f,'bone')
                hub=pt((a+b)/2,124,12*f)
                T(hub,add(hub,(0,0,f*1.2)),2.91,'iron',16)
                T(add(hub,(0,0,f*1.2)),add(hub,(0,0,f*1.6)),2.14,'rust',16)
                T(add(hub,(0,0,f*1.6)),add(hub,(0,0,f*2)),1.63,'tar',16)
                for n in range(8):
                    bolt=add(hub,(2.48*cos(n*pi/4),2.48*sin(n*pi/4),f*1.13))
                    T(bolt,add(bolt,(0,0,f*.4)),.236,'nickel',6)
                for k in range(3):arc(a+.008,b-.008,112+k*1.76,.79,12*f,.37*f,'tar')
        if j%7!=2:
            height=rand(1,5)
            if not bare:arc(a+.003,b-.002,132,height,-5,8,'ash')
            for k in range(3):
                p=a+k*.014
                spike=rand(135,142)
                if (bare or j%4==1) and rng.random()<.59:
                    z=rng.uniform(-4,4)
                    T(pt(p,131,z),pt(p+rng.uniform(-.032,.032),spike,z+rng.uniform(-2,2)),rng.uniform(.12,.37),'tar',5,.13)
        if j in (2,3,4,31,32,33,34,43,44,45,52,53,65,66,67,68,69,77):
            T(pt(a,132,-4),pt(a,139,-4),.31,'rust')
            T(pt(a,139,-4),pt(b,132,-4),.22,'iron')
            for z in (-5,-3):T(pt(a,138.7,z),pt(b,138.7,z),.35,'ash')
            T(pt(a,138.7,-5.4),pt(a,138.7,-2.66),.43,'iron')
        if j in (-2,6,31,39,51,67,74):
            T(pt(a,129,-1),pt(a,151,-1),.61,'iron',7,.26)
            T(pt(a,151,-1),pt(a,152,-1),.49,'red')
            for f in (-1,1):line(pt(a,150,-1),pt(a+f*.105,132,0),.14,'iron',1)
        if j in [11,26,27,31,46,48,54]:
            for k in range(9):
                p=pt(a,rand(111,114),rand(-6,6))
                h=rand(-6,6);drop=rand(8,54)
                line(p,add(p,(h+.158*drop,-drop,rand(-6,6))),rand(.09,.26),'tar',rand(0,4))
    for i in range(9):
        r=111 if i%3 else 129
        line(pt(.529,rand(r,r+3),rand(-5,5)),pt(1.17,rand(r,r+3),rand(-5,5)),.2,'iron',rand(18,40))
    # Torn chord ends and cables lean out past the last intact cross-brace.
    for a,sign in ((12*tau/140,1),(26*tau/140,-1)):
        for i in range(34):
            r=rng.choice((113,130))+rng.uniform(-1.7,1.7)
            z=rng.uniform(-5,5);length=rng.uniform(.014,.17)*sign
            T(pt(a,r,z),pt(a+length,r+rng.uniform(-5,4),z+rng.uniform(-3,3)),rng.uniform(.22,.87),'rust' if i%4 else 'ash',5,.13)
    for j in range(84,87):
        a=j*tau/140;b=(j+1)*tau/140
        arc(a,b,111,21,-7,14,'breakstone')
        for f in (-1,1):arc(a,b,114,3,6.9*f,2*f,'iron')
    # Old inspection platforms cling to the inner lip; free air between decks.
    for j in (-7,-6,-5,1,2,3,32,33,34,35,48,49,50,67,68,69,70,71,76,77,78):
        a=j*tau/140;b=(j+1)*tau/140
        arc(a,b,104.6,6.8,-6.7,13.4,'iron')
        arc(a,b,104.1,1,-8,16,'rust')
        for f in (-1,1):
            arc(a+.002,b-.002,106,3.4,6.5*f,.63*f,'bone')
            for k in range(3):
                u=a+.005+k*.012
                arc(u,u+.009,107,1.43,7*f,.41*f,'portlight' if (j+k)%5 in (0,1) else 'glass')
            T(pt(a,104,7.4*f),pt(a,114,9*f),.28,'ash')
    first=len(m.vertices)
    for side in (-1,1):bearing(side)
    for j in (-7,1,3,34,35,48,68,69,76):
        a=(j+.5)*tau/140-pi/20
        x,y=106*cos(a),68+106*sin(a)
        slab(x,y-.36,-7.24,8.4,.51,3.14,.52,'rust')
        for k in (-1,1):T((x+k*3,y,-8.42),(x+4*cos(a),y-2.65,-4),.19,'iron')
        overhang((x,y,-8.66),7.55,10+j%4*3,j+10)
    c,s=cos(pi/20),sin(pi/20)
    for i in range(first,len(m.vertices)):
        x,y,z,u,v,w,a,b=m.vertices[i]
        m.vertices[i]=(c*x-s*(y-68),s*x+c*(y-68),z,c*u-s*v,s*u+c*v,w,a,b)
    bake_structure(m)
    save('Halo')
