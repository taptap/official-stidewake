"""Tidewake hard surface kit. Metres, Y up, bow faces +Z."""
from mesh import *
from math import sin,cos,pi,tau
import random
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
def wheel():
    begin()
    def pt(a,r,z):return (r*cos(a),r*sin(a),z)
    def arc(a,b,r,t,z,d,mat):
        m.ringwall([[pt(q,k,f) for q,k in [(a,r),(b,r),(b,r+t),(a,r+t)]] for f in [z,z+d]],mat)
    # Broken tidal harvester. Service decks, floating outer shoes, rims and cable shrouds
    for j in range(-12,84):
        if j in (12,13,14,15,16,17,18,19,20,21,22,23,24,25):continue
        a=j*tau/140;b=(j+1)*tau/140
        arc(a,b,115,15,-6,12,'iron')
        arc(a,b,111,3,-3,6,'nickel')
        for f in [-1,1]:
            arc(a+.001,b-.001,117,11,6*f,2*f,pick(['bone','ash','ash','iron']))
            arc(a,b,115,1.1,8*f,1*f,'tar')
            arc(a,b,114,.52,8.15*f,.4*f,'aqua')
            arc(a+.002,b-.002,127,2.5,8*f,.7*f,'rust' if j%8<3 else 'bone')
            T(pt(a,116,8*f),pt(b,127,8*f),.44,'iron')
            T(pt(a,116,8*f),pt(a,128,8*f),.35,'nickel')
            for k in range(3):
                p=a+k*.013
                arc(p,p+.009,119,1.6,8*f,1.2*f,'tar')
        if j%5==0:
            arc(a,b,109,25,-10,20,'iron')
            arc(a+.004,b-.004,111,22,-11,22,'flare')
            arc(a+.011,b-.011,113,16,-11.2,22.4,'ash')
            for k in range(7): arc(a+.013,b-.013,114+k*2,.87,-11.4,22.8,'tar')
        if j%7!=2:
            arc(a+.003,b-.002,131,rand(1,5),-5,8,'ash')
            for k in range(3):
                p=a+k*.014
                T(pt(p,130,1),pt(p,rand(135,142),1),.19,'tar')
        if j%7==0:
            T(pt(a,129,-1),pt(a,151,-1),.38,'iron')
            T(pt(a,151,-1),pt(a,152,-1),.49,'red')
            line(pt(a,151,-1),pt(b+.06,132,0),.095,'iron',1)
        if j in [11,26,27,31,46,48,54]:
            for k in range(9):
                p=pt(a,rand(113,131),rand(-6,6))
                line(p,add(p,(rand(-6,6),-rand(8,54),rand(-6,6))),rand(.09,.29),'tar',rand(0,4))
    for i in range(9):
        line(pt(.529,rand(115,132),rand(-7,7)),pt(1.17,rand(115,132),rand(-7,7)),.15,'iron',rand(18,40))
    save('Halo')
