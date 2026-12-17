"""Below the high water mark. The nursery and its reef."""
import shipyard as K
from shipyard import *
def start():
    global B,T,S,m
    begin();B,T,S,m=K.B,K.T,K.S,K.m
start()
# Last train. Orthogonal life-support frame, rounded pressure vessel and hot portholes.
T((-9,0,0),(9,0,0),2.84,'bone',32)
for i in [-1,1]:
    S((9*i,0,0),(1.9,2.84,2.84),'iron')
    T((10*i,0,0),(11*i,0,0),1.45,'ochre',20)
    T((11*i,0,0),(11.14*i,0,0),1,'aqua',20)
    B(0,-1.44,i*2.55,18,.34,.2,'flare')
    B(0,1.52,i*2.36,18,.13,.23,'ochre')
    for j in range(-4,5):
        x=j*1.95
        T((x,.22,2.5*i),(x,.22,2.98*i),.83,'iron',20)
        T((x,.22,2.99*i),(x,.22,3.04*i),.661,'warm',20)
        B(x,-.46,3.07*i,.1,1.37,.095,'iron')
    T((-9,2.53,i*.91),(9,2.53,i*.91),.19,'rust',12)
    for x in [-7,7]:
        T((x,0,i*1.8),(x,-5,i*3.8),.4,'tar')
        drum(x,-5,3.8*i,.82,.65,'iron')
for j in [-9,-5,5,9]:
    T((j-.23,0,0),(j+.23,0,0),3.06,'flare',32)
    T((j-.1,0,0),(j+.1,0,0),3.09,'tar',32)
slab(0,2.71,0,6,.53,2,.4,'ash')
drum(0,3,0,.94,.64,'iron')
drum(0,3.62,0,.79,.1,'cyan')
B(0,-1.99,-2.15,4,.22,.17,'amber')
save('Cradle')
with (ROOT/'scripts/depths.lua').open('w') as f:
    f.write('return {\n')
    for name,materials in catalog.items():f.write('  '+name+'={'+','.join(repr(s) for s in materials)+'},\n')
    f.write('}\n')

def legacy_reef():
    # Original studies, replaced in the game by Littoral prefabs.
    start()
    drum(0,-24,0,.34,22,'iron')
    for i in [-1,1]:
        line((i*3,0,0),(i*8,-23,0),.079,'rust',3)
        line((i*2,0,1),(i*5,-23,2),.045,'tar',2)
    for y in range(-22,-3,3):drum(0,y,0,.52,.22,'aqua',12)
    save('Cable')
    start()
    for i in range(82):
        a=rand(0,tau);r=rand(10,45);x=cos(a)*r;z=sin(a)*r
        h=rand(1,6)
        T((x,-4,z),(x+1,h*.6,z),rand(1,4),'stone',7,rand(.65,2.2))
        if i%2:
            for j in range(11):
                t=rand(0,tau)
                p=(x+cos(t),0,z+sin(t))
                q=add(p,(cos(t)*.67,rand(1.2,3.45)+h*.33,sin(t)*.48))
                T(p,q,.08,'ash',4,.034)
                for l in [-1,0,1]:
                    end=add(q,(l*.32,rand(.29,.78),rand(-.17,.17)))
                    T(q,end,.053,'nickel',4,.012)
                    S(end,(.068,.12,.068),'aqua' if i%3 else 'amber',5,3)
        else:
            for j in range(6):
                a=rand(0,tau);w=rand(.12,.42)
                p=(x+cos(a),0,z+sin(a));v=rand(4.1,10.8);u=rand(-1,1)
                for k in range(7):
                    q=(x+cos(a)+sin(k*.85+a)*.57+u*k*.28,v*(k+1)/7,z+sin(a)+.15*k)
                    s=(w*cos(a),0,w*sin(a))
                    fin(p,q,add(q,s),add(p,s),'kelp')
                    p=q
    save('Garden')
    start()
    # Manta ray with flared cephalic fins and photophores
    S((0,0,.24),(1.21,.43,2.02),'glass')
    for side in [-1,1]:
        def point(r,t):
            w=1-r
            return (side*(.43+r*4.9),sin(r*5)*.43+r*r*.8+.34*sin(t*pi)*w,1.9-r*2.7-t*(w**2*3.4+.17))
        for j in range(11):
            u=j/11;v=(j+1)/11
            for k in range(4):
                a=k/4;b=(k+1)/4
                fin(point(u,a),point(u,b),point(v,b),point(v,a),'glaze' if k<3 else 'ash')
            T(point(u,0),point(v,0),.032,'aqua')
            for t in [.21,.44]:S(point(u,t),(.068,.052,.072),'cyan',6,3)
        T((side*.67,0,1.38),(side*.97,.16,2.72),.27,'ash',8,.069)
        S((side*.87,.14,1.48),(.092,.091,.12),'warm',6,4)
    T((0,0,-1.42),(0,.12,-5.91),.135,'nickel',8,.008)
    save('Ray')
    start()
    for i in range(63):
        x=rand(-4,4);y=rand(-1.5,1.5);z=rand(-6,6)
        S((x,y,z),(.054,.09,.237),'nickel',6,4)
        fin((x,y,z-.14),(x,y+.12,z-.36),(x,y-.12,z-.36),(x,y-.04,z-.2),'ochre')
        S((x,y+.043,z+.09),(.027,.027,.038),'aqua',5,3)
    save('School')
