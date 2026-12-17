"""Procedural texture data. Arrays encode linear quantities, never colour."""
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
from PIL import Image
out=Path(__file__).resolve().parents[1]/'assets/Surface'
out.mkdir(exist_ok=True)
rng=np.random.default_rng(2189)
n=1024
def noise(a,b=None):
    b=b or a
    v=nd.zoom(rng.standard_normal((a,b)).astype('f'),(n/a,n/b),order=3,grid_mode=True,mode='grid-wrap')
    return v/v.std()
def limit(x):return np.clip(x,0,1)
def save(key,*fields):
    Image.fromarray(np.round(limit(np.stack(fields,axis=-1))*255).astype('uint8')).save(out/(key+'.png'))
def grad(v,k):return np.roll(v,1,k)-np.roll(v,-1,k)
def patina():
    corrosion=sum(noise(4*2**i)*(.77**i) for i in range(9))
    grain=noise(1024)
    streak=noise(9,140)+noise(3,37)+noise(70,356)*.62
    cuts=np.zeros((n,n),'f')
    for j in range(1460):
        x,y=rng.integers(0,n,2);a=rng.uniform(0,np.pi)
        t=np.arange(0,rng.exponential(17)+2,.42)
        cuts[((y+t*np.sin(a)).astype(int))%n,((x+t*np.cos(a)).astype(int))%n]=rng.uniform(.3,1)
    cuts=nd.gaussian_filter(cuts,.52,mode='wrap')
    chips=limit((corrosion*.63+grain*.24+streak*.16-1.56)*2)
    # Every relief is sampled in metres, with independent channels for corrosion and polish.
    pits=limit(noise(209)*.5-.99)
    v=.016*corrosion+.013*grain-.32*cuts-.052*chips-.15*pits
    save('Alloy',.5+grad(v,1),.5+grad(v,0),.43+.12*corrosion+.23*chips+cuts+streak*.09,.47+.105*streak+.115*grain+.08*corrosion+.22*cuts)
def swell():
    f=sum(noise(31*2**i,15*2**i)*(.49**i) for i in range(5))
    sx,sy=grad(f,1),grad(f,0)
    flecks=sum(noise(8*2**i)*(.86**i) for i in range(8))
    # Worley F2-F1; currents distort and break bubble walls at three scales.
    y,x=np.indices((n,n),dtype='f')/n
    x+=noise(12)*.006+noise(65)*.0016
    y+=noise(11)*.006+noise(83)*.002
    def foam(c):
        sites=rng.uniform(.04,.96,(c,c,2)).astype('f')
        q=x*c;w=y*c;u=np.floor(q).astype(int);v=np.floor(w).astype(int)
        a=np.full(x.shape,10.0,'f');b=a.copy()
        for i in (-1,0,1):
            for j in (-1,0,1):
                p=sites[(u+i)%c,(v+j)%c]
                d=np.hypot(q-(u+i+p[:,:,0]),w-(v+j+p[:,:,1]))
                b=np.minimum(b,np.maximum(a,d));a=np.minimum(a,d)
        return np.exp(-(b-a)*9)
    save('Spindrift',.5+sx*.83,.5+sy*.51,.46+flecks*.122,.63*foam(29)+.36*foam(78)+.21*foam(138)+.14*noise(680))

def skin():
    # Integrate incident light around a cylinder. Rows span scattering radius /
    # curvature radius; columns span N.L. Store the signed change from Lambert.
    cosine = np.linspace(-1, 1, 256)
    angle = np.arccos(cosine)
    width = np.linspace(0, .7, 64)[:, None, None]
    x = np.linspace(-4, 4, 129)
    weights = np.exp(-.5*x*x)
    weights /= weights.sum()
    def diffuse(scale):
        light = np.cos(angle[:, None] + width*scale*x)
        return np.maximum(light, 0) @ weights
    shallow = diffuse(.12)
    channels = []
    for scale, deep in [(1, .67), (.47, .46), (.29, .32)]:
        scatter = shallow*(1-deep) + diffuse(scale)*deep
        channels.append(128/255 + 2.5*(scatter - np.maximum(cosine, 0)))
    save('LinCheDiffusion', *channels)

    # Tile of 45 mm. A narrow pit and a softer raised rim share a centre.
    # RG store tangent slopes, B the variation in surface roughness.
    random = np.random.default_rng(731)
    relief = np.zeros((512, 512), 'f')
    for count, radius, depth in [(2700, 1.35, .6), (5100, .84, .28)]:
        sites = np.zeros_like(relief)
        sites[tuple(random.integers(512, size=(2, count)))] = random.uniform(.4, 1, count)
        pit = nd.gaussian_filter(sites, (radius, radius*.83), mode='wrap')
        relief += depth*radius**2*(nd.gaussian_filter(pit, radius*1.6, mode='wrap') - pit)
    grain = random.standard_normal(relief.shape).astype('f')
    relief += .014*nd.gaussian_filter(grain, 1.15, mode='wrap')
    rough = .5 + 1.15*nd.gaussian_filter(grain, 4.5, mode='wrap') - 3*relief
    save('LinChePores', .5+5*grad(relief, 1), .5-5*grad(relief, 0), rough, np.ones_like(rough))

def falloff():
    # Match the 16:9 sea lens in atmosphere.lua. Portraits refit it on the cut.
    y, x = np.indices((90, 160)) + .5
    radius2 = ((x-80)**2 + (y-45)**2) / (80**2 + 45**2)
    transmission = (1 + 2*.50**2*radius2)**-2
    save('Falloff', transmission, transmission, transmission)

if __name__=='__main__':
    patina();swell();skin();falloff()
