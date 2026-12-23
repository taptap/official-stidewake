"""Cosine-weighted accessibility from orthographic depth slices of the actual mesh."""
import numpy as np
from numba import njit,prange

@njit(parallel=True)
def horizon(p,n,faces,samples,res,span):
    b=np.zeros((samples,len(p),2),np.float32)
    for s in prange(samples):
        a=s*2.39996322973
        y=1-2*(s+.5)/samples
        r=np.sqrt(1-y*y)
        x=r*np.cos(a);z=r*np.sin(a)
        depth=np.full((res,res),-100.,np.float32)
        v=np.empty_like(p)
        for i in range(len(p)):
            h=p[i,0]*np.cos(a)+p[i,2]*np.sin(a)
            v[i,0]=(p[i,2]*np.cos(a)-p[i,0]*np.sin(a))*res/span+res*.5
            v[i,1]=(h*y-p[i,1]*r)*res/span+res*.5
            v[i,2]=h*r+p[i,1]*y
        for f in faces:
            i,j,k=f
            u,w,d=v[i];ux,wx,dx=v[j]-v[i];uy,wy,dy=v[k]-v[i]
            det=ux*wy-uy*wx
            if abs(det)<1.e-6:continue
            for row in range(max(0,int(min(w,w+wx,w+wy))),min(res,1+int(max(w,w+wx,w+wy)))):
                for col in range(max(0,int(min(u,u+ux,u+uy))),min(res,1+int(max(u,u+ux,u+uy)))):
                    sx=((col-u)*wy-(row-w)*uy)/det
                    sy=((row-w)*ux-(col-u)*wx)/det
                    if sx>=0 and sy>=0 and sx+sy<=1:
                        depth[row,col]=max(depth[row,col],d+dx*sx+dy*sy)
        for i in range(len(p)):
            nd=n[i,0]*x+n[i,1]*y+n[i,2]*z
            if nd<=.07: continue
            u,w,d=v[i]
            gap=depth[int(w+.5),int(u+.5)]-d
            b[s,i,0]=nd if gap<.007+.55*span/res/nd else 0
            b[s,i,1]=nd
    return b

def bake(mesh,samples=64,transparent=()):
    v=np.array(mesh.vertices)
    faces=np.array([i for material,g in mesh.groups.items() if material not in transparent for i in g]).reshape(-1,3)
    p=v[:,:3].copy();p-=(p.min(axis=0)+p.max(axis=0))*.5
    span=np.max(np.linalg.norm(p,axis=1))*2.1
    weights=horizon(p,v[:,3:6].copy(),faces,samples,1024,span).sum(axis=0)
    v[:,6]=np.clip(weights[:,0]/np.maximum(weights[:,1],.01),0,1)
    print('Baked',len(v),'vertices',len(faces),'triangles. AO:',np.percentile(v[:,6],[5,50,95]))
    mesh.vertices=v

def bake_structure(mesh):
    # Only projected finishes have a free UV. Preserve the glass, dials, foliage and lamps.
    opaque={'iron','rust','tar','ash','bone','moss','ochre','flare','nickel','breakstone'}
    indices=[i for key,group in mesh.groups.items() if key in opaque for i in group]
    data=np.asarray(mesh.vertices)
    bake(mesh)
    data[indices,6]=mesh.vertices[indices,6]
    data[indices,7]=10
    # Shells and fronds use U for fluting and veins; only the substrate takes AO.
    shore=[i for i in mesh.groups.get('swash',[]) if data[i,7]<3]
    data[shore,6]=mesh.vertices[shore,6]
    mesh.vertices=data
