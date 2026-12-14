"""Floating tenements, abandoned commuter train, scaffolding and communications."""
from shipyard import *
import shipyard as kit
def start():
    global B,T,S,m
    begin();B,T,S,m=kit.B,kit.T,kit.S,kit.m
def string(a,b,sag,r,n,lit=True):
    p=a
    for j in range(1,n+1):
        t=j/n;q=add(add(a,mul(minus(b,a),t)),(0,-4*t*(1-t)*sag,0))
        T(p,q,r,'tar',5);p=q
        if lit and j<n and j%2==0:
            drop=rand(.11,.51)
            drum(p[0],p[1]-drop,p[2],.027,drop,'tar',5)
            S(add(p,(0,-drop,0)),(.096,.127,.096),pick(['warm','warm','amber']),6,4)
def flag(a,b,h,col):
    def p(u,v):
        return add(add(a,mul(minus(b,a),u)),(.25*sin(u*7+v*.51),-u*.27-v*h*(1+sin(u*16)*.04),.23*sin(u*11-v*2)))
    for j in range(8):
        u=j/8
        fin(p(u,0),p(u+.125,0),p(u+.125,1),p(u,1),col)
def sail(x,yy,z,w,h,c):
    def p(u,v):
        # Cambered lugsail, flared leech and taut horizontal battens.
        q=1-.546*v**2+.163*sin(pi*v)
        edge=v*.336-.119*sin(pi*v)
        return (x+w*(q*u+edge-.038),yy+v*h+(u-.34)*(1.764*v+.328)+.83*sin(pi*u)*(.3+v)+.74*v*v,
                z-2.45*sin(pi*u)*(1-.41*v)+.189*sin(pi*8*v)*sin(pi*u)+.072*sin(33*u+v*5.1))
    mat={'flare':'vermilion','ochre':'saffron','bone':'linen','moss':'teal'}[c]
    for j in range(26):
        for k in range(32):
            u=j/26;v=k/32
            quad=[(u,v),(u+1/26,v),(u+1/26,v+1/32),(u,v+1/32)]
            m.polygon([p(*uv) for uv in quad],mat,quad)
    for j in [0,12]:
        for k in range(14):T(p(j/12,k/14),p(j/12,(k+1)/14),.069,'iron')
    for k in range(9):
        for j in range(13):T(p(j/13,k/8),p((j+1)/13,k/8),.053 if k else .121,'tar' if k%3 else 'rust')
        for u in (0,1):
            S(p(u,k/8),(.119,.119,.137),'brass',8,6)
    line(p(0,0),(x-.2,2,z-2),.062,'tar',.13)
    line(p(1,0),(x+w+.7,3,z-2),.053,'tar',.23)
    line(p(0,1),(0,30,1),.05,'tar',.4)
    line(p(1,1),(0,30,1),.046,'tar',.61)
    line(p(1,1),(x+w+3,3,z+5),.043,'tar',.27)
def bumper(x,yy,z,R):
    p=lambda a:(x+R*cos(a),yy+R*sin(a),z)
    for k in range(12):T(p(k*tau/12),p((k+1)*tau/12),R*.33,'tar',6)
    T((x,yy+R,z),(x,yy+R+1,z+.36),.044,'rust',5)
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
def module(x,y,z,w,d,c,front):
    slab(x,y,z,w,2.84,d,.23,c,.08)
    f=z-d*.5
    for t in [-1,1]:
        B(x+t*(w*.5-.08),y,f,.19,2.91,.19,'iron')
        B(x,y+(1.38+1.367*t),f-.05,w,.162,.21,'iron')
        B(x+t*w/2,y+1,z,.168,1.04,d*.68,'glass')
        for j in range(3):
            bay(x+t*(w/2+.1),y+1.11,z+(j-1)*d*.195,.045,.71,d*.17,pick(['portlight','glass','glass','warm','portlight']))
    B(x,y+1,f-.06,w*.87,1.42,.18,'tar')
    for i in range(5):
        X=x+(i-2)*w*.162
        bay(X,y+1.137,f-.167,w*.134,1.053,.061,pick(['portlight','portlight','warm','glass','glass','moss']))
        B(X,y+1.88,f-.208,w*.14,.061,.041,'iron')
    # The homebound approach looks straight at the northern service galleries.
    back=z+d*.5+.05
    if z>5.1:
        B(x,y+1.061,back,w*.899,1.281,.146,'tar')
        for j in range(6):
            X=x+w*(j-2.5)*.145
            bay(X,y+1.166,back+.08,w*.129,.983,.101,['glass','portlight','glass','warm','glass','portlight'][(j+int(x+y))%6])
            B(X,y+1.771,back+.163,w*.13,.06,.057,'iron')
            B(X+.353,y+.18,back+.96,.054,.932,.063,'iron')
        B(x,y+.08,back+.55,w+.26,.157,1.235,'ash')
        B(x,y+1.056,back+.969,w+.06,.055,.084,'bone')
        B(x,y+2.392,back+.37,w+.311,.164,.897,'iron')
        B(x-w*.137,y+2.291,back+.813,w*.291,.102,.065,'portlight')
        for t in [-1,1]:T((x+t*w*.45,y+.237,back+.91),(x+t*w*.45,y+2.454,back+.403),.071,'rust')
        for j in range(4):
            X=x-.91+j*.561
            B(X,y+.222,back+.54,.456,.394+.251*cos(j+x),.49,['rust','moss','tar','iron'][j])
    if not front:return
    B(x,y+.16,f-.53,w+.25,.19,1.27,'iron')
    for t in [-1,1]:
        T((x-w*.5,y+1.05+.28*t,f-1.055),(x+w*.5,y+1.05+.28*t,f-1.055),.038,'bone' if t==1 else 'iron')
        T((x+t*w*.42,y+1.72,f-.08),(x+t*w*.42,y+2.48,f-1.45),.047,'iron')
    for j in range(5):drum(x+w*(j-2)*.25,y+.26,f-1.055,.038,1.12,'iron',5)
    c=pick(['moss','flare','rust','ochre','ash'])
    for k in range(8):
        a=x-w*.5+k*w*.125
        fin((a,y+2.766,f),(a+w*.125,y+2.766,f),(a+w*.125,y+2.48,f-1.43),(a,y+2.48,f-1.43),c if k%3 else 'bone')
        B(a+w*.0625,y+2.31,f-1.42,w*.125,.18,.063,c if k%3 else 'bone')
    if R.random()<.63:B(x+.27,y+2.368,f-1.16,w*.57,.061,.09,'warm')
    for i in range(3):B(x+rand(-.35,.35)*w,y+.27,f-.44,rand(.37,.82),rand(.47,.91),.62,pick(['rust','ash','iron']))
def crane(x,y,z,t):
    drum(x,y,z,.74,2.16,'ochre')
    B(x,y+2.14,z,2.37,1.63,1.87,'rust')
    B(x,y+2.97,z-1,1.64,.622,.22,'glass')
    a=(x,y+3.81,z);b=(x+t*6.82,y+7.25,z-.43)
    for off in [-.41,.41]:
        for dz in [-.29,.29]:
            T(add(a,(0,off,dz)),add(b,(0,off,dz)),.078,'ochre')
    for j in range(11):
        def q(k):return add(add(a,mul(minus(b,a),k/11)),(0,.41*(-1)**k,-.29))
        T(q(j),q(j+1),.069,'ochre')
    T(a,add(a,(0,3.7,0)),.147,'iron')
    T(add(a,(0,3.7,0)),b,.047,'tar')
    T(add(a,(0,3.7,0)),add(a,(-t*1.16,-1,0)),.042,'tar')
    T(b,add(b,(0,-4,0)),.047,'tar')
    T(add(b,(0,-4,0)),add(b,(0,-4.61,0)),.23,'rust')
    S(add(b,(0,.425,0)),(.142,.152,.145),'red',8,4)
def haven(idx):
    start()
    for j in range(6):
        x=(j-2.5)*4.35
        T((x,-.39,-11),(x,-.39,11),1.656,'iron',16)
        for z in [-10.8,-7,0,7,10]: T((x,-.39,z),(x,-.39,z+.49),1.743,'rust',16)
    slab(0,1.021,0,26,1.062,22,1.89,'tar',.196)
    slab(0,1.836,0,26.21,.36,22.31,1.61,'ash',.115)
    for j in range(3):
        for i in [-1,0,1]:
            x=i*7.72+rand(-.52,.52);z=j*6.1-4.38+rand(-.7,.76)
            kmax=([2,1,2],[2,3,1],[3,4,3])[j][i+1]
            if idx==1:kmax=([1,2,1],[2,2,3],[3,2,3])[j][i+1]
            for k in range(kmax):
                y=2.21+k*2.955
                module(x+rand(-.32,.46),y,z,rand(6.24,7.11),5.15,pick(['ochre','rust','bone','ash','iron','moss']),j==0)
            y+=2.9
            for u in range(4):
                X=x+u*1.53-2.34
                if u%2==1:
                    drum(X,y,z,.59,1.33,pick(['rust','iron','bone']),10)
                    drum(X,y+.94,z,.603,.081,'tar',10)
                else:B(X,y,z,1.32,.61,2.81,'iron')
            if j>0:
                ht=rand(2,8)
                drum(x,y,z,.077,ht,'tar')
                drum(x,y+ht,z,.094,.27,'red')
    # Sloping spars, comms mast, stays, signal flags
    for t in [-1,1]:
        x=t*10.897
        drum(x,2,-8,.166,20,'iron')
        drum(x,22,-8,.166,.34,'amber')
        string((x,22,-8),(0,30,1),2,.053,21,False)
        string((x,22,-8),(t*12,4,10),1.41,.055,21,False)
        string((x,22,-8),(t*12,3,-10),.25,.048,16,False)
        for i in range(9):
            T((x,11+i,-8),(x+t*(.48-i*.04),11+i,-8),.045,'tar')
        flag((x,21.6,-8),(x+t*2.75,21.6,-8),.885,'flare')
        drum(t*12,2,-9.3,.104,7.73,'iron',8)
        drum(t*12,9.5,-9.3,.134,.4,'warm',8)
        string((t*12,9.63,-9.3),(t*1.24,6.47,-9.4),1.47,.035,24)
        for k in range(4):
            a=t*(6.21+1.064*k)
            flag((a,9.66,-7.14),(a+t*.87,9.66,-7.14),rand(.44,1.23),pick(['bone','moss','flare']))
        for i in range(6):
            X=t*(i*2+.78);Y=rand(.66,1.2)
            if i not in (1,4):bumper(X,Y,-11.34,rand(.49,.75))
            B(X,1.67,-11.09,.54,.121,.21,'amber' if i%3==0 else 'ochre')
            if i%2==0:drum(X,2.1,-10.46,.114,1.391,'iron',8)
        for i in range(7):
            z=3*i-9
            B(t*13.13,.64,z,.44,1.6,1.31,'tar')
            B(t*13.15,1.61,z,.47,.25,1.33,'rust' if i%2 else 'bone')
        T((t*.77,3.257,-10.46),(t*10.75,3.257,-10.46),.049,'nickel')
    crane(-11 if idx==0 else 11,2.19,-1,-1 if idx==0 else 1)
    drum(0,3,1,.47,27.2,'ash')
    for i in range(6):
        drum(0,17+i*2,1,1.62-i*.131,.32,'iron')
        drum(0,17.18+i*2,1,1.633-i*.131,.09,'portlight')
    T((0,29,1),(0,33,1),.094,'iron')
    drum(0,32.86,1,.194,.59,'red')
    sail(-10.8,9.29,-7.91,9.61,13.21,'flare' if idx==0 else 'bone')
    sail(.35,11.71,-6.73,10.27,16.39,'ochre' if idx==0 else 'moss')
    for t in [-1,1]:
        drum(t*11.733,1.84,10.31,.154,11.624,'iron')
        drum(t*11.733,13.42,10.31,.166,.37,'warm')
        for j in range(5):
            bumper(t*(1.43+2.32*j),1,11.527,.713)
            B(t*(1.43+j*2.32),1.559,11.51,.67,.117,.139,'amber')
        for j in range(3):
            line((t*11.73,12.93-j*1.44,10.34),(t*2.778,10-j*.912,12.839),.042,'tar',.86+j*.42)
        drum(t*2.778,1.86,12.841,.11,8.242,'iron')
        B(t*5.95,1.738,11.741,11.89,.422,3.12,'iron')
    string((-11.73,13.42,10.31),(11.73,13.42,10.31),3.81,.05,42)
    # Cylinders, dockside cases, loading bridge and lit vertical rescue emblem
    for j in range(23):
        x=rand(-11.3,11.3);z=rand(-9.88,-8.56)
        if abs(x)<1.5:continue
        if j%2:drum(x,2.21,z,.351,.898,pick(['moss','rust','bone']),10)
        else:B(x,2.21,z,.779,rand(.422,1.396),.931,pick(['rust','ash','iron']))
    for i in range(7):B(0,.5+i*.24,-13.28+i*.514,2.21,.215,.56,'nickel' if i%2 else 'iron')
    for t in [-1,1]:
        T((t,.45,-13.62),(t,2.15,-10.2),.115,'iron')
        drum(t*1.24,1.93,-9.4,.091,4.72,'nickel',8)
    B(1.04,3.78,-9.52,2.03,4.01,.24,'iron')
    B(1.04,3.89,-9.671,1.91,3.82,.133,'rust')
    m.face((.09,3.9,-9.75),(.09,7.7,-9.75),(1.99,7.7,-9.75),(1.99,3.9,-9.75),'station')
    insignia(1.04,6.74,-9.78,1.53,'warm')
    for x in (.061,2.019):
        drum(x,3.87,-9.74,.043,3.85,'brass',10)
        for yy in (4,7.61):S((x,yy,-9.78),(.082,.082,.06),'nickel',8,6)
    save('Haven'+str(idx))
def gantry():
    start()
    for t in [-1,1]:
        for j in range(-8,9):
            x=j*3
            T((x,23,t*4.6),(x+3,21.38,t*4.6),.143,'rust')
            T((x+3,21.38,t*4.6),(x+3,23,t*4.6),.14,'ash')
        B(0,21.27,t*4.6,52,.241,.62,'iron')
        for k in range(3):
            T((-26,22+k*.49,t*4.121),(26,22+k*.49,t*4.121),.187,'iron' if k else 'rust',8)
        T((0,11,t*3),(t*10,22,t*4.31),.83,'ash',8)
        T((0,11,t*3),(-t*10,22,t*4.31),.83,'ash',8)
        B(0,2,t*3.416,2.5,16,.49,'iron')
        for k in range(7):B(0,4+k*1.2,t*3.715,2.1,.37,.2,'rust' if k%2 else 'ochre')
        T((t*20,25,4),(t*20,32,4),.143,'iron',8)
        T((t*20,32,4),(t*20,32,-2),.102,'tar')
        B(t*20,31.77,-1,1,.1,.33,'warm')
        line((t*20,31.4,2),(t*26,31.03,2),.149,'tar',.14)
        line((t*20,31.4,-1),(t*26,31.03,-1),.1,'tar',.14)
    for z in [-1,2]:line((-20,31.4,z),(20,31.4,z),.104,'tar',.98)
    slab(0,2,0,8.61,1.139,8.41,.81,'rust')
    for k in range(4):
        line((-10+k*.24,21.771,-4.68),(6,20.9,-4.68),.095,'iron',3.71-k*.56)
    save('Gantry')
def train():
    start()
    for j in range(-1,2):
        x=j*15.51
        slab(x,25.37,0,15.5,1.041,4.15,.61,'tar',.167)
        slab(x,26.3,0,15.05,3.84,4.22,.53,'bone',.24)
        slab(x,26.77,0,15.13,.42,4.28,.53,'flare')
        slab(x,27.46,0,15.123,1.767,4.26,.47,'glass')
        B(x,30,0,11.65,.71,2.77,'ash')
        for t in [-1,1]:
            for i in range(9):
                X=x+(i-4)*1.48
                B(X,27.7,t*2.173,1.19,1.25,.12,pick(['glass','glass','portlight','glass','iron']))
                B(X-.69,27.42,t*2.186,.15,1.831,.048,'iron')
            for i in [-1,1]:
                X=x+i*4.45
                B(X,26.28,t*2.263,1.51,3.15,.149,'rust')
                B(X,27.69,t*2.358,1.198,1.279,.057,'glass')
                B(X,26.32,t*2.39,.097,3.06,.076,'iron')
                B(x+t*7.57,26.87,i*1.22,.13,.35,.43,'red')
    for z in [-2,2]:
        line((-21,30,z),(-26,19,z-4.6),.062,'tar',2)
        line((-21,30,z),(-33,22,z-2.7),.081,'iron',1.7)
    save('CityLine')
def perch(i):
    start()
    W,H=[(25,73.74),(30,93.97),(25,109.85),(30,124.47)][i];D=W*.8
    for t in [-1,1]:
        z=t*(D/2+.41)
        for k in range(-4,5):
            x=k*W*.072
            B(x,1,z,.147,H-1.081,.746,'iron')
            if k%3==0:B(x,1,z+t*.4,.138,H-1.28,.081,'nickel')
        for k in range(int(H/3.9)):
            Y=k*3.9
            if k%4==0:
                B(0,Y+.038,z,W*.733,.51,1.35,'ash')
                for side in (-1,1):
                    B(side*W*.428,Y+.038,z,W*.131,.51,1.37,'rust')
            if R.random()<.22:
                X=rand(-5,5)
                B(X,Y,z,7.26,3.2,2.78,'iron')
                B(X,Y+1.151,z+t*1.433,6.52,1.4,.116,pick(['glass','moss','glass']))
                for k in range(3):
                    B(X-2.2+k*2.1,Y+1.216,z+t*1.546,1.839,1.098,.115,pick(['glass','glass','portlight','glass']))
                B(X,Y+3,z,7.72,.171,3.166,'rust')
        for j in range(11):
            X=rand(-W*.41,W*.41);ht=rand(4,22)
            T((X,H-2,z),(X+rand(-4,4),H+ht,z-.91),rand(.096,.37),'iron',5)
        X=W*.51*t
        for j in range(int(H/8)):
            Y=j*7.8
            T((X,Y,-D*.36),(X,Y+7.8,0),.282,'ash')
            T((X,Y,0),(X,Y+7.8,-D*.36),.282,'iron')
            if j%3==1:B(X,Y,-D*.19,1.23,.593,D*.56,'rust')
        for k in range(4):
            Z=-D*.35-.65*k
            T((X,13,Z),(X,H,Z),.16,'iron')
            if k%2==0:
                line((X,H-4,Z),(X+rand(-3,3),H-rand(31,61),Z-4),.129,'tar',3)
        for k in range(3):
            line((X*.97,H*.78,-D*.51),(X*1.03,H*.39,-D*.57),.097,'iron',rand(11,24))
        # Saturated light slits are sparse enough to read through salt haze.
        if i==1 or i==2:
            B(X*.62,H*.65,z+t*1.28,.5,H*.219,.491,'aqua' if t<0 else 'amber')
            B(X*.62,H*.63,z+t*.95,2.5,H*.26,.65,'iron')
    if i%2:
        crane(-W*.34,H,-3,-1)
        T((-W*.34,H+4,-3),(W*.59,H+15,1),.66,'rust',6)
        line((W*.59,H+15,1),(W*.59,H-19,1),.204,'tar',1.5)
    save('Shell'+str(i))
if __name__=='__main__':
    haven(0);haven(1);gantry();train()
    for i in range(4):perch(i)
    with (ROOT/'scripts/breakwater.lua').open("w") as f:
        f.write('return {\n')
        for name,slots in catalog.items():f.write("  "+name+"={"+",".join(map(repr,slots))+"},\n")
        f.write("}\n")
