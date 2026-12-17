"""Shore hardware, in metres before the bearing is rolled into the ring.

One projected finish per mesh. Integer V selects the substrate in Swash.shader.
For stone, plate and bar, U is baked accessibility and the fraction of V is
wear or distance. Living surfaces keep both coordinates for ribs and growth.
"""
from math import cos, sin, tau, exp, ceil, floor
from random import Random

import numpy as np

from mesh import add, minus, mul, unit, cross, dist


def _face(m, points, band):
    m.polygon(points, 'swash', [(1,band)]*len(points))


def _rod(m, p, q, radius, end=None):
    start=len(m.vertices)
    m.beam(p,q,radius,'swash',6,end)
    axis=unit(minus(q,p))
    for i in range(start,len(m.vertices)):
        v=m.vertices[i]
        t=sum(a*b for a,b in zip(axis,minus(v[:3],p))) if radius<.04 else 0.
        m.vertices[i]=(*v[:6],1,2+t*.25)


def _skin(m, rows, wear):
    # Clockwise along the waterfront in XZ; each row is higher than the last.
    # Share normals inside one face only. The arrises must keep their hard edge.
    h,w=np.shape(wear)
    vertical,across=np.gradient(np.asarray(rows),axis=(0,1))
    n=np.cross(vertical,across)
    n/=np.linalg.norm(n,axis=2,keepdims=True)
    idx=m.groups['swash']
    first=len(idx)
    for y in range(h):
        for x in range(w):
            i=len(m.vertices)
            u=x/(w-1) if wear[y][x]>=3 else 1
            m.vertices.append((*rows[y][x],*n[y,x],u,wear[y][x]))
            if x and y:
                if (x+y)%2:idx.extend((i-w-1,i-1,i,i-w-1,i,i-w))
                else:idx.extend((i-w-1,i-1,i-w,i-w,i-1,i))
    return first


def _bed(m, cell, rng):
    # Take the actual triangles, including creases in the steel and spalled edges.
    patch=m.groups['swash'][cell:cell+6]
    for i in (0,3):
        if i and rng.random()<.48:break
        a,b,c=(m.vertices[j][:3] for j in patch[i:i+3])
        _colony(m,a,minus(b,a),minus(c,a),rng)


def _barnacle(m,p,u,v,n,r,rng):
    # Ribbed side plates wrap a dark inset operculum. Split the radial UV seam.
    first=len(m.vertices)
    height=r*rng.uniform(.42,1.18)
    slit=rng.uniform(.18,.44)
    for k in range(6):
        a=tau*k/6
        axis=add(mul(u,cos(a)),mul(v,sin(a)))
        foot=add(p,add(mul(axis,r*rng.uniform(.89,1.31)),mul(n,-r*.25)))
        tip=add(mul(u,cos(a)*.53),mul(v,sin(a)*slit))
        rim=add(p,add(mul(tip,r),mul(n,height*rng.uniform(.79,1.18))))
        m.vertices.append((*foot,*unit(add(axis,mul(n,.52))),k/6,3.05))
        m.vertices.append((*rim,*unit(add(n,mul(axis,.88))),k/6,3.74))
    for i in (first,first+1):
        m.vertices.append((*m.vertices[i][:6],1,m.vertices[i][7]))
    m.vertices.append((*add(p,mul(n,height*.27)),*n,.5,3.97))
    # Reduce the two six-sided rings together, keeping the split UV seam.
    for i in (2,3,8,9):m.far[first+i]=first+i-2
    for i in range(first,first+12,2):
        m.groups['swash'].extend((i,i+1,i+3,i,i+3,i+2,i+1,first+14,i+3))


def _mussel(m,p,axis,n,length,rng):
    # Close both valves round the seam. The byssal end is buried in the wall;
    # the broad lip may lift free. U measures distance across the two valves.
    side=cross(n,axis)
    span=length*rng.uniform(.186,.272)
    lift=rng.uniform(.36,1.08)
    def centre(t):
        bow=add(mul(side,.49*t*t),mul(n,lift*t+.16*sin(t*3.1)-.24))
        return add(p,add(mul(axis,length*t),mul(bow,span)))
    first=len(m.vertices)
    idx=m.groups['swash']
    m.vertices.append((*centre(0),*mul(axis,-1),.5,5.))
    for t,r,slope in ((.34,.67,-.42),(.73,1.,-.06),(.938,.71,.67)):
        base=centre(t)
        for k in range(6):
            a=tau*k/6
            point=add(base,mul(add(mul(side,cos(a)),mul(n,.73*sin(a))),span*r))
            radial=add(mul(side,cos(a)),mul(n,1.37*sin(a)))
            normal=unit(add(radial,mul(axis,slope-span/length*(.98*t*cos(a)+lift*sin(a)))))
            m.vertices.append((*point,*normal,.5+.5*sin(a),5+.951*t))
    tip=len(m.vertices)
    m.vertices.append((*centre(1),*axis,.5,5.951))
    for j in (0,6,12):
        for k in (1,4):m.far[first+1+j+k]=first+j+k
    for k in range(6):
        a,b=first+1+k,first+1+(k+1)%6
        idx.extend((first,b,a,tip,a+12,b+12))
        for j in (0,6):
            idx.extend((a+j,b+j,b+j+6,a+j,b+j+6,a+j+6))


def _fronds(m,p,u,n,size,rng):
    lean=rng.uniform(-.23,.23)
    for j in range(rng.randint(3,6)):
        length=size*rng.uniform(.32,1.02)
        fork=rng.random()<.41
        band=6 if fork else 4
        width=rng.uniform(.009,.023) if fork else rng.uniform(.022,.052)
        drift=lean+rng.uniform(-.38,.38)
        phase=rng.uniform(0,tau)
        # Forks share positions and bend weights up to their split.
        for branch in ((-1,1) if fork else (0,)):
            rows=[];mask=[]
            for k in range(11):
                t=k/10
                split=branch*max(0.,t-.4)
                sway=drift*t+split*.235+.062*sin(phase+7*t)*t
                mid=add(p,add(mul(u,sway*length),(0,-length*t,0)))
                bow=sin(2.64*t)*(.12+.047*sin(phase+8*t))+.09*t-.01
                mid=add(mid,mul(n,bow*size+.072*split))
                twist=sin(phase+6*t+5*split)*1.12
                r=size*width*(.075+sin(t*3.1)**.68)*(.92+.2*sin(phase+25*t))
                w=mul(add(mul(u,cos(twist)),mul(n,sin(twist))),r)
                left=minus(mid,mul(w,1.+.21*sin(phase+32*t)))
                right=add(mid,mul(w,1.+.19*cos(phase+23*t)))
                rows.append((left,right) if fork else (left,add(mid,mul(n,r*.31)),right))
                mask.append([band+.93*t]*len(rows[-1]))
            start=4 if branch==1 else 0
            _skin(m,rows[start:],mask[start:])
            _skin(m,[row[::-1] for row in rows[start:]],mask[start:])


def _colony(m, origin, ab, ac, rng):
    normal=unit(cross(ab,ac))
    if abs(normal[1])>.86:return
    u=unit(cross(normal,(0,1,0)))
    v=cross(u,normal)
    size=rng.uniform(.64,1.18)
    # Mussels share a prevailing lean and favour the lower, wetter faces.
    bed=rng.random()<(.68 if origin[1]<.88 else .25)
    lean=rng.uniform(0,tau)
    for j in range(rng.randint(5,10)):
        s,t=rng.random(),rng.random()
        if s+t>1:s,t=1-s,1-t
        # Concentrate the brood around a holdfast, leaving bare stone between beds.
        if j%3:
            s=.21+.43*s
            t=.23+.43*t
        p=add(origin,add(mul(ab,s),mul(ac,t)))
        a=lean+rng.uniform(-1.12,1.12)
        axis=add(mul(u,cos(a)),mul(v,sin(a)))
        if bed and rng.random()<.75:
            _mussel(m,p,axis,normal,size*rng.uniform(.053,.142),rng)
        else:
            _barnacle(m,p,axis,cross(axis,normal),normal,size*rng.uniform(.012,.043),rng)
    if rng.random()<.29 and .4<p[1]<1.3:
        _fronds(m,p,u,normal,size,rng)


def _cage(m, p, along, normal, radius, rng):
    # Cover is missing here. Rods run back into intact concrete on either side;
    # a few lengths have parted and bent away from the grid.
    def bar(x,y,offset):
        return add(add(add(p,mul(along,x)),(0,y,0)),mul(normal,offset))
    for i in range(-int(radius*2.2),int(radius*2.2)+1):
        if rng.random()<.18:continue
        x=i*.314
        a=bar(x,-1.54,-.18);b=bar(x,.97,-.18)
        if rng.random()<.36:
            c=bar(x,.34,-.14)
            _rod(m,b,c,.032)
            _rod(m,c,bar(x+rng.uniform(-.16,.16),-.22,.16),.03,.018)
        else:_rod(m,a,b,.031)
    for j in (-1,0,1):
        if j and rng.random()<.37:continue
        y=j*.36+.052
        mid=bar(-.31,y-.053,-.11)
        for f in (-1,1):
            elbow=bar(f*(radius+.17),y,-.14)
            _rod(m,mid,elbow,.024)
            _rod(m,elbow,bar(f*(radius+.35),y-.05,-.86),.024)


def caisson(m, outline, top, seed, ruin=False):
    """Cut a surf notch and isolated losses of cover into a continuous solid."""
    rng=Random(seed)
    center=np.mean(outline,axis=0)
    base=center[1]
    stride=.64 if ruin else .108 if top<3 else .227
    tide=6.1 if ruin else .72
    reach=2.37 if ruin else .67
    start=1.6 if ruin else -1.14
    steps=ceil((top-start)/stride)
    profile=[];corners=[];pockets=[]
    for side,a in enumerate(outline):
        b=outline[(side+1)%len(outline)]
        length=dist(a,b)
        along=unit(minus(b,a));normal=cross((0,1,0),along)
        count=ceil(length/stride)
        corners.append(len(profile))
        for i in range(count):
            x=(i+(rng.uniform(-.24,.24) if i else 0))*length/count
            profile.append(add(a,mul(along,x)))
        # Erode a few corners as well as broad bays. Use world distances along
        # the outline so the same bite continues across the bevel.
        if length<2:
            if rng.random()<.68:
                p=rng.choice((a,b))
                pockets.append((p[0],p[2],rng.uniform(.42,1.16),tide+.14,rng.uniform(.36,.77)))
            continue
        bays=max(1,round(length/5.4))
        for j in range(bays):
            station=(j+rng.uniform(.22,.78))*length/bays
            p=add(a,mul(along,station))
            radius=rng.uniform(1.13,2.16)
            if ruin:radius*=1.7
            h=tide+reach*rng.uniform(-.28,1.08)
            height=rng.uniform(.46,1.26)*reach
            pockets.append((p[0],p[2],radius,h,height))
            q=add(p,mul(along,rng.choice((-1,1))*.83*radius))
            pockets.append((q[0],q[2],radius*.59,h+.52*height,height*.64))
            if not ruin and (length<6 or (j+side)%2==0):
                _cage(m,(p[0],h,p[2]),along,normal,min(radius,station-.54,length-station-.54),rng)
    corners.append(len(profile))
    rows=[];wear=[]
    for k in range(-1,steps+1):
        row=[];mask=[]
        for x,_,z in profile:
            y=base if k<0 else start+(top-start)*(k+(rng.uniform(-.3,.3) if k<steps else 0))/steps
            depth=0.
            if 0<=k<steps:
                tooth=sin(9.93*x+7.6*z+8*y)*.082+rng.uniform(-.108,.108)
                wave=(y-tide)/reach+.22*sin(2.75*x+1.33*z)+tooth
                shelf=exp(-wave*wave*.85)*(.168+.097*sin(x*1.76+z*2.6)+.59*tooth)
                # Fractures follow the bars, not circular holes in the wall.
                cut=max(1-(((x-u)**2+(z-v)**2)/(r*r))**2-((y-h)/height)**4 for u,v,r,h,height in pockets)
                loss=min(1,max(0,(cut+tooth*1.86+.24*sin(4*x+7*z+6*y))*1.6))
                chips=max(0,tooth+.072*sin(12*y-3*x+z)-.097)*exp(-wave*wave*.43)
                depth=max(0,shelf+(.364+tooth+.071*sin(9*x-6*z))*loss+chips)
                if ruin:depth*=1.64
            radial=unit((x-center[0],0,z-center[2]))
            row.append(minus((x,y,z),mul(radial,depth)))
            mask.append(min(.93,depth*1.74))
        rows.append(row+[row[0]]);wear.append(mask+[mask[0]])
    for a,b in zip(corners,corners[1:]):
        first=_skin(m,[r[a:b+1] for r in rows],[r[a:b+1] for r in wear])
        _face(m,[(center[0],top,center[2]),rows[-1][b],rows[-1][a]],0)
        _face(m,[(center[0],base,center[2]),rows[0][a],rows[0][b]],0)
        if ruin:continue
        for j in range(a,b):
            if rng.random()>.51+.31*sin(.52*j):continue
            crest=.82+.19*sin(j*.51)+rng.uniform(-.32,.27)
            k=min(range(1,steps+1),key=lambda i:abs(rows[i][j][1]-crest))
            _bed(m,first+6*(k*(b-a)+j-a),rng)
            if k>1 and rng.random()<.47:
                _bed(m,first+6*((k-1)*(b-a)+j-a),rng)


def collar(m, outline, top, seed):
    """Separate rolled plates on a dark backing. Tear from the lower free edge."""
    rng=Random(seed)
    for i,a in enumerate(outline):
        b=outline[(i+1)%len(outline)]
        d=dist(a,b);u=unit(minus(b,a));n=cross((0,1,0),u)
        def at(s,y,offset):return add(add(a,mul(u,s)),add((0,y-a[1],0),mul(n,offset)))
        count=ceil(d/2.45)
        for j in range(count):
            left=j*d/count+.012;right=(j+1)*d/count-.012
            notch=rng.uniform(.12,.88);depth=.67*rng.random()**1.7
            curl=rng.uniform(.023,.243)
            low=[];high=[];toe=[];inside=[]
            samples=ceil((right-left)/.057)
            age=rng.uniform(.018,.29)
            seams=[]
            for k in range(samples+1):
                t=k/samples;s=left+(right-left)*t
                bite=depth*exp(-((t-notch)/(.035+.77*age))**4)
                chip=.032*sin(21*t+left)+rng.uniform(-.054,.062)
                y=a[1]+.048+bite*rng.uniform(.62,1.14)+chip*(.19+3.4*age)
                offset=.026+curl*bite+sin(9*t+left)*.016
                seams.append(.27*exp(-((min(s-left,right-s)-.079)/.057)**2))
                high.append(at(s,top,.015))
                low.append(at(s,y+.052,offset))
                toe.append(at(s,y,offset+.096*bite))
                inside.append(at(s,y+.031,-.127))
            _skin(m,[inside,toe,low,high],[[1.95]*len(seams),[1.86]*len(seams),
                  [1.37+age+.9*x for x in seams],[1+age+x for x in seams]])
            for k in (0,-1):
                s=left if k==0 else right
                pts=[inside[k],toe[k],low[k],high[k],at(s,top,-.127)]
                _face(m,pts[::-1] if k==0 else pts,1.68)
            _face(m,[high[0],at(left,top,-.127),at(right,top,-.127),high[-1]],1.31)
            for s in (left+.081,right-.081):
                for y in (top-.132,top-.354):
                    if y<low[round((s-left)*samples/(right-left))][1]+.061:continue
                    _rod(m,at(s,y,-.046),at(s,y,.048),.079,.073)
                    _rod(m,at(s,y,.044),at(s,y,.083),.054,.047)


def piling(m, x, z, radius, seed):
    # Oysters root on the lower lip of a drum, with long clean gaps between beds.
    rng=Random(seed)
    for j in range(round(radius*6)):
        a=rng.uniform(0,tau)
        for k in range(rng.randint(2,5)):
            # Both drums have 32 facets. Project to a plane, not a circumsphere.
            angle=(floor(a*32/tau)+.5)*tau/32
            n=(cos(angle),0,sin(angle))
            tangent=(-n[2],0,n[0])
            y=rng.uniform(.28,.74)
            p=add((x,y,z),mul(n,radius*cos(tau/64)))
            p=add(p,mul(tangent,rng.uniform(-.16,.016)))
            _colony(m,p,(0,.15,0),mul(tangent,.18),rng)
            a+=.21/radius


def buffer(m, x, z, seed):
    # Steel rubbing strips on the outside of the floating harbour, interrupted
    # at old welds. Buckling does not protrude into the boat's approach.
    rng=Random(seed)
    side=1 if x>0 else -1
    for j in (-1,0,1):
        low=rng.uniform(.18,.71)
        h=rng.uniform(1.46,1.59)
        s=z+j*.35
        buckle=rng.uniform(-.024,.064)
        def at(y,w,k):return (x+side*(.217+k),y,s+side*w)
        rows=[]
        for y,k in ((low,buckle),(.84,buckle),(1.28,.014),(h,.022)):
            tear=.104 if y==low else .019
            rows.append([at(y+rng.uniform(-tear,tear),w,k+fold) for w,fold in
                        ((-.146,-.063),(-.092,.056),(.062,.071),(.143,-.065))])
        first=_skin(m,rows,[[v]*4 for v in (1.89,1.57,1.36,1.08)])
        _face(m,rows[0],1.86)
        _face(m,rows[-1][::-1],1.32)
        _rod(m,at(h-.11,0,0),at(h-.11,0,.126),.057)
        for k in range(6):
            if rng.random()<.49:_bed(m,first+6*k,rng)
