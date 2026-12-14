"""Reef relief, refracted light and two-plane light boxes for the drowned settlements."""
from random import Random
from shutil import copyfile
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from surface_fields import n, noise, grad, limit, save, out
from loft import bird
from harbour import meta


def limestone():
    # Warp both fields before measuring cell widths; the borders and pore
    # throats therefore meet across tile boundaries, including the derivatives.
    rand=np.random.default_rng(722)
    y,x=np.indices((n,n),dtype='f')/n
    x+=.009*noise(14)+.0019*noise(55)
    y+=.009*noise(15)+.0023*noise(47)
    p=np.stack((x,y),axis=-1)%1
    d,_=cKDTree(rand.random((940,2)),boxsize=1).query(p,k=2)
    gap=(d[:,:,1]-d[:,:,0])*32
    distance=d[:,:,0]*32
    pores=cKDTree(rand.random((9200,2)),boxsize=1).query(p)[0]*96
    fissure=np.exp(-gap*18)*limit(.74+.45*noise(21))
    pore=np.exp(-pores**2*19)
    cup=np.exp(-((distance-.31)/.107)**2)
    septa=np.sin(distance*83)*.5+.5
    sediment=noise(1024)*.14+noise(279)*.2+noise(109)*.29+noise(31)*.32
    relief=gaussian_filter(sediment-.86*fissure-.83*pore+.25*cup,1.04,mode='wrap')
    save('Nacre',.5+.94*grad(relief,1),.5+.94*grad(relief,0),
         .74+.21*sediment-.7*fissure-.54*pore,
         .64*cup+.14*septa+.54*np.exp(-distance*17)+.23*pore)


def lobes():
    # A preferred growth wavelength makes ridges meander around their
    # neighbours. Solve the Swift-Hohenberg equation on a periodic patch.
    size=512
    rng=np.random.default_rng(917)
    v=rng.normal(0,.17,(size,size))
    ky=np.fft.fftfreq(size)[:,None]*size/21
    kx=np.fft.rfftfreq(size)*size/21
    damp=1+.56*(1-kx*kx-ky*ky)**2
    for _ in range(65):
        v=np.fft.irfft2(np.fft.rfft2(v+.56*v*(.61-v*v))/damp)
    crown=limit(.51+.59*v)
    pit=gaussian_filter(rng.normal(size=v.shape),1.26,mode='wrap')
    mouths=np.exp(-((crown-.2)/.16)**2)*limit(.24+pit*2.5)
    height=crown-.23*mouths+.036*pit
    save('Lobes',.5+1.48*grad(height,1),.5+1.48*grad(height,0),crown,mouths)


def flux():
    # Project a periodic band of smooth slopes. Where the mapping folds, several
    # source samples land on one receiver, leaving bright filaments and dark pools.
    rng=np.random.default_rng(14031)
    y,x=np.indices((n,n),dtype='f')
    def band(lo,hi):
        field=rng.standard_normal((n,n))
        k=np.fft.fftfreq(n)*n
        r=np.hypot(k[:,None],k)
        f=np.fft.ifft2(np.fft.fft2(field)*np.exp(-((r-lo)/hi)**2)).real
        return (f/f.std()).astype('f')
    height=band(7,2.6)+.045*band(17,3.4)
    dx,dz=grad(height,1)*172,grad(height,0)*172
    hits=np.zeros((n,n),'f')
    for j in range(3):
        for i in range(3):
            # Bilinear interpolation at sub-texel positions avoids gaps between rays.
            def offset(v):
                a=(1-i/3)*v+(i/3)*np.roll(v,-1,axis=1)
                return ((1-j/3)*a+(j/3)*np.roll(a,-1,axis=0))
            u=np.floor(x+i/3+offset(dx)).astype(int)%n
            v=np.floor(y+j/3+offset(dz)).astype(int)%n
            hits+=np.bincount((v*n+u).ravel(),minlength=n*n).reshape(n,n)
    assert hits.sum()==9*n*n
    tight=gaussian_filter(hits/9,1.45,mode='wrap')
    halo=gaussian_filter(tight,6.4,mode='wrap')
    # BA carry the low-frequency flow that deforms the two caustic layers.
    save('Flux',np.sqrt(tight/6),np.sqrt(halo/3),.5+.18*band(3,2),.5+.18*band(4,2))


def interiors():
    rng=Random(1684)
    atlas=Image.new('RGB',(2048,2048))
    y,x=np.indices((512,512),dtype='f')
    for i in range(8):
        # Warm practical lights and backlit portholes are independent from
        # the near silhouettes. The shader shifts only the rear plane.
        a=1 if i in (2,4,6) else 0
        im=Image.new('RGB',(512,512))
        d=ImageDraw.Draw(im)
        def ink(v,c=a):
            return (v,0,0) if not c else (0,v,0)
        d.rectangle((0,0,512,512),ink(81))
        for j in range(8):
            u=j*69-14
            d.rectangle((u,8,u+63,389),ink(rng.randrange(41,93)))
            d.line((u,0,202+u*.32,146),ink(25),5)
        d.rounded_rectangle((63,123,454,342),radius=36,fill=ink(149),outline=ink(18),width=14)
        for u in (191,332):d.line((u,125,u,342),ink(32),8)
        for v in (99,347,378,467):d.line((0,v,512,v),ink(17),11)
        for j in range(14):
            u=rng.randint(12,488);h=rng.randint(14,77)
            d.rectangle((u,378-h,u+rng.randint(12,63),378),ink(rng.randint(11,43)))
            d.line((u+3,389,u+12,389),ink(214,1-a),4)
        d.rounded_rectangle((58,49,464,70),8,fill=ink(255))
        if i%3==0:
            for u in (84,217,352,468):
                d.line((u,18,u,145),ink(23),6)
                d.ellipse((u-25,144,u+25,188),outline=ink(18),width=6)
                d.rounded_rectangle((u-52,301,u+43,499),19,fill=ink(19))
                d.rounded_rectangle((u-43,307,u+36,329),8,fill=ink(91))
        else:
            for u in (69,408):
                d.rounded_rectangle((u-37,175,u+39,356),34,fill=ink(100,1-a),outline=ink(21),width=8)
                d.rectangle((u-36,316,u+37,365),ink(24))
                d.line((u,177,u,315),ink(176,1-a),6)
        light=np.exp(-((x-242-i*11)**2+(y-63)**2)/27933)
        rgb=np.array(im.filter(ImageFilter.GaussianBlur(2.1)),float)
        rgb[:,:,a]+=light*85
        front=Image.new('L',(512,512));d=ImageDraw.Draw(front)
        if i in (0,3,4,5):
            for stem in (92,263,408):
                d.polygon([(stem-51,408),(stem+52,408),(stem+38,495),(stem-42,495)],233)
                for j in range(11):
                    u=stem+rng.randint(-124,109);v=rng.randint(147,392)
                    d.line((stem,414,u,v),212,5)
                    d.polygon([(u,v+12),(u-19,v-5),(u-11,v-38),(u+9,v-65),(u+16,v-16)],rng.randint(174,249))
        elif i in (1,7):
            for u in (118,358):
                d.line((u,0,u,149),243,6)
                d.polygon([(u-18,125),(u+21,125),(u+69,183),(u-74,183)],240)
                d.rounded_rectangle((u-69,317,u+69,519),radius=29,fill=224)
        else:
            for j in range(13):
                u=rng.randint(0,512);v=rng.randint(315,479)
                d.rectangle((u,v,u+rng.randint(9,83),512),242)
        d.line((0,454,512,454),246,15)
        rgb[:,:,2]=np.array(front.filter(ImageFilter.GaussianBlur(1.15)))
        atlas.paste(Image.fromarray(np.clip(rgb,0,255).astype('uint8')),(i%4*512,i//4*512))
    for i,(title,caption) in enumerate([('末班车站','NURSERY   /   LAST TRAIN'),('风机墓场','WEST   /   TURBINE HALL'),
                                        ('白礁医院','EAST   /   WHITE REEF'),('方舟中继','ARK   /   RADIO RELAY')]):
        d=ImageDraw.Draw(atlas)
        x=i%2*1024;y=1024+i//2*512
        cream=(255,0,0);ice=(0,255,0)
        d.rounded_rectangle((x+14,y+14,x+1009,y+497),45,outline=cream,width=9)
        d.rounded_rectangle((x+35,y+39,x+261,y+471),33,fill=cream)
        bird(d,x+146,y+155,164,(0,0,0),-.16)
        d.text((x+149,y+359),f'0{i+1}',(0,0,0),ImageFont.truetype('bahnschrift.ttf',167),anchor='mm',stroke_width=4)
        d.text((x+631,y+191),title,cream,ImageFont.truetype('msyhbd.ttc',157),anchor='mm',stroke_width=3)
        d.line((x+306,y+323,x+961,y+323),ice,8)
        d.text((x+631,y+392),caption,ice,ImageFont.truetype('bahnschrift.ttf',52),anchor='mm')
    atlas.save(out/'Afterlight.png')


if __name__=='__main__':
    limestone();lobes();interiors();flux()
    for key in ('Afterlight','Nacre','Lobes','Flux'):
        copyfile(out/'Station.xml',out/f'{key}.xml')
        for path in (out/f'{key}.png',out/f'{key}.xml'):
            if not path.with_suffix(path.suffix+'.meta').exists():meta(path)
