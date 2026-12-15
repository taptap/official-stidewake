"""Reef relief, marine fouling, refracted light and the glass/paint atlas."""
from math import sin, cos, tau
from random import Random
from shutil import copyfile
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from surface_fields import n, noise, grad, limit, save, out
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


def encrust():
    # One periodic metre-scale sample of calcareous growth. The aperture is
    # recessed below the six fluted plates, not a white dot on the surface.
    rnd=np.random.default_rng(427)
    def field(freq):
        v=rnd.normal(size=(n,n)).astype('f')
        v=gaussian_filter(v,freq,mode='wrap')
        return v/v.std()
    patch=.54*field(36)+.48*field(11)+.23*field(3)+.13*field(.7)
    grain=field(.48)
    foundation=limit(.75*patch+.23)
    y,x=np.indices((n,n),dtype='f')/n
    seeds=rnd.random((3300,2))
    dist,idx=cKDTree(seeds,boxsize=1).query(np.stack((x,y),axis=-1))
    dx,dy=((np.stack((x,y),axis=-1)-seeds[idx]+.5)%1-.5).transpose(2,0,1)
    angle=np.arctan2(dy,dx)+idx*2.35
    d=dist*n/rnd.uniform(2.7,10.8,len(seeds))[idx]*(1+.06*np.sin(6*angle))+.039*grain
    lip=np.exp(-((d-.42)/.11)**2)
    shell=limit((1.-d)*1.71)*limit((d-.17)*5.)
    shell*=.87+.13*np.cos(18*angle)
    veil=limit(.44+patch+.16*grain)
    z=.68*foundation+(.81*shell+.23*lip-.31*limit(1-d*3.))*veil+.061*grain+.14*field(1.8)
    height=gaussian_filter(z,.73,mode='wrap')
    save('Encrust',.5+.68*grad(height,1),.5+.68*grad(height,0),
         .38+.29*patch+.058*grain,veil*(shell+.36*lip))


def interiors():
    rng=Random(1684)
    atlas=Image.new('RGB',(2048,2048))
    y,x=np.indices((512,512),dtype='f')
    for i in range(8):
        # R: back wall light. G: fluorescent tube, B: near occluders.
        back=Image.new('L',(512,512),9)
        d=ImageDraw.Draw(back)
        d.rounded_rectangle((58,120,455,364),28,75,17,12)
        for u in range(70,450,58):
            d.rectangle((u,125,u+53,359),rng.randrange(48,171))
            d.line((u,128,270+(u-256)*.37,0),33,5)
        for v in (133,304,337,374):d.line((0,v,512,v),12,7)
        for j in range(26):
            u=rng.randrange(512);v=rng.randrange(275,374)
            d.rectangle((u,v,u+rng.randrange(5,47),380),rng.randrange(9,58))
        near=Image.new('L',(512,512));d=ImageDraw.Draw(near)
        for u in (rng.randrange(21,164),rng.randrange(302,486)):
            d.line((u,0,u,512),249,rng.randrange(4,14))
            d.rectangle((u-19,312,u+19,400),229)
        for j in range(3+i%3):
            u=rng.randrange(512);v=rng.randrange(46,207)
            d.arc((u-136,-v,u+83,v),0,180,224,rng.randint(2,6))
        if i in (0,3,5):
            for u in (79,236,393):
                d.line((u,0,u,116),240,6)
                d.ellipse((u-25,113,u+25,162),outline=248,width=7)
                d.rounded_rectangle((u-54,322,u+72,557),18,241)
                d.rounded_rectangle((u-28,334,u+43,346),6,92)
        else:
            for j in range(18):
                u=rng.randrange(500)
                d.rectangle((u,rng.randrange(272,432),u+rng.randrange(9,78),512),rng.randrange(190,256))
        u=rng.randint(152,370);v=rng.randint(66,127)
        cone=np.exp(-((x-u)**2+(y-v)**2)/43022)
        tube=np.exp(-(np.maximum(0,abs(x-u)-94)**2+(y-v)**2)/39)
        rgb=np.stack((np.array(back.filter(ImageFilter.GaussianBlur(3)))*(.18+1.23*cone),
                      255*tube+57*cone**4,np.array(near.filter(ImageFilter.GaussianBlur(1.35)))),axis=-1)
        atlas.paste(Image.fromarray(np.clip(rgb,0,255).astype('uint8')),(i%4*512,i//4*512))
    # Dry transfers, not backlit plates. Leave bridges in the paint for the stencil.
    number=ImageFont.truetype('bahnschrift.ttf',410)
    number.set_variation_by_axes([660,78])
    small=ImageFont.truetype('bahnschrift.ttf',39)
    for i,code in enumerate(('EMU   481','INTAKE   B','OXY   072','RX   168')):
        im=Image.new('RGB',(512,512));d=ImageDraw.Draw(im)
        d.text((256,203),f'0{i+1}',(255,0,0),number,anchor='mm')
        d.rectangle((0,196,512,206),fill='black')
        d.text((256,427),code,(218,0,0),small,anchor='mm')
        atlas.paste(im,(512*i,1024))
    d=ImageDraw.Draw(atlas)
    dial=ImageFont.truetype('bahnschrift.ttf',50)
    d.ellipse((11,1547,501,2037),fill=(248,0,0),outline=(94,0,0),width=11)
    for j in range(60):
        a=j*tau/60
        def hand(r):return (256+sin(a)*r,1792-cos(a)*r)
        d.line([hand(222),hand(191 if j%5==0 else 208)],'black',11 if j%5==0 else 4)
        if j%5==0:d.text(hand(150),str(j//5 or 12),'black',dial,anchor='mm')
    d.line((586,1792,950,1792),(255,0,0),116)
    d.line((768,1610,768,1974),(255,0,0),116)
    # Stress fractures spread from the frame. Keep them separate from the
    # parallax layers; one pane has a second impact with a web of short cracks.
    for column,u,v,heading in ((2,68,482,2.42),(3,419,117,-.78)):
        cracks=Image.new('L',(512,512));d=ImageDraw.Draw(cracks)
        def split(p,a,steps,width):
            for k in range(steps):
                a+=rng.uniform(-.23,.23)
                length=rng.uniform(7,23)
                q=(p[0]+length*sin(a),p[1]+length*cos(a))
                d.line([p,q],rng.randint(71,194),width if k<7 else 1)
                if width>1 and rng.random()<.24:
                    split(q,a+rng.choice((-1,1))*rng.uniform(.49,1.38),rng.randrange(2,10),width-1)
                p=q
        for offset in (-.93,-.33,.08,.83,2.19):
            split((u,v),heading+offset,rng.randrange(13,33),rng.choice((2,3)))
        if column==3:
            for j in range(12):split((u,v),j*tau/12,rng.randrange(2,6),2)
        atlas.paste(Image.merge('RGB',(cracks,Image.new('L',cracks.size),Image.new('L',cracks.size))),(512*column,1536))
    atlas.convert('RGBA').save(out/'Afterlight.png')


if __name__=='__main__':
    limestone();lobes();interiors();flux();encrust()
    for key in ('Afterlight','Nacre','Lobes','Flux','Encrust'):
        copyfile(out/'Station.xml',out/f'{key}.xml')
        for path in (out/f'{key}.png',out/f'{key}.xml'):
            if not path.with_suffix(path.suffix+'.meta').exists():meta(path)
