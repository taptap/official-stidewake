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
    # UV bands keep the bell, oral arms and marginal strands in one draw.
    def sheet(surface,cols,rows,band):
        # Keep all marginal strands and the full circumference of the bell.
        m.far_grid(len(m.vertices),cols+1,rows+1,1,2)
        for j in range(rows+1):
            for i in range(cols+1):
                u=i/cols;v=j/rows
                k=len(m.vertices)
                x,y,z=surface(u,v)
                n=unit((x,.14+1.43*y,z)) if band==0 else (0,1,0)
                m.vertices.append((x,y,z,*n,band+u,v))
                if i<cols and j<rows:
                    b=k+cols+1
                    m.groups['jelly'].extend((k,k+1,b,b,k+1,b+1))
    def bell(u,v):
        a=u*tau
        lobe=cos(16*a+.19*sin(8*a))
        r=.769*sin(v*1.86)*(.996+.021*lobe*v**2+.009*cos(32*a)*v**6)
        y=.592*cos(v*1.76)+.036*lobe*v**4+.009*sin(48*a)*v**8
        return r*cos(a),y,r*sin(a)
    sheet(bell,192,31,0)
    for i in range(4):
        a=i*tau/4
        def veil(u,v):
            t=2*u-1
            s=a+2.18*v+.24*sin(v*14+a)+.09*sin(23*v+t)
            r=.116+.105*sin(pi*v)+.054*t*cos(v*22)+.041*t*t*cos(61*v+3*t)
            w=t*.123*(1.-v*v)*(.96+.31*sin(v*46+a))
            return (cos(s)*r-w*sin(s),.38-v*(1.71+.17*sin(a))+.026*t*t*cos(66*v+2*t),sin(s)*r+w*cos(s))
        sheet(veil,10,96,2)
    for i in range(48):
        a=i*tau/48;h=rng.uniform(.74,2.94);w=rng.uniform(.005,.014)
        x,y,z=bell(i/48,1.)
        def tent(u,v):
            rho=1.-.49*v+v*.174*sin(a+v*8)
            edge=w*(2*u-1)*(1-v*.86)+.071*v*sin(a*7.+v*13.)
            return (rho*x+edge*sin(a),y-v*h,rho*z-edge*cos(a)+.22*v*v)
        sheet(tent,1,54,4)
    catalog['Medusa']=m.save('Medusa',lod=5.)
if __name__=='__main__':
    capsule();medusa()
    (ROOT/'scripts/life.lua').write_text("return {"+",".join(k+"={"+",".join(map(repr,v))+"}" for k,v in catalog.items())+"}\n",encoding='utf8')
