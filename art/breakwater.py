"""Floating tenements, abandoned commuter train, scaffolding and communications."""
from shipyard import *
import shipyard as kit
from occlusion import bake_structure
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
    # Smooth the belly but keep the radial creases along the eight reef points.
    for k in range(65):
        for j in range(49):
            u=j/48;v=k/64
            n=unit(cross(minus(p(u+.001,v),p(u-.001,v)),minus(p(u,v+.001),p(u,v-.001))))
            i=len(m.vertices)
            m.vertices.append((*p(u,v),*n,u,v))
            if k and j:m.groups[mat].extend((i-50,i-49,i,i-50,i,i-1))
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
    # A bridle of running sheets returns the load to the winch on the quay.
    side=-1 if x<0 else 1
    end=0 if x<0 else 1
    for i in (1,3,5,7):
        join=add(p(end,i/8),(side*.89,-1.59,-.31))
        for j in (i,i+1):line(p(end,j/8),join,.026,'ash',.04,3)
        T(join,add(join,(0,-.24,0)),.095,'nickel',8)
        line(join,(side*11.71,2.65,-9.38),.024,'tar',.43)
def bumper(x,yy,z,R):
    p=lambda a:(x+R*cos(a),yy+R*sin(a),z)
    for k in range(12):T(p(k*tau/12),p((k+1)*tau/12),R*.33,'tar',6)
    T((x,yy+R,z),(x,yy+R+1,z+.36),.044,'rust',5)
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
        fabric=c if k%3 else 'bone'
        # Tension at the frame, with a sagging hem between the tied eyelets.
        def hem(t,drop):
            belly=sin(t*pi)
            return (a+t*w*.125,y+2.48-.063*belly-drop*(.096+.139*belly),f-1.43-.072*belly+.052*drop)
        for i in range(6):
            u,v=i/6,(i+1)/6
            fin((a+u*w*.125,y+2.766,f),(a+v*w*.125,y+2.766,f),hem(v,0),hem(u,0),fabric)
            fin(hem(u,0),hem(v,0),hem(v,1),hem(u,1),fabric)
        T((a,y+2.42,f-1.39),(a,y+2.71,f),.023,'iron',5)
    T((x-w*.5,y+2.42,f-1.39),(x+w*.5,y+2.42,f-1.39),.051,'ash')
    for side in (-1,1):
        X=x+side*(w*.5-.16)
        drum(X,y+.22,f-.25,.068,2.47,'iron',8)
        for h in (.49,1.96):drum(X,y+h,f-.25,.089,.067,'nickel',8)
    line((x-w*.45,y+.79,f-.16),(x+w*.42,y+.87,f-.16),.039,'tar',.32)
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

def watch():
    # A salvaged station clock marks the entrance. Leave the gangway below it open.
    for side in (-1,1):
        x=side*1.82
        for z in (-10.71,-8.92):
            B(x,2.07,z,.25,5.76,.25,'rust')
            B(x,2.16,z,.4,.42,.4,'iron')
            T((x,3.72,z),(x*.5,5.12,z),.117,'ash')
        for y in (2.75,4.09,5.43):
            T((x,y,-10.71),(x,y+1.34,-8.92),.094,'iron')
            B(x,y,-9.815,.23,.151,1.82,'iron')
        line((x,7.45,-9.61),(side*10.897,13,-8),.045,'tar',.98)
        B(x,4.72,-11.08,.71,.176,.75,'iron')
        B(x,4.61,-11.09,.53,.12,.59,'warm')
        # Roof floodlights in a folding steel yoke.
        drum(x,7.84,-10.5,.108,.68,'iron')
        for k in (-1,1):B(x+k*.28,8.39,-10.5,.055,.39,.22,'nickel')
        T((x,8.84,-10.21),(x,8.63,-10.81),.32,'iron',14)
        T((x,8.63,-10.81),(x,8.61,-10.859),.255,'warm',14)
        for i in (-1,0,1):
            T((x+i*.12,8.41,-10.8),(x+i*.12,8.84,-10.965),.024,'tar',5)
    slab(0,5.02,-9.76,5.09,.33,3.02,.36,'iron',.074)
    slab(0,5.35,-9.61,4.881,2.381,2.51,.29,'ochre',.074)
    for j in (-2,-1,1,2):
        bay(.851*j,5.92,-10.893,.731,1.36,.13,'glass' if j==-2 else 'portlight')
    for side in (-1,1):
        for j in (-1,1):bay(2.449*side,5.92,-9.64+j*.535,.078,1.35,.897,'glass' if side==1 else 'portlight')
    slab(0,7.58,-9.83,5.481,.192,3.32,.31,'rust',.064)
    slab(0,7.772,-9.83,5.382,.094,3.22,.265,'ash')
    for j in range(20):T((-2.59,2.42+j*.301,-10.69),(-1.82,2.42+j*.301,-10.69),.033,'nickel')
    drum(-2.59,2.11,-10.69,.046,6.43,'iron')
    for i in (-1,1):
        drum(.54*i,7.86,-9.56,.052,2.37+i*.52,'ash')
    line((-.54,9.69,-9.56),(.54,10.74,-9.56),.022,'tar',.27)
    clock()

def clock():
    y=6.48
    T((0,y,-10.72),(0,y,-11.35),1.21,'iron',40)
    T((0,y,-11.34),(0,y,-11.41),1.148,'brass',40)
    a=[-tau*j/40 for j in range(40)]
    m.polygon([(1.028*cos(t),y+1.028*sin(t),-11.427) for t in a],'station',
              [(.5+.484*cos(t),.5-.484*sin(t)) for t in a])
    for t in a[::4]:S((1.09*cos(t),y+1.09*sin(t),-11.428),(.044,.044,.039),'nickel',6,4)
    for u,v,r in ((.234,-.644,.078),(.884,.167,.054)):
        T((-.2*u,y-.2*v,-11.47),(u,y+v,-11.47),r,'tar',6,.032)
    T((0,y,-11.436),(0,y,-11.535),.123,'rust',12)

def landing():
    # Decommissioned drum converted to a nursery. Its soil lines up with the
    # story tree at (-38, 2.23, 26) after the home port's -18 degree rotation.
    x,z=-.213,-13.6
    for y,r,h,col in [(-.84,2.18,2.86,'iron'),(.69,2.27,.41,'tar'),(1.16,2.21,.64,'rust'),
                      (1.66,2.26,.13,'bone'),(1.91,2.35,.25,'iron'),(2.08,2.17,.15,'tar')]:
        drum(x,y,z,r,h,col,32)
    for j in range(24):
        a=tau*j/24;u,v=cos(a),sin(a)
        drum(x+2.25*u,2.15,z+2.25*v,.069,.064,'nickel',6)
        if j%2==0:drum(x+2.21*u,.43,z+2.21*v,.108,1.54,'ash',7)
        if j%3==0:
            T((x+2.13*u,1.84,z+2.13*v),(x+2.48*u,.19,z+2.48*v),.179,'tar',9)
    for t in (-1,1):
        X=x+t*1.51
        drum(X,2.08,z,.12,.52,'rust')
        drum(X,2.57,z,.189,.079,'ash')
        line((X,2.42,z),(t*3.93,1.47,-14.26),.061,'bone',.395)
        T((X,1.4,z+1.06),(t*2.2,1.56,-11),.176,'iron')
    for i in range(4):
        T((x-.34,.63+i*.39,z-2.373),(x+.34,.63+i*.39,z-2.373),.066,'ochre')
    for t in (-1,1):drum(x+.34*t,.43,z-2.373,.06,1.76,'nickel',8)
    erosion.piling(m,x,z,2.18,503)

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
        string((t*12,9.63,-9.3),(t*2.27,7.64,-10.77),1.47,.035,24)
        for y in (2.21,2.77):drum(t*11.71,y,-9.38,.413,.112,'rust')
        drum(t*11.71,2.31,-9.38,.308,.47,'nickel')
        for j in range(6):drum(t*11.71,2.35+.059*j,-9.38,.351,.052,'tar',12)
        T((t*5.72,9.65,-7.14),(x,9.65,-7.14),.037,'iron')
        T((t*5.72,6.6,-7.14),(t*5.72,9.65,-7.14),.062,'iron')
        T((x,9.65,-7.14),(x,9.65,-8),.055,'iron')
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
            erosion.buffer(m,t*13.13,z,761+idx*40+11*t+i)
        T((t*.77,3.257,-10.46),(t*10.75,3.257,-10.46),.049,'nickel')
    crane(-11 if idx==0 else 11,2.19,-1,-1 if idx==0 else 1)
    drum(0,3,1,.47,27.2,'ash')
    for y in (18.3,25.1):
        drum(0,y,1,1.66,.22,'iron',16)
        for i in range(12):
            a=tau*i/12;b=a+tau/12
            p=(1.55*cos(a),y+1.29,1+1.55*sin(a))
            T(add(p,(0,-1.21,0)),p,.044,'ash')
            T(p,(1.55*cos(b),y+1.29,1+1.55*sin(b)),.048,'bone')
            if i%3==0:T((0,y-2,1),add(p,(0,-1.19,0)),.106,'rust')
    for j in range(39):T((-.36,15+.354*j,.41),(.36,15+.354*j,.41),.043,'iron')
    for t in (-1,1):drum(t*.36,14.5,.41,.08,14.78,'ash')
    drum(0,27.76,1,.81,.39,'iron')
    S((0,28.12,1),(.795,.761,.795),'bone',16,8)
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
    # Leave a working aisle to the clock, and gaps for the winches and stairs.
    occupied=set()
    for j in range(23):
        x=rand(-11.3,11.3);z=rand(-9.88,-8.56)
        if abs(x)<1.5:continue
        if j%2:paint=pick(['moss','rust','bone'])
        else:height,paint=rand(.422,1.396),pick(['rust','ash','iron'])
        slot=round(x/.96)
        if abs(slot)<3 or abs(slot)>11 or slot in occupied:continue
        occupied.add(slot)
        x=slot*.96
        if j%2:
            drum(x,2.21,z,.377,.925,paint,16)
            for h in (2.215,2.51,2.83,3.11):drum(x,h,z,.394,.041,'iron',16)
            drum(x+.18,3.133,z,.065,.052,'nickel',8)
        else:
            for k in range(2 if height>.89 else 1):
                y=2.206+.543*k
                slab(x,y,z,.866,.475,.85,.065,paint,.042)
                slab(x,y+.43,z,.89,.101,.873,.059,'rust' if k else 'moss',.023)
                for t in (-1,1):
                    B(x+t*.273,y+.02,z,.049,.515,.884,'tar')
                    B(x+t*.273,y+.33,z-.456,.11,.123,.04,'nickel')
                B(x,y+.176,z-.432,.237,.084,.068,'tar')
    if idx==0:
        landing()
        B(0,1.96,-11.44,2.21,.25,1.6,'ash')
    else:
        for i in range(7):B(0,.5+i*.24,-13.28+i*.514,2.21,.215,.56,'nickel' if i%2 else 'iron')
        for t in [-1,1]:T((t,.45,-13.62),(t,2.15,-10.2),.115,'iron')
    watch()
    bake_structure(m)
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
        # Riveted haunches, with open webbing to let the sun through.
        for side in (-1,1):
            def edge(i):
                a=i*pi/16
                return (side*(2.18+14.8*(1-cos(a))),9.78+11.3*sin(a),t*(3.35+sin(a)))
            for k in range(8):
                p,q=edge(k),edge(k+1)
                T(p,q,.534,'rust',8)
                T(add(p,(0,.65,0)),add(q,(0,.65,0)),.26,'ash')
                if 1<=k<=5:
                    u=(p[0],21.48,t*4.45)
                    T(p,u,.17,'iron',5);T(u,q,.143,'ash',5)
                T(p,add(p,(0,0,t*.63)),.31,'iron',8)
            T((side*2.12,12,t*3),(side*10,22,t*4.21),.41,'iron',8)
        B(0,3.03,t*3.21,1.19,13,.45,'iron')
        for k in range(14):
            B(0,3.65+k*.67,t*3.51,1.08,.37,.21,'rust' if k%4>1 else 'ochre')
        # A suspended maintenance walk, reached by the cage ladder.
        slab(0,11.87,4.07*t,6.73,.33,2.24,.32,'rust',.058)
        for side in (-1,1):
            T((side*2.14,9.17,t*2.94),(side*2.14,12,t*5),.13,'iron')
            B(side*2.31,14.16,t*4.33,.68,.37,.87,'iron')
            B(side*2.31,13.91,t*4.33,.55,.24,.58,'warm' if side==t else 'ash')
            T((side*2.31,14.3,t*4.33),(side*2.31,14.3,t*2.96),.084,'tar')
        for k in range(-3,4):B(k,12.2,t*5.01,.079,1.01,.079,'ash')
        for y in (12.68,13.19):B(0,y,t*5.01,6.1,.08,.08,'iron')
        for x in (1.21,1.94):B(x,3.11,t*3.84,.094,10.19,.11,'ochre')
        for k in range(29):B(1.57,3.32+k*.338,t*3.84,.76,.076,.093,'ash')
        for y in (5,7,9,11):
            for x in (1.21,1.94):B(x,y,t*3.38,.089,.11,.96,'rust')
        T((t*20,25,4),(t*20,32,4),.143,'iron',8)
        T((t*20,32,4),(t*20,32,-2),.102,'tar')
        B(t*20,31.77,-1,1,.1,.33,'warm')
        line((t*20,31.4,2),(t*26,31.03,2),.149,'tar',.14)
        line((t*20,31.4,-1),(t*26,31.03,-1),.1,'tar',.14)
    for z in [-1,2]:line((-20,31.4,z),(20,31.4,z),.104,'tar',.98)
    slab(0,2.18,0,8.4,.959,8.2,.74,'iron',.09)
    erosion.collar(m,cham(0,1.97,0,8.61,8.41,.81),3.08,482)
    for k in range(4):
        line((-10+k*.24,21.771,-4.68),(6,20.9,-4.68),.095,'iron',3.71-k*.56)
    bake_structure(m)
    save('Gantry')

def nursery():
    # The stranded carriages have power. Blankets dry on the old platform;
    # seedlings in salvaged drums share the light from the cabin windows.
    for x in (-16.94,-12.1,12.1):
        a=(x-2.42,29.51,-8.61);b=(x+2.42,29.51,-8.61)
        line(a,b,.037,'tar',.55,12)
        for j in range(4):
            u=.16+j*.217
            w=.066 if j!=2 else .106
            cloth=('linen','teal','vermilion','linen')[j]
            if x>0 and j==1:continue
            def fold(s,t):
                r=u+(2*s-1)*w
                return (x+(r-.5)*4.84+.19*t,29.51-2.2*r*(1-r)-t*(1.31-j*.19),-8.61-t*(.29+.096*sin(14*s+j)))
            for k in range(8):
                s=k/8;v=(k+1)/8
                m.polygon([fold(s,1),fold(s,0),fold(v,0),fold(v,1)],cloth,[(s,0),(s,1),(v,1),(v,0)])
        for j in (-1,0,1):
            u=x+.95*j
            drum(u,25.25,-8,.43,.84,'rust' if j else 'moss',10,.48)
            drum(u,26.03,-8,.5,.09,'ash',10)
            S((u,26.27,-8),(.57,.38,.51),'needles',7,4)
    for x in (-9.68,0,19.36):
        for z in (-8.04,-7.83,-7.62):B(x,25.72,z,2.63,.11,.18,'ochre')
        for y in (25.97,26.23):B(x,y,-8.09,2.63,.2,.11,'rust')
        for f in (-1,1):
            B(x+f,25.23,-7.81,.12,.53,.55,'iron')
            B(x+f,25.68,-8.16,.12,.79,.12,'iron')
    # A suspended line board and the terminal signal, both double-braced.
    for x in (-7.26,16.94):
        for t in (-1,1):drum(x+1.29*t,30.34,-8.68,.059,1.39,'tar',6)
        slab(x,29.14,-8.68,3.92,1.31,.37,.15,'iron',.08)
        stencil(x,29.25,-8.89,3.7,1.11,(1039,314,1522,475) if x<0 else (1550,314,2033,475))
    drum(-23.12,25.2,-7.14,.116,4.34,'ash',8)
    slab(-23.12,28.19,-7.14,1.05,2.39,.67,.22,'iron',.14)
    for i in range(3):
        y=28.66+i*.72
        T((-23.12,y,-7.44),(-23.12,y,-7.59),.24,'red' if i==2 else 'tar',12)
        B(-23.12,y+.26,-7.63,.69,.084,.56,'iron')

def terminus():
    # Longitudinal glass barrel over the abandoned train. The western end
    # retains only its hoops; daylight breaks across the roof of the cars.
    rng=random.Random(224)
    def rib(x,k):
        angle=k*pi/16
        return (x,31.74+6.41*sin(angle),-8.64*cos(angle))
    for f in (-1,1):
        slab(0,24.24,6.59*f,51.3,1.01,5.31,.62,'breakstone',.16)
        B(0,24.69,9.22*f,51.6,.34,.24,'rust')
        B(0,31.51,8.69*f,49.46,.48,.52,'iron')
        B(0,31.98,8.69*f,49.72,.16,.66,'bone')
        for k in range(-5,6):
            x=k*4.84
            T((x,21.1,f*4.28),(x,24.31,f*8.66),.224,'iron')
            drum(x,25.19,8.61*f,.175,6.6,'rust',7)
            drum(x,25.23,8.61*f,.29,1.13,'iron',7)
            for j in (-1,1):
                if abs(k+j*.5)<5:T((x,29,8.61*f),(x+j*1.71,31.63,8.61*f),.128,'ash')
            if -5<k<5:
                T((x,31,8.61*f),(x,31,6.48*f),.115,'rust')
                B(x,30.8,7.14*f,1.57,.16,.39,'warm' if k%4!=1 else 'tar')
            if k!=5:
                for u in range(3):B(x+u*1.61,25.24,9.04*f,.083,1.17,.083,'iron')
                for y in (25.83,26.38):B(x+2.42,y,9.04*f,4.84,.081,.096,'ash')
    for k in range(-5,6):
        x=4.84*k
        for j in range(16):
            a,b=rib(x,j),rib(x,j+1)
            if k==-5 and 3<=j<10:continue
            T(a,b,.198,'rust',6)
            if abs(k)==5 or k==0:
                T(add(a,(0,-.69,0)),add(b,(0,-.69,0)),.132,'iron')
                T(a,add(b,(0,-.69,0)),.11,'ash')
            if k==5:continue
            c,d=rib(x+4.84,j+1),rib(x+4.84,j)
            if j%2==0:T(a,d,.117,'ash')
            if (k<-2 and 1<j<14) or rng.random()<.28:continue
            fin(a,b,c,d,'glass' if j%5 else 'moss')
            T(add(a,(2.42,0,0)),add(b,(2.42,0,0)),.058,'iron',5)
            if j%2:T(a,d,.066,'nickel',5)
    for j in (1,2,5,7,9,11,13,14):
        a=rib(-19.36,j);b=rib(-14.52,j+1)
        c=add(a,(rng.uniform(.28,3.6),-rng.uniform(.37,1.47),0))
        T(a,c,.076,'rust',5)
        if j%2:fin(a,rib(-19.36,j+1),b,c,'glass')
    for i in (-1,1):
        B(0,25.26,i*5.35,50,.043,.29,'ochre')
        for x in range(-24,25,3):B(x,25.27,i*5.75,.74,.04,.14,'ash')
    nursery()
    # Lamp room facing the sea. The same salvaged clock survives at the floating market.
    x=6.2
    slab(x,25.22,-7.28,6.6,11.86,4.14,.47,'iron',.19)
    for y in (25.47,30.29,36.69,37.22):slab(x,y,-7.47,7.54,.46,5.04,.51,'rust',.084)
    for k in range(-2,3):
        u=x+1.15*k
        bay(u,27.24,-9.43,1.03,2.42,.23,'portlight' if k!=1 else 'glass')
        bay(u,37.66,-8.68,1.08,1.63,.19,'portlight' if k!=-2 else 'glass')
        B(u+.56,27.09,-9.61,.106,2.68,.17,'nickel')
        B(u+.56,37.59,-8.83,.111,1.86,.24,'iron')
        T((x+1.6*k,39.53,-9.63),(x+.61*k,42.63,-7.97),.089,'rust',6)
    for y in (27.24,28.94,29.61):B(x,y,-9.61,6,.1,.12,'iron')
    for y in (38.02,38.92):B(x,y,-8.87,5.96,.074,.16,'iron')
    slab(x,26.93,-9.48,6.4,.27,.91,.13,'ash',.042)
    slab(x,29.77,-9.63,6.54,.21,1.46,.14,'moss',.044)
    B(x,26.03,-9.39,5.97,.87,.19,'tar')
    stencil(x,26.06,-9.51,4.05,.81,(355,807,679,893))
    for i in (-1,1):
        B(x+2.55*i,26.28,-9.52,.47,.23,.18,'warm')
        for y in (27.15,31.13,35.72):
            B(x+3.36*i,y,-7.5,.21,1.44,3.57,'tar')
            for k in range(5):B(x+3.49*i,y+.19+.236*k,-7.5,.18,.098,3.44,'rust')
    slab(x,37.61,-7.19,6.01,1.94,2.9,.17,'ash')
    for j in range(-4,5):B(x+.81*j,37.63,-9.84,.071,1.21,.085,'nickel')
    for y in (38.17,38.76):B(x,y,-9.84,6.67,.067,.097,'ochre')
    slab(x,39.31,-7.34,7.41,.38,4.34,.21,'iron',.1)
    m.ringwall([cham(x,39.62,-7.34,7.44,4.6,.32),cham(x,42.61,-7.34,2.91,1.26,.27)],'moss')
    slab(x,42.57,-7.34,3.14,.31,1.49,.26,'iron',.07)
    for i in range(3):B(x,43.6+i*1.12,-7.34,4.1-i*1.11,.132,.18,'ash')
    drum(x,42.59,-7.34,.136,5.4,'iron');drum(x,47.98,-7.34,.224,.42,'red')
    for f in (-1,1):
        B(x+3.3*f,25.49,-9.44,.42,11.34,.49,'ochre')
        line((x,45.21,-7.34),(x+f*12,32,-8.61),.043,'tar',.53)
    first=len(m.vertices)
    clock()
    for i in range(first,len(m.vertices)):
        X,y,z,*v=m.vertices[i]
        m.vertices[i]=(x+2.29*X,33.7+(y-6.48)*2.29,(z+10.72)*2.29-9.22,*v)
    for k in (-4,-1,3,4):
        overhang((4.84*k,32,-8.84),5.7,6.8,k+41)
        overhang((4.84*k,25.19,-9.3),6,8.6,k+22)
    for i in range(17):
        a=(-25.12,24.71,rng.uniform(-8.7,8.7))
        b=add(a,(-rng.uniform(1.6,7.8),-rng.uniform(.22,5.36),rng.uniform(-1.4,1.4)))
        T(a,b,rng.uniform(.08,.28),'rust',5,.065)
        if i%4==1:line(b,add(b,(.33,-rng.uniform(3,9),.64)),.052,'tar',1)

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
                bay(X,27.7,t*2.173,1.19,1.25,.12,pick(['glass','portlight','portlight','glass','glass']))
                B(X-.69,27.42,t*2.186,.15,1.831,.048,'iron')
            for i in [-1,1]:
                X=x+i*4.45
                B(X,26.28,t*2.263,1.51,3.15,.149,'rust')
                B(X,27.69,t*2.358,1.198,1.279,.057,'glass')
                B(X,26.32,t*2.39,.097,3.06,.076,'iron')
                B(x+t*7.57,26.87,i*1.22,.13,.35,.43,'red')
    for z in [-2,2]:
        line((-21,30,z),(-26,19,z-4.6),.062,'tar',2)
        line((-21,30,z),(-29,16,z-2.7),.081,'iron',1.7)
    terminus()
    bake_structure(m)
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
