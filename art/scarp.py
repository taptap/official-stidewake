"""Tileable relief for the splash zone. RG: slope, B: aggregate, A: leachate."""
from shutil import copyfile

import numpy as np
from scipy.ndimage import gaussian_filter, uniform_filter
from scipy.spatial import cKDTree

from harbour import meta
from surface_fields import n, noise, grad, limit, save, out


def scarp():
    # Three metres of salt-fractured render. A coarse branching fault and
    # exposed gravel share the fine displacement, but not the same cell grid.
    rng=np.random.default_rng(179)
    y,x=np.indices((n,n),dtype='f')/n
    x+=.014*noise(9)+.006*noise(34)+.0011*noise(219)
    y+=.018*noise(8)+.004*noise(42)+.0012*noise(192)
    uv=np.stack((x,y),axis=-1)%1
    d,_=cKDTree(rng.random((29,2)),boxsize=1).query(uv,k=2)
    fault=np.exp(-np.diff(d,axis=2)[:,:,0]*411)*limit(.7+.6*noise(6)+.19*noise(39))
    stones=rng.random((7800,2))
    r,idx=cKDTree(stones,boxsize=1).query(uv)
    chips=limit(3.9-r*rng.uniform(530,1180,len(stones))[idx])
    gravel=chips*rng.uniform(-.43,.31,len(stones))[idx]
    fine=noise(1024)
    strata=noise(6,9)*.83+noise(18)*.56+noise(43)*.41+noise(119)*.35+noise(307)*.27+.19*fine
    damage=limit(.93*strata+.55*fault-.42)
    pits=limit(.48*noise(512)-.61)
    surface=.041*strata+.032*fine-.17*pits-.43*fault-damage*(.24-gravel*.71)
    height=gaussian_filter(surface,.81,mode='wrap')
    # Deposits originate from the fractured lip and trickle down (decreasing Y).
    source=limit(damage*1.51-.86+.52*fault)
    runs=sum(uniform_filter(source,(h,w),origin=(-h//2+1,0),mode='wrap')
             for h,w in ((24,2),(94,4),(248,7)))
    save('Scarp',.5+1.12*grad(height,1),.5+1.12*grad(height,0),
         .59+.068*strata+.048*fine+gravel*(.36+.89*damage)-.53*fault-.39*pits-.24*damage,
         .13+.57*runs+.082*noise(13,173)+.055*noise(33,432)+.031*fine)


if __name__=='__main__':
    scarp()
    copyfile(out/'Encrust.xml',out/'Scarp.xml')
    for ext in ('.xml','.png'):
        path=out/('Scarp'+ext)
        if not path.with_suffix(ext+'.meta').exists():meta(path)
