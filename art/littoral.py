"""Tidewake, littoral shelf in buoy-local metres. +Y is up. Native UMDL / XML.
UV0 is a compact biological attribute stream: pigment class, tip or growth factor.
All sampling is deterministic. No external geometry, images, or art packs.
"""
from mesh import *
from math import sin,cos,tau,pi,sqrt,exp,atan2
import random, json,sys
from collections import defaultdict
def start(seed):
    global m,R,r,pick
    m=Mesh()
    R=random.Random(seed);r=R.uniform;pick=R.choice
def finish(name,mat='Reef'):
    vs=np.asarray(m.vertices,dtype='f')
    if mat=='Salvage':
        # Glazing, stencils and blades retain their authored V. The other
        # finishes use this channel for sky visibility underneath the wreck.
        from occlusion import bake
        bake(m,40)
        for col,indices in m.groups.items():
            if col<20 and col!=11:vs[indices,7]=m.vertices[indices,6]
    groups=[]
    for col,indices in m.groups.items():
        ix=np.array(indices)
        has_uv=mat=='Reef' or name=='Shoal' or (mat=='Salvage' and col>=20)
        vs[ix,6]=col+.5*vs[ix,6] if has_uv else col
        groups+=indices
    m.groups={mat:groups}
    m.vertices=vs
    print(name,len(m.vertices),len(groups)//3)
    # The seabed spans the whole dive; its small frond strip needs no second copy.
    lod=3. if name.startswith('Colony') or name=='Grass' else 1.6 if name=='Arch' else None
    m.save('Littoral'+name,lod=lod)
def pt(p,a,x,y,z):
    return add(p,(cos(a)*x-sin(a)*z,y,sin(a)*x+cos(a)*z))
def ribbon(rows,c,flip=False,loop=False,far=None):
    # [row][column] continuous local normals. y is growth from foot to tip.
    a=np.asarray(rows,float)
    ny,nx=a.shape[:2]
    j,i=np.gradient(a,axis=(0,1))
    if loop:i[:,0]=i[:,-1]=(a[:,1]-a[:,-2])*.5
    n=np.cross(j,i)*(-1 if flip else 1)
    n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-8)
    start=len(m.vertices)
    if far:m.far_grid(start,nx,ny,*far)
    for y in range(ny):
        for x in range(nx):
            m.vertices.append((*a[y,x],*n[y,x],x/(nx-1),y/(ny-1)))
    ix=m.groups[c]
    for y in range(ny-1):
        for x in range(nx-1):
            k=start+nx*y+x
            ix.extend((k,k+1,k+nx,k+nx,k+1,k+1+nx) if flip else (k,k+nx,k+1,k+nx,k+1,k+1+nx))
def tube(pts,radii,c,n=7):
    rows=[]
    for i,p in enumerate(pts):
        t=unit(minus(pts[min(i+1,len(pts)-1)],pts[max(i-1,0)]))
        a=unit(cross(t,(1,0,0) if abs(t[0])<.9 else (0,0,1)))
        b=cross(a,t)
        rows.append([add(p,mul(add(mul(a,cos(j*tau/n)),mul(b,sin(j*tau/n))),radii[i])) for j in range(n+1)])
    ribbon(rows,c,False,True,far=(2,1) if c in (6,16) else None)
def rimrock(p,w,h,d,phase,c=1,n=13):
    rows=[]
    # The hard beds overhang the softer seams. Keep fissures continuous up
    # the face, with the same dip on adjacent shelves of the outcrop.
    off=r(-.32,.29)
    split=[r(.76,1.04) if i%3 else r(.93,1.14) for i in range(n)]
    beds=[(-.19,.77),(.07,1.02),(.32,.96),(.39,.71),(.424,.938),(.48,.932),
          (.59,.78),(.68,.686),(.711,.93),(.798,.946),(.83,.791),(.89,.73),
          (.96,.811),(.991,.756),(1.,.52),(1.016,.19),(1.021,.001)]
    for v,a in beds:
        line=[]
        for i in range(n):
            u=i*tau/n+.11*sin(4*v+phase)
            s=a*split[i]*(1+.137*sin(3*u+phase)+.093*cos(5*u+phase+v*5)+r(-.043,.045))
            y=v+s*(.046*cos(u+phase)+.029*sin(3*u+v*3)+r(-.011,.011))
            line.append(add(p,((s*cos(u)+v*off)*w,h*y,s*d*sin(u))))
        rows.append(line+[line[0]])
    ribbon(rows,c,False,True)
def bed(x,z):
    v=sin(x*.19+z*.064)+.47*sin(.362*z+.057*x)+.38*cos(.451*x-.192*z)
    return .388*v+1.44*max(0.,min(1.,(abs(x)-8)*.14))+.084*sin(.861*x+.346*z)+.066*cos(.58*x-1.27*z)
def shelf():
    start(701)
    rows=[]
    for z in np.linspace(-69,69,165):
        rows.append([(x,bed(x,z),z) for x in np.linspace(-69,69,165)])
    ribbon(rows,0)
    for j in range(370):
        a=r(0,tau);d=r(6.6,37);x=cos(a)*d;z=sin(a)*d
        for k in range(R.randint(1,5)):
            u=x+r(-1.2,1.2);v=z+r(-1.2,1.2);size=r(.035,.32)**1.22
            m.sphere((u,bed(u,v)+size*.012,v),(size,size*.68,size*.756),pick([1,2,2,0]),6,4)
    for j in range(71):
        a=j*2.4;d=r(37,61)
        x,z=d*cos(a),d*sin(a);s=r(3.3,11)
        rimrock((x,-5,z),s,r(9,23)+5*sin(3*a+1.1),r(4,9),a,1,12)
    # Below-water pressure skirt and docking struts around the submerged relay drum.
    for h,w,d,c in [(23.13,4.92,.207,13),(23.58,4.936,.225,12),(24.94,4.929,.14,13),(26.33,4.962,.169,12),(22.933,3.607,.21,12),(22.69,2.291,.342,13),(22.37,1.007,.283,12)]:
        m.beam((0,h,0),(0,h+d,0),w,c,56)
    for i in range(24):
        a=i*tau/24
        u=cos(a);v=sin(a)
        m.beam((u*4.803,23.118,v*4.803),(u*4.92,26.98,v*4.92),.118,13,6)
        m.beam((u*.85,22.312,v*.85),(u*4.76,23.265,v*4.76),.149,13,7)
        if i%3==0:
            m.beam((u*4.919,23.912,v*4.919),(u*4.921,24.727,v*4.921),.111,14,8)
            m.sphere((u*4.267,22.961,v*4.267),(.162,.117,.161),14,10,6)
        for j in range(3):
            frond((u*4.916,23.48,v*4.916),-r(.643,2.571),.083,a,11)
    finish('Sand')
def wall():
    start(951)
    rimrock((0,-2,0),5.17,10.4,4.3,2,1,17)
    for k in range(20):
        a=k*2.399;v=r(1.,6.74);w=r(1.1,3.63)
        rimrock((cos(a)*v,-1.5,sin(a)*v*.68),w,9.5-v*1.015+r(-1.51,1.76),w*r(.62,1.3),k*1.63,1)
    finish('Karst')
def table(p,w,h,c):
    rows=[]
    seed=r(0,12);tilt=r(-.165,.165)
    # Lower stem, fluted rim and recessed oral disc. Two thin rows around
    # the rim give the bleached growing edge a silhouette at grazing angle.
    profile=[(.091,0),(.251,.32),(.72,.45),(.932,.73),(.998,.953),
             (1.,1.),(.962,.967),(.811,.681),(.51,.553),(.23,.436),(.002,.434)]
    resolution=80 if c in (3,4,8) else 40
    for a,v in profile:
        row=[]
        for i in range(resolution):
            t=i*tau/resolution
            rad=w*a*(1.+.113*sin(4*t+seed)+.064*cos(7*t+seed)+.021*sin(t*13))
            edge=.082*sin(t*4+seed)+.034*cos(t*9-seed)+.015*sin(t*16+seed)
            y=h*v+rad*(tilt*sin(t)+edge*a*a+.058*cos(2*t+seed))
            row.append(add(p,(cos(t)*rad,y,.86*sin(t)*rad)))
        rows.append(row+[row[0]])
    ribbon(rows,c,False,True,far=(2,1))
def branch(p,a,s,n,c):
    # Antlers fork below the end of the parent, with stout rounded tips.
    reach=r(.29,.69) if n else r(.09,.45)
    mid=pt(p,a,s*reach*.64,s*.4,s*r(-.081,.09))
    fork=pt(p,a,s*reach,s*.73,s*r(-.11,.11))
    tip=pt(fork,a,s*.054,s*.27,0)
    neck=pt(fork,a,s*.052,s*.185,.023*s)
    tube([p,mid,fork,neck,tip,add(tip,(0,.039*s,0)),add(tip,(0,.052*s,0))],
         [s*k for k in (.139,.112,.098,.071,.069,.045,.004)],c,8)
    if n:
        branch(mid,a+r(1.17,2.72),s*r(.59,.81),n-1,c)
        branch(fork,a-r(.82,2.17),s*r(.56,.77),n-1,c)
def fan(p,h,a):
    # Trace each growing tip back to a nearby older branch. Thicken branches
    # in proportion to the number of tips they support, not their height.
    root=pt(p,a,.016*h,.226*h,0)
    tube([p,pt(p,a,-.036*h,.144*h,0),root],[.071*h,.045*h,.037*h],5,7)
    phase=r(0,tau)
    sites=[(0.,0.)]
    for i in range(38):
        for j in range(-30,31):
            x=(j+r(-.44,.44))*.024
            y=(i+r(.11,.96))*.024
            u=atan2(x,y)
            edge=.743+.077*sin(7*u+phase)+.059*cos(13*u)+.031*sin(29*u+phase)
            if abs(u)<1.37 and x*x+y*y<edge**2 and r(0,1)>.18:sites.append((x,y))
    xy=np.asarray(sorted(sites,key=lambda v:v[0]**2+v[1]**2))
    radius=np.linalg.norm(xy,axis=1)
    joints=[]
    for x,y in xy:
        lean=.129*y*y+.021*sin(15*y+phase+4*x)*y
        joints.append(pt(root,a,h*(x+lean),h*(y+.19*x*x),h*(.067*sin(13*x+4*y)*y+.17*x*x)))
    weight=np.ones(len(xy))
    for i in range(len(xy)-1,0,-1):
        x,y=xy[i]
        dx,dy=(xy[i]-xy[:i]).T
        distance=np.hypot(dx,dy)
        cost=distance+.62*abs(dx*y-dy*x)/radius[i]-.57*(radius[i]-radius[:i])
        j=cost.argmin()
        weight[j]+=weight[i]
        w=h*(.00163+.00142*weight[i]**.41)
        m.beam(joints[j],joints[i],w*1.12,5,5,w)
        # Fuse occasional neighbouring tips, leaving open water between lobes.
        if r(0,1)<.32 and i>1:
            distance[j]=1
            k=distance.argmin()
            if distance[k]<.038:m.beam(joints[k],joints[i],.0022*h,5,4)
        if weight[i]==1 and r(0,1)<.59:
            m.sphere(joints[i],(.0046*h,.0056*h,.0046*h),7,5,3)

def brain(p,size,phase):
    # A broad foot under the crown joins the limestone even on a sloping shelf.
    rows=[]
    for j in range(19):
        t=j/18
        row=[]
        for i in range(48):
            u=i*tau/48
            fold=.101*sin(4*u+phase)+.071*cos(7*u-3*t)+.116*sin(2*u+phase)
            radius=size*(.0001+sin(t*2.34))*(1.+fold*t+.023*cos(13*u+5*t)*t)
            y=size*(.685*cos(t*2.52)+t*fold+.14*sin(u+phase)*t)
            row.append(add(p,(radius*sin(u),y,.85*radius*cos(u))))
        rows.append(row+[row[0]])
    ribbon(rows,17,False,True,far=(2,2))
    # The foot has a reversed, split normal seam. Retain the same even spokes.
    first=len(m.vertices)
    for i in range(first,first+48,2):m.far[i]=i+1
    m.polygon(rows[-1][-2::-1],17,[(0,1)]*48,(0,-1,0))

def anemone(p,s):
    m.sphere(p,(s*.37,s*.14,s*.34),8,12,5)
    for j in range(33):
        a=2.4*j;u=sqrt(j/33)
        reach=s*(.68-.27*u)*r(.79,1.31)
        pts=[pt(p,a,s*u*(.277+.31*t*t),reach*t,.074*s*sin(6*t+a))
             for t in (0,.42,.76,.91,1.,1.08,1.124)]
        tube(pts,[s*k for k in (.052,.041,.032,.032,.051,.038,.003)],15,5)
def vase(p,w,h,a,c):
    rows=[]
    for v,rho in [(0,.59),(.17,.88),(.39,1.18),(.61,1.01),(.79,.85),(.93,.97),
                  (.99,1.12),(1.,1.04),(.985,.852),(.91,.723),(.84,.62),(.63,.534),(.51,.012)]:
        row=[]
        for j in range(28):
            t=j*tau/28
            b=w*rho*(1+.055*sin(a+t*5)+.032*cos(t*8-3*v))
            lean=h*(.36*v+.074*sin(v*3.6))
            row.append(pt(p,a,lean+cos(t)*b,h*v+w*(.135*cos(3*t+a)+.28*sin(t))*v,
                          sin(t)*b+.145*h*v*v*cos(a*7)))
        rows.append(row+[row[0]])
    ribbon(rows,c,False,True,far=(2,1))
def frond(p,h,w,a,c):
    phase=r(0,tau);angle=r(-.76,.66)
    rows=[]
    for j in range(17):
        t=j/16
        offset=(.072*t*sin(t*9+phase)+t*t*angle)*h
        centre=pt(p,a,offset,t*h,.091*h*t*sin(t*7.+phase))
        blade=w*(.022+sin(t*pi)**.67)*(.91+.12*cos(t*38+phase))
        rows.append([pt(centre,a+1.93*t,k*blade,.23*blade*k*k*sin(27*t+k),
                        (.32+.31*sin(19*t+phase))*blade*k*k) for k in (-1,-.18,0,.18,1)])
    ribbon(rows,c,far=(2,1))
def colony(k):
    start(213+k)
    rimrock((0,-.47,0),2.13,2.13,1.86,1.467+k,1,20)
    for j in range(6):
        a=j*tau/6
        rimrock((1.82*cos(a),-.53,1.47*sin(a)),1.13,r(1.09,1.56),1.22,a+k)
    # Cast down onto the actual folded rock mesh. Each colony is baked once;
    # the roots then follow the same non-uniform scale as the reef in game.
    faces=np.asarray(m.vertices)[np.reshape(m.groups[1],(-1,3)),:3]
    origin=faces[:,0]
    e=faces[:,1]-origin;f=faces[:,2]-origin
    det=e[:,0]*f[:,2]-e[:,2]*f[:,0]
    solid=np.abs(det)>1.e-8
    inv=np.divide(1.,det,out=np.zeros_like(det),where=solid)
    def anchor(x,z,depth):
        dx=x-origin[:,0];dz=z-origin[:,2]
        u=(dx*f[:,2]-dz*f[:,0])*inv;v=(dz*e[:,0]-dx*e[:,2])*inv
        inside=solid & (u>=0) & (v>=0) & (u+v<=1)
        return x,(origin[:,1]+u*e[:,1]+v*f[:,1])[inside].max()-depth,z
    for j in range((6,2,3)[k]):
        a=j*2.4+k
        for i in range(3):
            u=a+.16*i
            d=2.01-.439*i
            table(anchor(d*cos(u),d*.86*sin(u),.14),r(.73,1.19),r(.29,.54),[3,4,8][k])
    if k==1:fan((-.28,1.37,.15),2.59,.17)
    if k==2:fan((.48,1.37,.43),1.82,-.79)
    for i in range((7,10,22)[k]):
        a=i*2.4;d=r(.19,1.27)
        branch(anchor(d*cos(a),.85*d*sin(a),.134),a,r(.51,.98),2,6 if k!=2 else 16)
    for i in range(3):
        a=i*2.1+k
        anemone(anchor(1.21*cos(a),.96*sin(a),.06),r(.64,1.07))
        for j in range(4):
            u=a+j*.158
            vase(anchor(1.88*cos(u),1.63*sin(u),.19),r(.094,.209),r(.741,1.29),u,9)
        for j,size in enumerate((.493,.307,.222,.129)):
            u=a+.684-.177*j
            d=2.16+.103*j
            p=anchor(d*cos(u),.864*d*sin(u),.13*size)
            brain(p,size,u+j)
        for j in range(6):
            u=a+.82+j*.084
            frond(anchor(1.93*cos(u),1.61*sin(u),.18),r(.79,2.12),r(.033,.117),u+j*1.57,10)
    finish('Colony'+str(k))
def eelgrass():
    start(908)
    for i in range(6):
        a=i*2.392;z=r(.1,1.79)
        q=(cos(a)*z,-.477,sin(a)*z);h=r(3.1,8.21)
        for j in range(4):
            frond(q,h*r(.67,1.162),r(.117,.334),a+j,11 if j%2 else 10)
    for i in range(34):
        a=i*2.39;z=r(.1,2.87)
        p=(z*sin(a),-.311,z*cos(a))
        for j in range(4):frond(p,r(.55,1.24),r(.029,.077),a+j*1.57,10)
    finish('Grass')
def arch():
    start(685)
    for i in range(14):
        a=i/13*pi
        w=r(3.18,5.01)
        h=6.81+sin(a*3.72)*1.76
        p=(cos(a)*14.17,3.1+sin(a)*12.16,1.52*sin(a*4))
        rimrock(p,w,h,w*1.021,a,1,17)
        if i in [0,1,12,13]:rimrock((p[0],-3,p[2]),6.92,13.1,6.,i)
        for k in range(9):
            u=r(0,tau)
            table(add(p,(w*.71*cos(u),h*r(.23,.721),w*.813*sin(u))),r(.75,2.23),r(.4,.93),3 if k%3 else 4)
        for j in range(11):
            q=add(p,(r(-1.92,1.43),h*.266,r(-2.37,2.64)))
            frond(q,-r(1.41,6.32),r(.071,.24),r(0,tau),11)
    finish('Arch')
def landmark(k):
    start(168+k)
    # Broken blades, submerged greenhouse and the outer frames of a stranded hull.
    T=m.beam
    if k==0:
        for i in range(21):
            x=-27+2.69*i;u=sin(.18*x)
            if i in [13,14]:continue
            p=(x,16.4+u*1.7,0)
            T(add(p,(-1.35,0,0)),add(p,(1.36,.14,0)),1.336,12,8)
            if i%4==0:T((x,-1,0),p,1.73,12,9,.923)
            for side in [-1,1]:
                q=add(p,(0,1.3,side*.72))
                T(q,add(q,(.0,1.51,0)),.071,13)
                T(add(q,(-1.36,1.12,0)),add(q,(1.37,1.36,0)),.092,13)
                frond(add(q,(0,-.72,0)),r(-4,-.84),.198,x,11)
            for j in range(2):
                q=add(p,(j*1.29-.74,-.12,-1.26))
                T(q,add(q,(.7,.04,0)),.134,13 if i%4 else 3)
    elif k==1:
        for j in range(3):
            z=j*3.
            points=[(11*cos(a*tau/48),11+11*sin(a*tau/48),z) for a in range(49)]
            for i in range(48):
                if j==0 and i in range(9,14):continue
                T(points[i],points[i+1],.57 if j!=1 else .24,13,8)
                if j==0:
                    a=i*tau/48;b=(i+1)*tau/48
                    def ring(u,v,w):return (v*cos(u),11+v*sin(u),w)
                    T(points[i],add(points[i],(0,0,6)),.242,12,7)
                    if i%5:
                        m.face(ring(a,11.3,0),ring(b,11.3,0),ring(b,11.3,5.99),ring(a,11.3,5.99),5 if i%8<4 else 2)
                    T(ring(a,10.59,-.431),ring(b,10.59,-.431),.102,13 if i%6<3 else 3,7)
                    T(ring(a,10.52,-.034),ring(a,11.79,-.034),.191,3)
                    if i%4==0:frond(points[i],-r(1.63,5.48),.25,a,11)
        for j in range(7):
            if j==4:continue
            a=j*tau/7
            rows=[]
            for l in range(13):
                v=l/12;d=1.87+v*8.4;u=a+v*v*.83
                rows.append([(d*cos(u+k*.159),11+d*sin(u+k*.159),1.24+1.8*v+.7*k) for k in [-1,0,1]])
            ribbon(rows,12)
            tube([p[0] for p in rows],[.147]*13,5,7)
        for z,radius,c in ((4.1,2.64,13),(-.57,2.71,5),(-.87,2.44,2),(-1.15,1.67,14),(-1.21,1.44,0),(-1.49,.89,3)):
            T((0,11,z),(0,11,z+.29 if z<0 else 5),radius,c,35)
        T((0,11,-.47),(0,11,5),2.31,13,27)
    elif k==2:
        for i in range(13):
            t=i*pi/12
            rr=14.7*cos(t);y=8+11*sin(t)
            if rr<0:break
            for j in range(24):
                a=j*tau/24
                if 2<j<9 and i>2:continue
                q=(rr*cos(a),y,rr*sin(a))
                T(q,(rr*cos(a+.264),y,rr*sin(a+.264)),.19,12)
                if i<6:
                    v=t+pi/12
                    def panel(u,w):return (14.7*cos(w)*cos(u),8+11*sin(w),14.7*cos(w)*sin(u))
                    T(q,panel(a,v),.175,7)
                    if (i*15+j*7)%11<6:
                        m.face(q,panel(a,v),panel(a+pi/12,v),panel(a+pi/12,t),8)
                    if i==1 or i==4:T(q,panel(a+pi/12,t),.231,6 if j%4 else 3)
                if i==0 and j%2==0:
                    T(q,(q[0],-.64,q[2]),.65,12,9)
                    for l in range(4):table(add(q,(0,-l*1.36,0)),1.44,.47,7)
                    for l in range(6):frond(add(q,(.53*cos(l),0,.53*sin(l))),r(1.27,4.71),.207,l,11)
        T((0,.48,0),(0,18.83,0),.975,12,9)
        for j in range(5):
            p=(0,2.27+2.84*j,0)
            table(p,7-j,.49,6)
    else:
        for i in range(15):
            x=(i-7)*2.33;size=16.9-.021*x*x
            for side in [-1,1]:
                prev=None
                for j in range(15):
                    if j>8 and (i*7+6)%9 < j-9:break
                    v=j/14
                    p=(x+.866*v*v,size*(.6-.61*cos(v*pi)),side*size*.437*sin(v*pi))
                    if prev:
                        T(prev,p,.364,12,8)
                        if i<14 and (j<6 or (i+2*j)%7<2):
                            m.face(prev,p,add(p,(2.33,0,0)),add(prev,(2.33,0,0)),2 if j!=5 else 4)
                        if j==7:T(prev,p,.386,13 if i%3==0 else 3)
                    if i!=14 and j in [3,6,9]:T(p,add(p,(2.34,0,.0)),.177,13)
                    prev=p
                if i%2==0:frond(prev,-r(2,6),.26,x,11)
        T((-20,.5,0),(21,.5,0),.912,13,9)
    finish('Relic'+str(k),'Salvage')
def manta():
    start(401)
    # Broad cephalic lobes, swept leading edge, flexible tips, paired gill slits.
    for side in [-1,1]:
        def skin(u,t,sgn):
            q=1-u
            return (side*(u*5.16+.39),.11+.39*u**4-.307*sin(3.7*u)+q**1.77*(.41*sgn*sin(t*pi)**.71+.109*sin(t*pi)),2.018-2.59*u**1.41-t*(4.26*q**1.743+.035))
        for k in [-1,1]:
            rows=[[skin(u/33,t/18,k) for t in range(19)] for u in range(34)]
            ribbon(rows,20 if k==1 else 21,k!=side)
        tube([(side*.62,.149,1.28),(side*.91,.13,1.92),(side*1.05,-.092,2.347),(side*.861,-.151,2.651)],[.371,.277,.194,.063],21,10)
        for j in range(5):
            z=.623-j*.228
            tube([(side*.26,-.331,z),(side*.69,-.249,z-.095),(side*.973,-.217,z-.16)],[.016,.042,.009],20,5)
        m.sphere((side*.91,.194,1.635),(.168,.147,.187),20,12,8)
        m.sphere((side*1.036,.219,1.708),(.074,.067,.09),23,12,9)
    m.sphere((0,.102,.047),(.821,.458,2.161),20,29,16)
    tube([(0,.019,-1.76),(0,.066,-2.513),(.136,.29,-3.53),(.41,.312,-4.774),(.47,.099,-5.69)],[.137,.1,.062,.036,.002],20,7)
    finish('Manta','Pelagic')
def shoal():
    start(51)
    for i in range(31):
        start_index=len(m.vertices)
        v=r(.45,1.14)
        x,y,z=r(-1.98,1.96),r(-1.03,1.07),r(-3.6,3.74)
        def p(a,b,c):return(x+a*v,y+b*v,z+c*v)
        deep=i%5==0
        height=.098 if deep else .071
        rows=[]
        for w,s in [(-.257,.12),(-.22,.16),(-.168,.313),(-.1,.571),(-.028,.85),(.043,.986),
                    (.093,1),(.143,.83),(.19,.536),(.219,.279),(.237,.037)]:
            rows.append([p(.043*cos(t*tau/16)*s,height*sin(t*tau/16)*s-.009*s,w) for t in range(17)])
        ribbon(rows,24 if deep else 22,True,True)
        # Swept dorsal, paired pectorals and a fork with a narrow peduncle.
        ribbon([[p(0,height*k,u),p(.005,height*t,b)] for u,k,b,t in
                ((.084,.82,.016,1.44),(.042,.76,-.01,1.26),(-.027,.62,-.05,.97),(-.101,.39,-.141,.52))],25)
        for side in [-1,1]:
            ribbon([[p(0,side*.009*t,-.231-.018*t),p(.005*t,side*b,u)] for t,b,u in
                    ((0,0,-.286),(.33,.025,-.306),(.65,.047,-.34),(.92,.079,-.363),(1.,.092,-.367))],25)
            m.polygon([p(.039*side,-.01,.105),p(.081*side,-.037,-.026),p(.053*side,-.037,.048)],25)
            m.sphere(p(side*.034,.012,.157),(.006*v,.015*v,.015*v),23,9,6)
            m.sphere(p(side*.037,.012,.159),(.005*v,.01*v,.01*v),20,9,6)
        for j in range(start_index,len(m.vertices)):
            vertex=m.vertices[j]
            # The school shares a draw call. Preserve local coordinates for
            # markings and tail movement while packing fish identity into V.
            u=.5+(vertex[1]-y)/v
            depth=(.24-(vertex[2]-z)/v)*1.593
            m.vertices[j]=(*vertex[:-2],u,i+depth)
    finish('Shoal','Pelagic')
if __name__=='__main__':
    shelf();wall();arch()
    for j in range(3):colony(j)
    eelgrass()
    manta();shoal()
