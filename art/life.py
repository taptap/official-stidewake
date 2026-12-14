"""Pressure hull accessories, supply buoys and deformable comb jellies."""
from shipyard import *
import shipyard as kit
import json
def start():
    global B,T,S,m
    begin();B,T,S,m=kit.B,kit.T,kit.S,kit.m
def torus(x,y,z,r,t,c,n=20):
    def p(i,j):
        a=i*tau/n;b=j*tau/6
        return x+(r+t*cos(b))*cos(a), y+(r+t*cos(b))*sin(a),z+t*sin(b)
    for i in range(n):
        for j in range(6):m.face(p(i,j),p(i+1,j),p(i+1,j+1),p(i,j+1),c)
def nursery():
    start()
    for side in [-1,1]:
        z=side*3.068
        for i in range(-4,5):
            x=i*1.95
            torus(x,.22,z,.751,.097,'nickel')
            torus(x,.22,z,.63,.077,'tar')
            for j in range(8):
                a=tau*j/8
                X=x+.747*sin(a);Y=.22+.747*cos(a)
                T((X,Y,z),(X,Y,z+.14*side),.044,'iron')
            # High pressure deadlights, shutters pulled to different stops
            for a in range(4 if i in [-3,1,4] else 2):
                B(x,.545-a*.18,z+.084*side,1.19,.126,.089,'iron')
            B(x,.22,z+.11*side,1.34,.046,.073,'iron')
            B(x,-.44,z+.107*side,.081,1.34,.077,'iron')
            if i in [-2,0,3]:
                S((x-.277,.14,z+.079*side),(.146,.184,.067),'tar',10,7)
                S((x-.277,-.24,z+.079*side),(.272,.259,.078),'tar',10,6)
        for i in range(3):
            Y=1.28+i*.218
            Z=side*(2.69-i*.104)
            T((-8.9,Y,Z),(8.9,Y,Z),.08,'iron' if i!=0 else 'rust',8)
        for i in range(-4,5):
            x=i*1.95+.975
            T((x,-1.76,2.31*side),(x,-.57,z),.045,'nickel')
            T((x,-.57,z),(x,.988,z),.049,'nickel')
            T((x,.988,z),(x,1.885,2.34*side),.044,'nickel')
            B(x-.044,1.28,side*2.69,.18,.532,.268,'iron')
            B(x-.044,1.388,side*2.84,.101,.211,.04,'aqua' if i%3==0 else 'ochre')
        for i in [-1,1]:
            X=i*7.21
            line((X,2.38,side*1.818),(X+i*2.026,-2.95,side*3.64),.116,'iron',1.32)
            T((X,-4.72,side*3.79),(X,-1,side*2.78),.173,'rust')
            T((X,-4.72,side*3.79),(X-2*i,-1,side*2.78),.123,'nickel')
            line((X,2.48,side*1.671),(i*3.5,3.42,side*1.52),.058,'tar',.76)
        for i in range(5):
            X=side*(3.77+i*.95)
            drum(X,2.56,0,.36,.621,'ash',12)
            drum(X,3.19,0,.274,.118,'tar',12)
            drum(X,3.314,0,.207,.063,'ochre',12)
        for i in range(7):
            X=-8.1+i*2.7
            T((X,2.555,1.091*side),(X,3.63,1.091*side),.037,'nickel')
        T((-8.1,3.63,1.091*side),(8.1,3.63,1.091*side),.04,'nickel')
        for i in range(8):
            a=i*tau/8;Y=cos(a)*1.74;Z=sin(a)*1.74
            T((10.1*side,Y,Z),(10.74*side,Y,Z),.168,'iron',8)
    for i in range(4):
        line((-6+i*.22,-1.563,-2.445),(1+i*.39,-1.524,-2.446),.063,'tar',1.07+i*.59)
    slab(0,-2.22,0,20,.44,5.44,.417,'iron',.161)
    save('Habitat')
def capsule():
    start()
    for y,r,h,c in [(-.871,1.26,1.039,'tar'),(.148,1.316,.142,'rust'),(.29,1.25,.154,'ochre'),(.44,1.121,.177,'iron'),(.618,.784,.147,'tar'),(.76,.716,.5,'ochre'),(1.26,.72,.093,'bone'),(1.34,.68,.151,'iron'),(1.49,.52,.077,'ash')]:
        drum(0,y,0,r,h,c,16)
    for i in range(8):
        a=i*tau/8
        def at(r,y):return (r*cos(a),y,r*sin(a))
        T(at(1.18,.157),at(.771,1.4),.085,'iron')
        T(at(.711,.881),at(.722,1.128),.073,'amber')
        T(at(1.122,.53),at(1.12,.661),.123,'nickel',6)
    drum(0,1.515,0,.167,.682,'iron')
    drum(0,2.167,0,.129,.233,'amber')
    save('Supply')
def medusa():
    start()
    rng=random.Random(540)
    # Parametric bell and scalloped rim. Phase travels from bell to oral arms.
    def p(u,v):
        a=u*tau;r=.791*(.5+.5*v)*sin(v*1.953)*(.99+.037*cos(16*a))
        return (r*cos(a),.626*cos(v*1.745)+.042*cos(16*a)*v**3,r*sin(a))
    def quad(P,i,j,N,M):
        m.polygon([P(i/N,j/M),P((i+1)/N,j/M),P((i+1)/N,(j+1)/M),P(i/N,(j+1)/M)],'jelly',[(i/N,j/M),((i+1)/N,j/M),((i+1)/N,(j+1)/M),(i/N,(j+1)/M)],(0,1,0))
    for i in range(96):
        for j in range(20):quad(p,i,j,96,20)
    # Four fluted oral arms and a fringe of threadlike marginal tentacles.
    for i in range(4):
        a=i*tau/4
        def veil(u,v):
            s=a+v*2.75+.36*sin(v*14+4*u)
            r=.157+.135*sin(v*pi)+.13*(u-.5)*cos(33*v)
            w=(u-.5)*.28*(1.-v**2)*(.94+.4*sin(v*31))
            return (cos(s)*r-w*sin(s),.24-v*1.65+.039*cos(41*v+5*u),sin(s)*r+w*cos(s))
        for j in range(38):
            for k in range(4):quad(veil,k,j,4,38)
    for i in range(42):
        a=i*tau/42;r=rng.uniform(.491,.703);h=rng.uniform(.74,2.94);w=rng.uniform(.007,.019)
        def tent(u,v):
            rho=r*(1.-.426*v)+v*.153*sin(a+v*8)
            edge=w*(2*u-1)*(1-v*.86)
            return (rho*cos(a)+edge*sin(a),.047-v*h,rho*sin(a)-edge*cos(a)+.22*v*v)
        for j in range(26):quad(tent,0,j,1,26)
    save('Medusa')
if __name__=='__main__':
    nursery();capsule();medusa()
    (ROOT/'scripts/life.lua').write_text("return {"+",".join(k+"={"+",".join(map(repr,v))+"}" for k,v in catalog.items())+"}\n",encoding='utf8')
