from shipyard import *
import shipyard as kit
from occlusion import bake_structure
def start():
    global B,T,S,m
    begin();B,T,S,m=kit.B,kit.T,kit.S,kit.m

def ruin(idx):
    # Buildings without a separate Shell mesh: split maisonettes, a gutted
    # exchange, and the stair-stepped remains of a seaside hotel.
    floors={4:22,5:19,6:18}[idx]
    rng=random.Random(idx*373)
    erosion.caisson(m,cham(0,-18,0,24,19,2),9,idx*129,ruin=True)
    slab(-2,0,1,6,floors*3.9+4,8,1,'iron')
    for side in (-1,1):
        n=floors-({4:6,5:2,6:4}[idx] if side>0 else 0)
        x=side*6.1
        for j in range(2,n):
            y=j*3.9
            width=12.2-max(0,j-10)*(.21 if idx==4 else .05)
            if idx==6:width-=max(0,j-8)*.71
            inset=(j>n-5 and idx==5) or (side>0 and 6<=j<9) or j==n-1
            slab(x,y,0,width+.56,.61,20.6,1.46,'breakstone' if j%4==2 else 'iron')
            if not inset:slab(x,y+.56,0,width,3.41,19.8,1.33,'glaze')
            for f in (-1,1):
                z=f*9.84
                if not inset and j%4==2:B(x,y+2,z,width*.71,.93,.51,'tar')
                if inset:
                    T((x-4,y,z),(x+3,y+3.9,z),.177,'rust')
                    B(x+4,y,z,.46,3.9,.56,'ash')
                    if j%2==0:line((x+3,y,z),(x-2,y-2,z*1.22),.112,'tar',3,5)
                elif rng.random()<.36:
                    B(x,y+.32,f*10.51,width*.85,2.63,1.93,'ash')
                    B(x,y+1.26,f*11.5,width*.74,1.18,.13,'tar')
                    if rng.random()<.27:B(x-1,y+1.4,f*11.59,2.61,.84,.07,'portlight')
            if idx==6 and j%3==0:
                slab(x,y-.43,0,width+3.6,.61,23.8,4,'ash')
        slab(x,n*3.9-.37,0,10.75,.57,20.4,1.19,'iron')
        for f in (-1,1):
            for k in (0,1):
                X=x+side*(2.18+k*1.41)
                B(X,3,f*10.19,.47,n*3.9-1,.84,'iron' if k else 'ash')
            X=x+side*5.83
            B(X,7,6.9*f,.64,n*3.9-7,.94,'iron')
            for j in range(1,n-2,2):
                a=6.9*f*(-1 if j%4==1 else 1)
                T((X,3.9*j,a),(X,3.9*(j+2),-a),.369,'ash',5)
            if idx==4:
                T((X,3.9*n,f*6),(X-side*6,3.9*n+19,f*2),.81,'iron',5,.27)
                T((X,3.9*n,f*6),(X-side*3,3.9*n+9.5,-f*4),.32,'rust',5)
        for k in range(12):
            p=(x+rng.uniform(-4,4),n*3.9,rng.uniform(-8,8))
            top=add(p,(rng.uniform(-3,3),rng.uniform(3,14),.42))
            T(p,top,rng.uniform(.13,.58),'iron',5,.13)
            if k==1:T(top,add(top,(0,.75,0)),.26,'red')
        if idx==5 and side<0:
            # The last jib is pinned into the surviving lift core.
            drum(-2,3.9*n,1,.76,14,'rust',7)
            T((-9,3.9*n+7,1),(21,3.9*n+10,1),.67,'rust')
            for X in (-9,21):T((-2,3.9*n+14,1),(X,3.9*n+7+(X+9)*.1,1),.153,'iron')
            T((21,3.9*n+10,1),(21,3.9*n-16,1),.12,'tar')
    bake_structure(m)

def tower(idx):
    start()
    if idx>=4:
        ruin(idx)
        save('Spire'+str(idx))
        return
    w=pick([20,25,30]);d=w*.8; h=rand(54,134);col=pick(['iron','ash','nickel'])
    slab(0,-18,0,w,h+17,d,2.4,'glaze')
    for i in [-1,1]:
        B(i*(w*.5-3),-15,0,2.8,h+19,d+1,'iron')
        B(0,-15,i*(d*.5-3),w+1,h+17,1.25,col)
        for j in range(3):
            B(i*(w*.5-2.18+j*.26),-10,0,.12,h+16,d+1.4,'nickel')
        if idx%2:
            B(w*.5*i,-9,.4,1.5,h+14,5,'iron')
            B((w*.5+.76)*i,7,.4,.07,h-15,.23,'amber')
    for j in range(int(h/3.9)):
        y=j*3.9
        if j%5==0: slab(0,y,0,w+1.7,1,d+1.45,2,col)
        else: slab(0,y,0,w+.32,.26,d+.32,2.5,'iron')
        for i in [-1,1]:
            if R.random()<.44:
                B(rand(-4,4),y+1.6,i*(d*.5+.1),rand(1,4),.65,.3,pick(['warm','tar','tar']))
    slab(0,h-2,0,w+.5,2,d+.5,2,'ash')
    for j in range(14):
        x=rand(-w*.37,w*.37);z=rand(-d*.31,d*.31)
        B(x,h,z,rand(1,5),rand(1,7),rand(2,5),pick(['iron','ash','tar']))
        if j<5:
            ht=rand(8,24)
            drum(x,h,z,.15,ht,'tar',6)
            drum(x,h+ht,z,.19,.56,'red',6)
    if idx%2==0:
        for i in range(4):
            slab(0,8+4*i,-d*.5,w*.67,3.7,6,.4,pick(['ash','rust','bone']))
            B(0,9+4*i,-d*.5-3,w*.56,1.3,.12,'glass')
    save('Spire'+str(idx))
def sails(x,y,z,w,h,col='flare'):
    def p(u,v):
        return (x+u*w*(1-v*.83)+v*w*.17,y+v*h,z+sin(u*pi)*(1-v)*w*.29+.19*sin(u*12+v*8))
    for j in range(8):
        for k in range(12):
            u=j/8;v=k/12
            fin(p(u,v),p(u+.125,v),p(u+.125,v+1/12),p(u,v+1/12),'bone' if k==2 else col)
    T((x,y,z),(x+w*.17,y+h+1,z),.11,'iron')
    T((x+w,y,z),(x+w*.34,y+h,z),.048,'tar')
def home():
    start()
    for j in range(4):
        x=(j-1.5)*6
        T((x,-.62,-11),(x,-.62,11),2.12,'tar',12)
        for z in [-9,0,9]: T((x,-.62,z),(x,-.62,z+1),2.27,'rust',12)
    slab(0,1,0,26,1.21,22,2,'iron',.26)
    for j in range(3):
        for i in range(-1,2):
            x=i*7.8;z=j*6-4
            for k in range(R.randint(1,3)):
                y=2.21+k*3.42
                slab(x,y,z,7.4,3.34,5.13,.28,pick(['ochre','rust','bone','ash']),.13)
                slab(x,y+1.05,z,7.45,1.53,5.16,.28,'glass')
                B(x,y+1.39,z-2.6,5.7,.78,.14,'warm')
                for a in range(-3,4): B(x+a,y+1,z-2.72,.15,1.66,.21,'iron')
                B(x,y+2.64,z-2.8,7.68,.17,2.12,'ash')
            for u in range(3): B(x+u*1.5-2,y+3.45,z,1.39,.43,2.8,'iron')
    for i in [-1,1]:
        x=i*10.5
        drum(x,1,-8,.19,21,'tar')
        drum(x,22,-8,.2,.5,'amber')
        line((x,22,-8),(0,29,1),.075,'tar',4)
        line((x,21,-8),(x,5,10),.081,'tar',2)
    drum(0,3,1,.56,26,'ash')
    for i in range(4): drum(0,19+i*2,1,1.7,.39,'iron')
    sails(-9.3,10,-7.6,8,15)
    sails(.3,12,-6,8,17,'ochre')
    for i in range(15):
        for z in [-10.3,10.3]:
            x=(i-7)*1.5
            T((x,2,z),(x,3.32,z),.04,'nickel')
            B(x,3.29,z,1.5,.072,.07,'bone')
        if i%2: B((i-7)*1.5,1.35,-11,.84,.24,.18,'amber')
def relay():
    start()
    for y,r,h,c in [(-5,4.85,6,'tar'),(.9,5.23,.62,'flare'),(1.52,4.7,.31,'bone'),(1.83,2.44,2.6,'iron'),(4.4,2.53,.39,'aqua'),(4.79,2.62,.45,'tar'),(5.22,1.12,8,'flare'),(13.2,2,.4,'bone'),(13.6,1.45,1.6,'cyan'),(15.2,1.76,.4,'tar'),(15.6,.17,4,'iron')]:
        drum(0,y,0,r,h,c,32)
    for k in range(12):
        a=tau*k/12
        T((3.8*cos(a),1.84,3.8*sin(a)),(1.16*cos(a),10,1.16*sin(a)),.109,'ash')
        if k%3==0: S((4.9*cos(a),1.64,4.9*sin(a)),(.28,.28,.28),'aqua',8,5)
    # Service galleries wrap the lens and float collar. Leave the lane radius intact.
    for y,r,h,c in [(1.75,4.46,.15,'iron'),(2.02,2.59,.36,'ochre'),(6,1.16,.55,'bone'),
                    (9.76,1.34,.42,'tar'),(10.18,1.14,.92,'bone'),(11.1,1.15,.19,'ochre'),
                    (12.62,2.27,.32,'tar'),(12.94,2.33,.26,'flare'),(15.59,1.83,.19,'flare')]:
        drum(0,y,0,r,h,c,32)
    for y,r in [(1.9,4.39),(13.2,2.21)]:
        def rail(k,z):return (r*cos(k*tau/24),y+z,r*sin(k*tau/24))
        for k in range(24):
            if y<2 and k%6 in [0,5]:continue
            for h in [.42,.91]:T(rail(k,h),rail(k+1,h),.039,'nickel',5)
            T(rail(k,0),rail(k,.92),.051,'ochre',6)
            if y<2 and k%6==4:T(rail(k+1,0),rail(k+1,.92),.051,'ochre',6)
    for k in range(8):
        a=tau*k/8
        def post(r,y):return (r*cos(a),y,r*sin(a))
        T(post(1.12,11.31),post(2.17,12.67),.115,'iron',6)
        T(post(1.48,13.5),post(1.48,15.32),.083,'tar',6)
        if k%2==0:
            T(post(4.81,.21),post(4.81,1.53),.429,'tar',10)
            T(post(4.81,.79),post(4.81,.998),.444,'ochre',10)
            T(post(1.5,15.74),(0,18.13,0),.037,'nickel',5)
    drum(0,15.77,0,1.65,.55,'iron',24,.54)
    drum(0,19.52,0,.244,.46,'red',12)
    for i in [-1,1]:
        T((.34*i,5.24,-1.29),(.34*i,12.69,-1.29),.061,'tar',7)
        T((0,16.68,0),(i*1.71,16.68,0),.082,'ash',6)
        T((0,17.53,0),(i*1.71,16.68,0),.048,'ash',6)
        T((i*1.71,16.44,0),(i*1.71,18.67,0),.055,'nickel',6)
        S((i*1.71,18.66,0),(.13,.17,.13),'warm',9,6)
    for i in range(20):T((-.35,5.45+i*.37,-1.29),(.35,5.45+i*.37,-1.29),.042,'nickel',6)
    erosion.piling(m,0,0,4.85,312)
    save('Relay')
def legacy_cache():
    start()
    slab(0,-.43,0,2.5,1.76,2,.16,'ochre',.11)
    for i in [-1,1]:
        B(i*.85,-.4,0,.23,1.79,2.08,'tar')
        B(0,.6,i*1.03,1.32,.2,.1,'amber')
    drum(0,1.31,0,.14,.58,'amber')
    save('Cache')
def wind():
    start()
    drum(0,-6,0,4.4,12,'tar')
    drum(0,6,0,4.5,1,'ochre')
    drum(0,7,0,2.7,59,'bone',16,1.21)
    for i in range(3):drum(0,8+3*i,0,3.2,.67,'rust')
    slab(0,64,1,4.8,4.3,9,1,'ash',.4)
    save('Wind')
    start()
    T((0,0,-3),(0,0,1),1.98,'bone',16)
    S((0,0,-3),(1.95,1.95,2.3),'flare')
    for i in range(3):
        a=tau*i/3
        def p(r,w,z):return (cos(a)*r-sin(a)*w,sin(a)*r+cos(a)*w,z)
        rings=[]
        for r,l,h in [(1,0,1),(7,0,2.4),(29,1.8,.95),(34,3.2,.52)]:
            rings.append([p(r,l+u*h,-1+v*h) for u,v in [(-1,0),(0,-.29),(1,0),(0,.29)]])
        for j in range(3):
            for k in range(4):
                n=(k+1)%4
                fin(rings[j][k],rings[j][n],rings[j+1][n],rings[j+1][k],'bone' if j<2 else 'flare')
    save('Blades')
def bridge():
    start()
    # Segmented caisson and splayed pier. Retain the 52 m pitch, the 5 m
    # collision radius at sea level, and the deck elevation for the spillway.
    erosion.caisson(m,cham(0,-10,0,7.28,7.28,.99),2.2,784)
    m.ringwall([cham(0,y,0,w,d,.66) for y,w,d in ((2.8,7,7),(6.7,5.8,6.1),(13.9,5.8,6.1),(19.1,8.7,7.6),(21.12,12.3,8))],'breakstone')
    slab(0,20.58,0,13.6,.83,9,.88,'iron',.13)
    for y in (3.22,7.36,12.48,16.08,19.83):
        w=7.18 if y<4 else 6.08 if y<14 else 7.49 if y<18 else 10.6
        slab(0,y,0,w,.23,max(6.45,min(w,8.01)),.71,'ash',.055)
    for i in (-1,1):
        # Granite fenders, wrapped rails and pipes down to the tide mark.
        for j in (-1,1):
            X=j*2.18
            B(X,-1.8,i*3.66,.79,4.13,.47,'tar')
            for y in (.95,1.73):B(X,y,i*3.7,.83,.148,.53,'rust')
            drum(i*3.09,3.18,j*1.8,.24,14.26,'rust',9)
            for y in (4,7.4,11,14):drum(i*3.09,y,j*1.8,.292,.13,'nickel',9)
        T((0,13,0),(0,25,i*5.1),1.35,'iron')
        B(0,23.08,i*3.64,52,1.6,2.46,'breakstone')
        B(0,24.52,i*4.71,52,.58,.72,'ash')
        for j in range(13):
            x=-24+j*4
            B(x,23.19,i*4.93,3.78,1.08,.31,'iron' if j%5 else 'rust')
            if j in (1,5,6,7,11):
                B(x,23.66,i*5.16,2.21,.34,.39,'tar')
                B(x,23.71,i*5.36,1.96,.163,.11,'warm')
            B(x,22.79,i*2.25,.43,.34,4.5,'iron')
        for x in (-16,-7,7,16):B(x,21.4,i*3.31,1.6,1.6,1.38,'rust')
        B(0,25.2,i*1.59,52,.17,.17,'nickel')
    B(0,23,0,52,2.2,5.34,'iron')
    B(0,24.63,0,52,.52,9.3,'iron')
    for i in [-1,1]:
        B(0,25,i*4.8,52,.55,.42,'ash')
        for j in range(-12,13):
            B(j*2,25,i*4.88,.1,1.69,.11,'nickel')
        B(0,26.01,i*4.88,52,.073,.088,'rust')
        B(0,26.56,i*4.88,52,.16,.16,'nickel')
    bake_structure(m)
    save('Rail')
def rock():
    start()
    for j in range(22):
        x=rand(-13,13);z=rand(-13,13);h=rand(6,36)*(1-abs(x)/21)
        T((x,-10,z),(x+h*.28,h,z),rand(4.1,9),'stone',R.randint(5,8),rand(.4,4))
    save('Reef')
    start()
    for i in [-1,1]:
        fin((0,0,0),(.49*i,.23,.05),(.49*i,.23,-.13),(0,0,-.2),'tar')
        fin((.49*i,.23,.05),(1*i,.13,-.18),(1*i,.13,-.22),(.49*i,.23,-.13),'tar')
    S((0,0,-.1),(.08,.09,.35),'bone',8,5)
    save('Gull')
def legacy_blimp():
    start()
    S((0,0,0),(7,7,23),'ash',36,18)
    for i in [-1,1]:
        fin((0,0,-21),(0,9*i,-24),(0,9*i,-18),(0,0,-12),'flare')
        fin((0,0,-21),(9*i,0,-24),(9*i,0,-18),(0,0,-12),'flare')
        T((6.95*i,0,-3),(6.95*i,0,3),.12,'warm')
        for j in [-1,1]:T((i*5,-4,j*7),(i*1.7,-9,j*3),.094,'tar')
    slab(0,-10,0,4,2,9,.7,'iron')
    B(0,-9.4,0,4.1,.53,8,'warm')
    save('Blimp')
# Keep home's random draws in sequence so the subsequent skyline stays identical.
vessel();wheel();home();relay();wind();bridge();rock()
for i in range(7):tower(i)
with (ROOT/'scripts/catalog.lua').open('w') as file:
    file.write('return {\n')
    for name,materials in catalog.items():file.write('  '+name+'={'+','.join(repr(s) for s in materials)+'},\n')
    file.write('}\n')
