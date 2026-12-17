"""Small indexed Urho model writer for Tidewake (adapted from Vesper) hard-surface assets."""
from collections import defaultdict
from pathlib import Path
import math
import struct
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"

def unit(v):
    length = math.sqrt(sum(x*x for x in v))
    return tuple(x/max(length, 1e-8) for x in v)

def minus(a,b): return tuple(x-y for x,y in zip(a,b))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a,b,c): return unit(cross(minus(b,a),minus(c,a)))
def dist(a,b): return math.dist(a,b)
def add(a,b): return tuple(x+y for x,y in zip(a,b))
def mul(a,k): return tuple(x*k for x in a)

class Mesh:
    def __init__(self):
        self.vertices=[]
        self.groups=defaultdict(list)
        self.far={}

    def far_grid(self,first,cols,rows,dx,dy):
        # Collapse only interior samples. Keep the split UV seam and both ends.
        for j in range(rows):
            y=j if j==rows-1 else j-j%dy
            for i in range(cols):
                x=i if i==cols-1 else i-i%dx
                if (x,y)!=(i,j):self.far[first+j*cols+i]=first+y*cols+x

    def polygon(self,points,material,uv=None,normal=None):
        n=normal or norm(*points[:3])
        if uv is None: uv=[(0,1),(0,0),(1,0),(1,1)][:len(points)]
        start=len(self.vertices)
        self.vertices.extend([(*p,*n,*t) for p,t in zip(points,uv)])
        indices=self.groups[material]
        for i in range(1,len(points)-1): indices.extend([start,start+i,start+i+1])

    def face(self,a,b,c,d,material,tile=None,flip=False):
        u,v=(dist(b,c)/tile[0],dist(a,b)/tile[1]) if tile else (1,1)
        self.polygon((a,b,c,d),material,[(u if flip else 0,v),(u if flip else 0,0),(0 if flip else u,0),(0 if flip else u,v)])

    def box(self,x,y,z,w,h,d,material,tile=None):
        """Bottom-centred axis-aligned cuboid."""
        a,b=x-w/2,x+w/2
        e,f=z-d/2,z+d/2
        v=y+h
        self.face((a,y,e),(a,v,e),(b,v,e),(b,y,e),material,tile)
        self.face((b,y,f),(b,v,f),(a,v,f),(a,y,f),material,tile)
        self.face((a,y,f),(a,v,f),(a,v,e),(a,y,e),material,tile)
        self.face((b,y,e),(b,v,e),(b,v,f),(b,y,f),material,tile)
        self.face((a,v,e),(a,v,f),(b,v,f),(b,v,e),material,tile)
        self.face((a,y,f),(a,y,e),(b,y,e),(b,y,f),material,tile)

    def ringwall(self,levels,material,cap=None,tile=None):
        """XZ loops run from left-near to right-near to right-far."""
        for lower,upper in zip(levels,levels[1:]):
            for j,a in enumerate(lower):
                k=(j+1)%len(lower)
                self.face(a,upper[j],upper[k],lower[k],material,tile)
        for ring,down in ((levels[-1],False),(levels[0],True)):
            pts=ring if down else list(reversed(ring))
            self.polygon(pts,cap or material,[(p[0]/8,p[2]/8) for p in pts],normal=(0,-1 if down else 1,0))

    def beam(self,a,b,r,mat,sides=6,r2=None):
        axis=unit(minus(b,a))
        ref=(0,1,0) if abs(axis[1])<.9 else (1,0,0)
        u=unit(cross(ref,axis)); v=unit(cross(axis,u))
        rings=[]
        for center,radius in ((a,r),(b,r if r2 is None else r2)):
            rings.append([add(center,add(mul(u,radius*math.cos(i*math.tau/sides)),mul(v,radius*math.sin(i*math.tau/sides)))) for i in range(sides)])
        for i in range(sides):
            k=(i+1)%sides
            self.face(rings[0][k],rings[1][k],rings[1][i],rings[0][i],mat)
        for ring,n in ((rings[0][::-1],mul(axis,-1)),(rings[1],axis)):
            self.polygon(ring,mat,[(.5+.5*math.cos(i*math.tau/sides),.5+.5*math.sin(i*math.tau/sides)) for i in range(sides)],n)

    def sphere(self,center,radii,material,n=20,m=12,sky=False):
        start=len(self.vertices)
        for j in range(m+1):
            elev=math.pi*(.5-j/m)
            for i in range(n+1):
                az=(i/n-.5)*math.tau
                vec=(math.sin(az)*math.cos(elev),math.sin(elev),math.cos(az)*math.cos(elev))
                p=add(center,tuple(x*y for x,y in zip(vec,radii)))
                normal=unit(tuple(x/y for x,y in zip(vec,radii)))
                self.vertices.append((*p,*mul(normal,-1 if sky else 1),i/n,j/m))
        idx=self.groups[material]
        for j in range(m):
            for i in range(n):
                a=start+j*(n+1)+i;b=a+n+1
                idx.extend((a,a+1,b,b,a+1,b+1) if sky else (a,b,a+1,b,b+1,a+1))

    @staticmethod
    def clean(verts,tri,mat):
        # Equal positions alone are insufficient: some shaders expand UV-coded
        # particles or animate coincident vertices with different growth rates.
        if mat not in ('Reef','Salvage','Pelagic','Whale','jelly'):
            return tri
        v=verts[tri]
        same=v==np.roll(v,1,axis=1)
        collapsed=same[:,:,:3].all(axis=2) & same[:,:,7]
        if mat in ('Reef','Salvage'):
            band=np.floor(v[:,:,6]+.01)
            collapsed &= band==np.roll(band,1,axis=1)
        return tri[~collapsed.any(axis=1)]

    def save(self,name,lod=2.):
        data=bytearray(b'UMDL')
        def uint(*n): data.extend(struct.pack('<'+'I'*len(n),*n))
        verts=np.array(self.vertices,dtype='<f4')
        remap=np.arange(len(verts))
        for i,k in self.far.items():remap[i]=k
        groups=[]
        for mat,indices in self.groups.items():
            original=np.asarray(indices).reshape(-1,3)
            levels=[self.clean(verts,original,mat)]
            if lod and self.far:
                far=remap[original]
                if not np.array_equal(far,original):
                    far=far[(far!=np.roll(far,1,axis=1)).all(axis=1)]
                    levels.append(self.clean(verts,far,mat))
            groups.append(levels)
        flat=np.concatenate([tri for levels in groups for tri in levels]).ravel()
        used=np.zeros(len(verts),dtype=bool)
        used[flat]=True
        flat=(np.cumsum(used)-1)[flat]
        packed=verts[used]
        uint(1,len(packed),11,0,0); data.extend(packed.tobytes())
        size=2 if len(packed)<=65536 else 4
        uint(1,len(flat),size);data.extend(np.array(flat,dtype='<u2' if size==2 else '<u4').tobytes())
        uint(len(self.groups));offset=0
        for levels in groups:
            uint(0,len(levels))
            for level,tri in enumerate(levels):
                data.extend(struct.pack('<f5I',lod if level else 0,0,0,0,offset,tri.size))
                offset+=tri.size
        uint(0,0)
        data.extend(struct.pack('<6f',*verts[:,:3].min(axis=0),*verts[:,:3].max(axis=0)))
        for g in self.groups.values(): data.extend(struct.pack('<3f',*verts[g,:3].mean(axis=0)))
        (ASSETS/'Models'/f'{name}.mdl').write_bytes(data)
        return list(self.groups)
