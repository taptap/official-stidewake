"""The old shoreline. Marine botanic gardens and the two desalination towers.
Static tangles are indexed in metres. Wind, water and light stay live in UrhoX.
"""
from shipyard import *
import shipyard as kit
from math import sqrt, exp

def start(seed):
    global m,T,B,S
    R.seed(seed);begin();m,T,B,S=kit.m,kit.T,kit.B,kit.S
def mix(p,q,t):
    return add(mul(p,1-t),mul(q,t))
def run(points,r,mat,n=6):
    for p,q in zip(points,points[1:]):T(p,q,r,mat,n)
def point(y,x,z,w,d,theta,angle=0):
    u,v=w*cos(theta),d*sin(theta)
    return (x+u*cos(angle)-v*sin(angle),y,z+u*sin(angle)+v*cos(angle))
def floor(y,x,z,w,d,h,r,mat,n=42,lo=0,hi=tau):
    # Cast concrete terrace plate with bevel and offset reveals along the edge.
    steps=max(5,round((hi-lo)*n/tau))
    def ring(dy,size):
        return [point(y+dy,x,z,w*size,d*size,lo+(hi-lo)*j/steps,r) for j in range(steps+int(hi-lo<6.28))]
    rings=[ring(0,.951),ring(.212*h,1),ring(h*.83,1),ring(h,.963)]
    if hi-lo>6.28:
        m.ringwall(rings,mat)
    else:
        for a,b in zip(rings,rings[1:]):
            for j in range(steps):m.face(a[j],b[j],b[j+1],a[j+1],mat)
        for j in range(steps):
            m.polygon([(x,y,z),rings[0][j],rings[0][j+1]],mat)
            m.polygon([(x,y+h,z),rings[3][j+1],rings[3][j]],mat)
        for k in [0,-1]:fin((x,y,z),rings[0][k],rings[3][k],(x,y+h,z),mat)
def crown(p,w,h,d,tint='needles',density=29):
    # Irregular leaf masses with sprays breaking the silhouette.
    rings=[]
    for j in range(4):
        a=pi*(j/3-.5)
        def tip(i):
            q=i*.69813+.143*j
            r=rand(.73,1.187)*(.081+cos(a))
            return add(p,(w*r*cos(q),h*sin(a)*rand(.71,1.19),d*r*sin(q)))
        rings.append([tip(k) for k in range(9)])
    m.ringwall(rings,'undergrowth')
    for k in range(density):
        a=rand(0,tau);y=rand(-.62,1.08);r=rand(.71,1.215)*sqrt(max(.04,1-y*y*.696))
        base=add(p,(w*.6*r*cos(a),h*y*.88,d*.65*r*sin(a)))
        peak=add(p,(w*1.29*r*cos(a),h*(y+rand(-.23,.65)),d*1.29*r*sin(a)))
        c=mix(base,peak,.55)
        side=(-w*.31*sin(a),rand(-.19,.19)*h,d*.31*cos(a))
        m.face(base,add(c,side),peak,minus(c,side),tint if y>-.07 else 'undergrowth')
def pine(p,h,w=1):
    lean=rand(.18,.42)*w
    stump=add(p,(h*.056,h*.333,-.034*h))
    fork=add(p,(-.086*h,h*.573,.052*h))
    top=add(p,(h*lean,h,-.054*h))
    T(p,stump,h*.073,'bark',7,h*.047)
    T(stump,fork,h*.049,'bark',7,h*.039)
    T(fork,top,h*.041,'bark',7,h*.012)
    for i in range(8):
        a=i*2.39
        b=stump if i<2 else mix(fork,top,(i-2)/6)
        end=add(b,(h*(.43*cos(a)+lean*.619),h*rand(.16,.273),h*.369*sin(a)))
        elbow=add(mix(b,end,.61),(.01,-.055*h,.08*h))
        T(b,elbow,.027*h,'bark',5,.013*h);T(elbow,end,.017*h,'bark',5,.007*h)
        crown(end,.367*h,.134*h,.291*h,'needles' if i<6 else 'tips',36)
    crown(top,.362*h,.132*h,.312*h,'tips',32)
def liana(p,h,w):
    tilt=rand(-.22,.22)
    v=p
    for j in range(8):
        u=(j+1)/8;z=sin(u*5)
        q=add(p,(h*u*u*tilt+w*.24*sin(u*9),-h*u,-.14*w*z))
        width=w*(1-u*.949)
        a=add(v,(-width*.53,.01,.12*width));b=add(v,(width*.6,.01,-.14*width))
        m.face(a,b,add(q,(width*.26,0,.06)),add(q,(-width*.18,.05,.19)),'undergrowth')
        for t in (-1,1):
            tip=add(v,(t*width*.91,-h*rand(.07,.22),-.32*w))
            m.polygon([b if t<0 else a,tip,q],'needles' if j>3 else 'undergrowth')
        v=q
def fringe(p,rad,drop):
    crown(p,rad,rad*.462,rad*.719,'needles',23)
    for i in range(6):
        liana(add(p,(rand(-1,1)*rad,.06,-rand(.26,.66)*rad)),drop*rand(.31,1.19),rad*rand(.18,.39))
def veil(p,h,w):
    # A portion of the elevated channel has given way.
    for k in range(13):
        q=add(p,(w*rand(-.58,.58),rand(-.12,.27),rand(-.72,.64)))
        width=w*rand(.033,.244)
        dx=rand(-.034,.065)*h
        def pos(t,sgn):
            return add(q,(t*t*dx+width*sgn*(.65+t),-h*t*t,-(1-exp(-t*5))*w*.43))
        for j in range(12):
            v=j/12;b=(j+1)/12
            m.polygon([pos(v,-1),pos(v,1),pos(b,1),pos(b,-1)],'outflow',[(0,v),(1,v),(1,b),(0,b)])
def terrace(i):
    # Distinct profiles, constant clearance at the original collision footprints.
    start(742+i)
    H=[82,126][i]
    def loft(v):
        x=(11.27*sin(5.73*v)-8*v if i==0 else 21*sin(v*3.93)-11*v)
        z=sin(v*6.28)*3
        r=15.871+5.2*sin(v*5.89)**2-6.55*v
        return x,z,r,10.51-4.38*v,.04+v*(1.067 if not i else -.971)
    for k in range(-2,int(H/4)):
        v=max(0,k*4/H);y=4*k
        x,z,w,d,r=loft(v)
        floor(y,x,z,w,d,4.19,r,'tidalGlass',32)
        border=1.31 if k%5==2 else .478
        step=3.75 if k%5==2 else 1.3
        if k%5==2 and k>1:
            # Missing sections silhouette cutaways around the atrium.
            floor(y,x,z,w+step,d+step,border,r,'pearl',42,-2.85+k*.842,2.23+k*.842)
            for side in range(7):
                theta=-2.31+k*.842+side*.61
                p=point(y+border,x,z,w+step-.61,d+step-.61,theta,r)
                fringe(p,rand(1.2,2.38),rand(4,13))
                if side in [1,3,6]:pine(p,rand(3.14,6.25))
        else:floor(y,x,z,w+step,d+step,border,r,'pearl' if k%3 else 'ash',32)
        for s in range(18):
            a=s*tau/18
            if (s==8 or s==15) and k>2:continue
            p=point(y,x,z,w,d,a,r);q=add(p,(0,4.045,0))
            T(p,q,.117,'iron',5)
            if k%5==2:T(add(p,(0,1.25,0)),point(y+1.25,x,z,w+3,d+3,a,r),.171,'iron',5)
            if rand(0,1)<.112:
                b=point(y+1.94,x,z,w+.14,d+.14,a+.211,r)
                T(add(p,(0,1.94,0)),b,.074,'portlight',5)
    for a in [0,2.82,4.17,5.46]:
        for u in [-.034,.034]:
            rail=[]
            for k in range(37):
                v=k/36;x,z,w,d,r=loft(v)
                rail.append(point(v*H,x,z,w+2.41,d+2.41,a+u+v*.791,r))
            run(rail,.437 if u>0 else .713,'pearl' if u>0 else 'iron',8)
    x,z,w,d,r=loft(1)
    floor(H-2.41,x,z,w+4,d+4,2.67,r,'pearl',47)
    for j in range(8):
        a=j*tau/8
        p=point(H,x,z,w+1.4,d+1.21,a,r)
        pine(p,rand(4.6,8.8))
        fringe(p,2.74,rand(4,16))
    for j in range(7):
        h=rand(9,24)
        p=add((x,H-4,z),(rand(-4,4),0,rand(-3,3)))
        T(p,add(p,(0,h,0)),.141,'iron',7)
        S(add(p,(0,h,0)),(.206,.25,.205),'red',7,4)
    # Retrofitted salt collectors wrap one side of each tower, swept like a chine.
    for side in [1,-1]:
        def rib(t,across,depth):
            b=-1.28+2.95*t
            return (side*(14.215+(15.41+across)*cos(b))+x*t*t,H*(.5+.52*sin(b))+.72*across*sin(b)+depth*.23,depth-6.27+side*7.96*sin(3.15*t))
        for a,c in [(-2.42,'pearl'),(2.42,'pearl'),(-1.614,'iron'),(1.614,'iron')]:
            run([rib(j/64,a,-1.35) for j in range(65)],.557 if c=='pearl' else .294,c,9)
        for j in range(48):
            if side>0 and 24<j<32:continue
            u=j/48;v=(j+1)/48
            for k in [-1,1]:
                p=rib(u,k*2.29,-1.13);q=rib(v,k*2.29,-1.13)
                fin(p,q,rib(v,k*2.29,1.1),rib(u,k*2.29,1.1),'pearl')
            if j%7==0:
                T(rib(u,-2.3,-1.22),rib(u,2.3,-1.22),.183,'ochre',7)
                T(rib(u,-2.3,-1.22),rib(u,-8.7,4),.26,'nickel',6)
            T(rib(u,-1.81,-1.22),rib(v,1.81,-1.22),.113,'ash',5)
        for v in [.213,.746]:
            b=rib(v,-1.18,-1.12)
            fringe(b,2.81,8.22)
    for j in range(19):
        a=tau*j/19
        q=point(5.02,0,0,16.32,11.48,a)
        T((q[0]*.93,-4,q[2]*.93),q,1.84,'stone',8,1.491)
        if j%3:fringe(q,1.932,4.64)
    save('Arcology'+str(i))
def highline(i):
    start(911+i)
    for side in [-1,1]:
        for n in range(9):
            x=rand(-25,25)
            if side==-1 and x<0 and i==0:continue
            p=(x,25.534,side*5.066)
            fringe(p,rand(1.038,3.12),rand(3,12))
        for j in range(5):
            x=rand(-18,21)
            if i==1 or (j>2 and side>0):pine((x,25.12,side*3.284),rand(4.21,8.59),side)
    for j in range(5):
        x=rand(-4.3,4.3)
        fringe((x,3.23,-4.2),rand(1.33,2.8),3.75)
    for n in range(8):
        z=rand(-3.5,3.5)
        pine((rand(-3.65,3.65),3.184,z),rand(2.36,6.2),-1)
    if i:
        for q in [-13,9]:veil((q,24.91,-5.03),26.1,3.46)
        for x in [-12.71,9.3]:
            for k in range(9):
                u=k*tau/9
                dx=rand(3.1,5.76)*cos(u);dz=rand(2.2,4.33)*sin(u)
                p=(x+rand(-1.4,1.4),-.994,-6.731+rand(-1.6,1.22))
                h=rand(2.63,4.45)
                m.polygon([add(p,(-dx,0,-dz)),add(p,(dx,0,dz)),add(p,(dx*1.61+.43,h,dz*1.15)),add(p,(-dx*1.61+.43,h,-dz*1.15))],'outflow',[(0,2),(1,2),(1,3),(0,3)])
    save('SkyGarden'+str(i))
def haven():
    start(359)
    for j in range(15):
        x=rand(-12.3,12.3)
        if -1.5<x<2:continue
        fringe((x,2.12,-11.05),rand(.36,.74),rand(1.1,2.071))
    for i in range(6):
        q=((-10.592,-6.012,8.12),(-4.821,-6.12,8.602),(-8.93,-5.27,8.18),(9.12,-5.382,8.221),(5.722,-5.137,8.109),(-1.32,7.156,14.01))[i]
        x,z,y=q
        p=(x,y,z)
        pine(p,rand(1.9,3.8))
        fringe((x,y,z-1.631),.786,2.732)
    for j in range(9):
        x=rand(-11.1,11.1)
        for s in [-1,1]:
            fringe((x,5.015,s*(7.47 if s<0 else 10.233)),.523,1.51)
    # Two working decks and timber steps, stacks of creels and clusters of marker lanterns.
    for side in [-1,1]:
        x=side*7.43
        for k in range(4):
            T((x-4.126,.334,-11.621-k*.769),(x+4.126,.334,-11.621-k*.769),.443,'tar',9)
        for j in range(33):
            B(x-4.0+j*.25,.811+rand(-.028,.023),-12.574,.238,.16,3.492,'driftwood' if j%4 else 'ash')
        for k in range(3):
            a=x-3.5+k*3.55
            drum(a,-.61,-14.26,.146,2.41,'driftwood',10)
            for y in [1.28,1.47,1.61]:drum(a,y,-14.26,.189,.094,'ochre',9)
            if k<2:line((a,1.47,-14.26),(a+3.56,1.47,-14.26),.04,'bone',.231)
        for k in range(4):
            X=x+side*(k*.876-1.18)
            for j in range(1+k%2):
                y=.957+j*.696
                B(X,y,-12.9,.776,.68,.93,'rust' if k%2 else 'moss')
                for a in [-1,1]:B(X+a*.262,y,-12.9,.062,.702,.977,'ochre')
                for a in range(4):B(X,y+.084+a*.148,-13.374,.697,.038,.042,'iron')
        for j in range(7):
            q=j/7;h=9.56-3.216*q-4*q*(1-q)*1.37
            X=side*(12-10.76*q);y=h-.717
            drum(X,y,-9.838,.019,.823,'tar',5)
            S((X,y,-9.838),(.252,.341,.237),'lantern' if j%3 else 'portlight',12,9)
            for dy in [-.24,.24]:drum(X,y+dy,-9.838,.196,.055,'rust',8)
    save('Quay')
def cascade():
    start(914)
    for k in range(6):
        x=rand(-17.61,17.61);z=rand(-4.13,3.19)
        y=rand(9.6,29.34)
        T((x,-6,z),(x+.106*y,y,z),rand(3.6,6.138),'stone',8,rand(1.82,3.914))
        p=(x+.106*y,y,z)
        pine(p,rand(4,8.2));fringe(p,2.401,7.38)
    save('Coppice')
def aerostat():
    # A ribbed salvage tug with twin inspection gondolas and cruciform tail.
    start(121)
    def skin(t,a,offset=0):
        r=10.931*max(.00017,1-t*t)**.579*(1+.189*t)+offset
        return (r*cos(a),r*.901*sin(a),36*t)
    rings=[-1.,-.997,-.987,-.969,-.942]+[i/16 for i in range(-14,15)]+[.942,.969,.987,.997,1.]
    # Share the envelope normals across the gore joins, but split UV at the crown.
    for i,v in enumerate(rings):
        for j in range(65):
            a=pi/2+j*tau/64
            tangent=minus(skin(min(v+.001,1),a),skin(max(v-.001,-1),a))
            n=unit(cross((-sin(a),.901*cos(a),0),tangent))
            p=len(m.vertices)
            m.vertices.append((*skin(v,a),*n,.5+.5*v,1-j/64))
            if j and i:m.groups['airpost'].extend((p-66,p-65,p,p-66,p,p-1))
    for v in [-.942,-.75,-.5,-.25,.5,.75,.942]:
        run([skin(v,j*tau/48,.066) for j in range(49)],.128,'iron',6)
        run([skin(v+.009,j*tau/48,.059) for j in range(49)],.069,'ochre',5)
    for j in range(16):
        run([skin(u,j*tau/16,.032) for u in rings],.055,'nickel',4)
    for j in range(4):
        a=j*pi/2
        def blade(w,z):return(w*cos(a),w*sin(a),z)
        for r,R,mk in [(2,8,'bone'),(8,11,'flare'),(11,12,'bone'),(12,13,'ochre'),(13,15,'iron')]:
            fin(blade(r,-34),blade(R,-34),blade(R,-12-R*.79),blade(r,-12-r*.79),mk)
        T(blade(0,-34),blade(15,-34),.171,'iron',7)
        T(blade(15,-34),blade(15,-23.86),.137,'nickel',7)
        T(blade(15,-24),blade(5,-15.8),.22,'iron',7)
        line(blade(14,-29),skin(-.42,a+pi/3),.081,'tar',.54)
        S(blade(15,-34),(.413,.421,.49),'red',8,6)
    T((0,0,34.6),(0,0,36.7),2.7,'iron',24,1.07)
    T((0,0,36.7),(0,0,40.8),.186,'nickel',8,.058)
    S((0,0,36.71),(1.19,1.19,.41),'warm',16,8)
    # Paired hoist cables terminate at the hull bands. Truss above the cabin.
    for side in [-1,1]:
        for j in [-2,-1,2]:
            p=skin(j/4,pi*1.5+side*.95,.15)
            T(p,(side*2.1,-12,j*5.4+2),.132,'iron',6)
            T(p,(side*2.1,-12,j*4.3+6.3),.087,'nickel',5)
        for j in range(8):
            z=j*2.94-9.5
            T((side*2.1,-10.6,z),(side*2.1,-8.27,z+2.94),.108,'ochre',5)
            T((side*2.1,-10.6,z),(side*2.1,-8.27,z-1),.08,'iron',5)
        for i in [-1,1]:
            x,z=side*5.9,i*12
            for y in [-1,1]:
                T((x*.882,-11.15,z),(side*(8.2+y*2),-3.24,z+y*3),.134,'iron',7)
            S((x,-10.56,z),(1.29,1.418,4.29),'ochre',12,8)
            T((x,-10.56,z-4.366),(x,-10.56,z-2.7),1.48,'iron',16,1.16)
            T((x,-10.56,z-4.38),(x,-10.56,z-4.11),1.52,'warm',16)
            T((x,-10.56,z-4.41),(x,-10.56,z-4.36),1.38,'tar',16)
            S((x,-10.56,z-4.44),(.562,.562,.25),'aqua',9,6)
            T((x,-10.614,z),(.0,-12.687,z),.2,'iron',7)
        for i in range(7):
            B(side*2.24,-12.23,1.51+i*1.75,.32,.652,1.06,'warm')
        B(side*2.24,-13.02,2.3,.21,.22,18.2,'flare')
        B(side*2.29,-12.63,4.2,.19,.092,15.4,'bone')
        for i in range(3):B(side*2.25,-12.3,-7.6+i*2,.21,.98,1.36,'tar')
    slab(0,-10.6,2,5.06,.52,25.48,1.43,'flare',.14)
    slab(0,-13.74,2,4.521,3.57,25.1,2.084,'iron',.519)
    slab(0,-14.09,5.4,3.844,.574,15.,1.533,'ochre',.225)
    for z in [-8,1,11]:
        drum(0,-16.47,z,.124,3,'iron',6)
        S((0,-16.51,z),(.28,.28,.28),'warm',8,6)
    save('Aerostat')
footprints=[]
def distant():
    start(261)
    # Reclaimed towers punctuate the ridge rather than tiling the square blocks.
    for n in range(7):
        x=rand(-76,79);z=rand(-31,30);H=rand(49,171);r=rand(5.2,14.637)
        b=rand(-18,37)
        footprints.append('{%.3f,%.3f,%.3f}'%(x,z,r*1.14))
        rings=[]
        for i in range(12):
            v=i/11
            w=r*(1.04+.341*sin(v*4.5)-.426*v)
            rings.append([point(v*H-5,x+v*v*b,z,w,w*.86,j*tau/14,.21*v) for j in range(14)])
        m.ringwall(rings,'glaze')
        for a in range(3):
            run([u[a*4] for u in rings],.87,'ash',5)
        drum(x+b,H-8,z,.482,rand(6,31),'iron',5)
        for k in [3,6,9]:
            q=rings[k][10];T(q,add(q,(0,6,.07)),.323,'portlight',5)
    save('Hinterland')
if __name__=='__main__':
    terrace(0);terrace(1);highline(0);highline(1);haven();cascade();distant();aerostat()
    (ROOT/'scripts/atoll.lua').write_text('return {\n'+''.join(k+'={'+','.join(map(repr,v))+'},\n' for k,v in catalog.items())+'footprints={'+','.join(footprints)+'}\n}\n',encoding='utf8')
