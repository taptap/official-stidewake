"""Bake periodic refracted-ray density and a tileable reef surface data map.
No photographs or scene captures. RGB density channels hold consecutive frames.
"""
from pathlib import Path
from math import tau,pi
import numpy as np
from scipy.ndimage import gaussian_filter as blur,map_coordinates
from PIL import Image
dst=Path(__file__).resolve().parents[1]/'assets/Surface'
rng=np.random.default_rng(70415)
def publish(a,name):
    Image.fromarray(np.clip(a*255+.5,0,255).astype('uint8')).save(dst/(name+'.png'))
def cast():
    # Snell transmission through a choppy capillary band. Energy is the
    # sum of flux from subpixel rays landing in each receiver texel.
    n,N,L=704,288,15.8
    eta=1/1.333
    v,u=np.mgrid[0:n,0:n].astype('float32')/n
    waves=[]
    for i in range(26):
        a,b=rng.integers(-11,12,size=2)
        if not a and not b:continue
        k=tau*np.hypot(a,b)/L
        amp=rng.uniform(.014,.047)*min(1.,2.06/k)
        cycles=round(np.sqrt(9.81*k)*4.8/tau)
        waves.append((tau*(a*u+b*v)+float(rng.uniform(0,tau)),cycles,amp*a/np.hypot(a,b),amp*b/np.hypot(a,b)))
    table=np.empty((N*4,N*4,3),'f')
    for j in range(48):
        dx,dz=np.zeros_like(u),np.zeros_like(u)
        for p,c,sx,sz in waves:
            slope=np.cos(p-j*(tau*c/48))
            dx+=sx*slope;dz+=sz*slope
        ny=1/np.sqrt(1+dx*dx+dz*dz)
        # Incoming unit ray is (0,-1,0). Refracted y component remains negative.
        d=(eta*ny-np.sqrt(1-eta*eta*(1-ny*ny)))*ny
        t=12.7/(eta-d)
        x=(u-t*dx*d/L)*N;z=(v-t*dz*d/L)*N
        xi=np.floor(x).astype('int32');zi=np.floor(z).astype('int32')
        fx=x-xi;fz=z-zi
        energy=np.zeros(N*N)
        for ox,wx in ((0,1-fx),(1,fx)):
            for oz,wz in ((0,1-fz),(1,fz)):
                idx=((zi+oz)%N)*N+(xi+ox)%N
                energy+=np.bincount(idx.ravel(),(wx*wz).ravel(),minlength=energy.size)
        e=blur(energy.reshape(N,N)*(N/n)**2,.92,mode='wrap')
        assert abs(e.mean()-1)<1.e-4
        x=j//3%4*N;z=j//12*N
        table[z:z+N,x:x+N,j%3]=np.sqrt(np.minimum(e,9)/9.)
    print('Snell density mean, 99th percentile:',(table**2*9).mean(),np.percentile(table**2*9,99))
    publish(table,'Refraction')
def mineral():
    n=1024
    def noise(s):
        a=blur(rng.standard_normal((n,n)),s,mode='wrap')
        return a/a.std()
    f=noise(.62);b=noise(3);c=noise(13);l=noise(38)
    y,x=np.mgrid[:n,:n]
    h=.2*f+.31*b+.42*c+.38*l
    # Porous carbonate, small holes, radial corallite ridges and shell grit.
    from scipy.spatial import cKDTree
    pts=rng.uniform(0,n,(1950,2))
    tree=cKDTree(pts,boxsize=n)
    d,idx=tree.query(np.stack(((y+1.51*b+4*c)%n,(x-1.6*b+7*l)%n),-1),k=2)
    r=d[:,:,0];web=d[:,:,1]-r
    poly=np.exp(-.31*web)*.68+.31*np.cos(2.02*r+.39*f)-np.exp(-.15*r*r)*.76
    h+=poly*.29
    publish(np.stack((.5+h*.229,.499+.23*l+.11*b+.087*f,.254+.55*poly+.16*f+.21*b,.51+.177*noise(1.02)),axis=-1),'Coralline')
if __name__=='__main__':
    cast();mineral()
