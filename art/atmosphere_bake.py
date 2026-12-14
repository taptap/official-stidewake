"""Stratus: extinction, low sun, skylight and overhead sun, in angular space.
Both lighting lobes see the same density. No lighting colour baked into the sky."""
from pathlib import Path
import math
import numpy as np
import numba as nb
from scipy.ndimage import zoom
from PIL import Image
from time import perf_counter
root=Path(__file__).resolve().parents[1]
out=root/'assets'/'Surface'
out.mkdir(exist_ok=True)
rng=np.random.default_rng(9401)
nb.set_num_threads(min(13,nb.get_num_threads()))
def field():
    v=np.zeros((128,128,128),np.float32)
    for n,amp in [(4,1),(8,.55),(16,.32),(32,.2),(64,.11),(128,.07)]:
        grid=rng.normal(size=(n,n,n)).astype('f')
        v+=zoom(grid,128/n,order=1,grid_mode=True,mode='grid-wrap')*amp
    return (v-v.mean())/v.std()
@nb.njit(inline='always',fastmath=True)
def value(m,x,y,z):
    ix=math.floor(x);iy=math.floor(y);iz=math.floor(z)
    s=x-ix;t=y-iy;u=z-iz
    a=ix&127;b=(ix+1)&127;c=iy&127;d=(iy+1)&127;e=iz&127;f=(iz+1)&127
    return (((1-s)*m[e,c,a]+s*m[e,c,b])*(1-t)+((1-s)*m[e,d,a]+s*m[e,d,b])*t)*(1-u)+(((1-s)*m[f,c,a]+s*m[f,c,b])*(1-t)+((1-s)*m[f,d,a]+s*m[f,d,b])*t)*u
@nb.njit(fastmath=True)
def density(m,x,y,z):
    h=(y-1.0)/1.47
    if h<=0 or h>=1:return 0.
    # Billowing caps with flatter, sheared bases. Fine erosion is strongest on the rim.
    x+=.32*h*h
    shelf=value(m,x*6+35,17+h*3.6,z*6+26)
    cumulus=value(m,x*24+4*h,41+h*27,z*24)
    base=.68*shelf+.51*cumulus+.08-1.27*h-4.4*max(0.,.115-h)-5.*max(0.,h-.76)
    if base<-.94:return 0.
    eddy=value(m,x*79,86+y*86,z*79)
    billow=1.-abs(value(m,z*193+1.8*eddy,y*214,x*193))
    curl=value(m,x*522,y*604,z*522)
    edge=.29*eddy+.24*billow+.103*curl+.058*value(m,x*1472,y*1137,z*1472)
    return max(0.,min(1.,(base+edge)*2.9))*min(1.,min(h,1-h)*19)

@nb.njit(fastmath=True)
def incident(m,x,y,z,dx,dy,dz):
    tau=0.
    for a in (.018,.048,.105,.211,.4,.75,1.42,2.72):
        tau+=density(m,x+dx*a,y+dy*a,z+dz*a)*a*.68
        if tau>1.9:break
    return math.exp(-tau*9)*.78+math.exp(-tau*1.95)*.22

@nb.njit(parallel=True,fastmath=True)
def bake(m,w,h):
    img=np.zeros((h,w,4),np.uint8)
    for j in nb.prange(h):
        el=(j+.5)/h*math.pi/2
        dy=math.sin(el);dxz=math.cos(el)
        first=2/(math.sqrt(dy*dy+.011)+dy)
        last=4.94/(math.sqrt(dy*dy+.011*2.47)+dy)
        for i in range(w):
            az=((i+.5)/w-.5)*math.tau
            dx=math.sin(az)*dxz;dz=math.cos(az)*dxz
            trans=1.;sun=0.;sky=0.;upper=0.
            step=(last-first)/144
            for k in range(144):
                t=first+step*(k+.51)
                x=dx*t;y=dy*t+.00275*t*t;z=dz*t
                den=density(m,x,y,z)
                if den<.0005:continue
                weight=trans*(1-math.exp(-den*step*13.5))
                scatter=weight*(.63+.37*(1-math.exp(-den*3)))
                sun+=incident(m,x,y,z,.254,.128,.959)*scatter
                upper+=incident(m,x,y,z,0.,1.,0.)*scatter
                sky+=weight*(.16+.57*(y-1)/1.47+.27*math.exp(-den*3.1))
                trans-=weight
                if trans<.004: break
            img[j,i,0]=round((1-trans)*255)
            img[j,i,1]=round(math.sqrt(sun)*255)
            img[j,i,2]=round(min(1.,sky)*255)
            img[j,i,3]=round(math.sqrt(upper)*255)
    return img
if __name__=='__main__':
    path=out/'Stratus.png'
    start=perf_counter()
    a=bake(field(),6144,1536)
    Image.fromarray(a).save(path)
    print(a.mean((0,1)),perf_counter()-start)
