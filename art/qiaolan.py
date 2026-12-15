"""Bake Qiao Lan's two Tripo 3.1 sculpts. Requires meshoptimizer 0.2.30a0, numpy, scipy and Pillow."""
import ctypes
import io
import numpy as np
import meshoptimizer
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from scipy.interpolate import CubicSpline
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from linche import CastGLB, vertex, write_rig
from mesh import ASSETS, ROOT


def smooth(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-10)


def main_shell(v, tri):
    # Weld only for connectivity: the cuts leave scraps across UV seams.
    _, ids = np.unique(v['p'], axis=0, return_inverse=True)
    faces = ids.ravel()[tri]
    edges = faces.ravel(), faces[:, [1, 2, 0]].ravel()
    graph = coo_matrix((np.ones(faces.size, bool), edges))
    _, labels = connected_components(graph, directed=False)
    shells = labels[faces[:, 0]]
    return tri[shells == np.bincount(shells).argmax()]


def tangents(v, tri):
    p, q = v['p'][tri], v['uv'][tri]
    a, b = p[:, 1]-p[:, 0], p[:, 2]-p[:, 0]
    u, w = q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]
    sign = np.sign(u[:, 0]*w[:, 1]-u[:, 1]*w[:, 0])[:, None]
    t = np.zeros_like(v['n'])
    bit = np.zeros_like(t)
    for i in tri.T:
        np.add.at(t, i, (a*w[:, 1:]-b*u[:, 1:])*sign)
        np.add.at(bit, i, (b*u[:, :1]-a*w[:, :1])*sign)
    n = v['n']
    t -= n * np.sum(t*n, axis=1, keepdims=True)
    bad = np.linalg.norm(t, axis=1) < 1e-10
    t[bad] = np.cross(n[bad], np.eye(3)[np.argmin(abs(n[bad]), axis=1)])
    v['t'][:, :3] = unit(t)
    v['t'][:, 3] = np.where(np.sum(np.cross(n, t)*bit, axis=1) < 0, -1, 1)


def sculpt(path, name, budget):
    glb = CastGLB(path)
    prim = glb.doc['meshes'][0]['primitives'][0]
    p, normal, uv = [glb.read(prim['attributes'][key]) for key in ('POSITION','NORMAL','TEXCOORD_0')]
    indices = glb.read(prim['indices']).ravel()
    dst = np.empty_like(indices)
    count = meshoptimizer.simplify_with_attributes(
        dst, indices, p, np.column_stack((normal, uv)), [.008]*3+[.19]*2,
        target_index_count=budget*3, target_error=ctypes.c_float(.002))
    rows, tri = np.unique(dst[:count], return_inverse=True)
    v = np.zeros(len(rows), vertex)
    v['p'] = p[rows][:, [2, 1, 0]] * [-1, 1, -1]
    v['n'] = unit(normal[rows][:, [2, 1, 0]] * [-1, 1, -1])
    v['uv'] = uv[rows]
    v['c'] = 255
    for i, suffix in enumerate(('', 'ORM', 'Normal')):
        data = glb.view(glb.doc['images'][i]['bufferView'])
        im = Image.open(io.BytesIO(data)).convert('RGB')
        size = 4096 if not i or name == 'Face' else 2048
        im.thumbnail((size, size), Image.Resampling.LANCZOS)
        if not i and name == 'Face':
            im = complexion(im, v, tri.reshape(-1, 3))
        im.save(ASSETS/f'Surface/QiaoLan{name}{suffix}.jpg', quality=95, subsampling=0)
        if not i:
            rgb = np.asarray(im)[tuple(np.clip(v['uv'][:, ::-1]*size, 0, size-1).astype(int).T)]
    return v, tri.reshape(-1, 3)[:, [0, 2, 1]], rgb.astype(float)


class Actor:
    def __init__(self):
        self.bones, self.names, self.parts = [], {}, []

    def bone(self, name, parent, pos):
        j = len(self.bones)
        self.names[name] = j
        self.bones.append((name, self.names[parent], np.asarray(pos, 'f')))
        return j

    def add(self, slot, v, tri, shapes=None):
        self.parts.append((slot, v, tri, shapes or {}))

    def export(self):
        buffers, indices, groups, morphs = [], [], [], {}
        start = offset = 0
        for slot, v, tri, shapes in sorted(self.parts, key=lambda part: part[0]):
            if slot == len(groups):
                groups.append([slot, start, 0])
            groups[slot][2] += tri.size
            start += tri.size
            rows, ids = np.unique(tri.ravel(), return_inverse=True)
            indices.append(ids+offset)
            buffers.append(v[rows])
            for name, displacement in shapes.items():
                d = displacement[rows]
                active = np.flatnonzero(np.any(abs(d)>1e-7, axis=1))
                delta = np.zeros(len(active), [('i','<u4'),('p','3f'),('n','3f')])
                delta['i'], delta['p'] = active+offset, d[active]
                morphs.setdefault(name, []).append(delta)
            offset += len(rows)
        vb = np.concatenate(buffers)
        ib = np.concatenate(indices).astype('<u4')
        assert np.allclose(vb['w'].sum(1), 1, atol=.0001) and vb['w'].min() >= -1e-6
        assert vb['j'].max() < len(self.bones)
        assert np.all(np.isfinite(vb['p'])) and ib.max() < len(vb)
        assert np.allclose(np.linalg.norm(vb['n'], axis=1), 1, atol=.001)
        print('Triangles by material:', [g[2]//3 for g in groups], 'bones:', len(self.bones), list(morphs))
        write_rig('QiaoLan', vb, ib, groups, morphs, self.bones)


def suit(actor):
    v, tri, rgb = sculpt('Deck/QiaoLan-H31.glb', 'Deck', 112000)
    x, y, z = v['p'].copy().T
    # Keep the collar but remove the full-body sculpt's neck, head and old ponytail.
    cut = (y > .329) | ((z > .041) & (y > .238) & (abs(x)<.059))
    cut |= (z > .032) & (y > .286) & (abs(x)<.059) & (rgb[:,2]>rgb[:,0]+15)
    cut |= (z > .044) & (y > .065) & (abs(x)<.060) & (rgb[:,2]>rgb[:,0]+56)
    cut |= (y > .306) & (abs(x)<.039) & (rgb[:,0]>rgb[:,2]+22)
    tri = main_shell(v, tri[~cut[tri].any(1)])
    v['p'] = (v['p']+[0,.491,0])*1.79
    # Stretch the collar over the neck rather than letting the two surfaces intersect.
    band = smooth(.286,.319,y)*smooth(.061,.038,abs(x))
    v['p'][:,0] *= 1+.035*band
    v['p'][:,2] -= .002*band
    tangents(v, tri)
    actor.bone('Hips', 'Hips', [0,.955,0])
    actor.bone('Spine', 'Hips', [0,1.082,0])
    actor.bone('Chest', 'Spine', [0,1.245,0])
    actor.bone('Neck', 'Chest', [0,1.448,-.006])
    actor.bone('Head', 'Neck', [0,1.507,-.009])
    for side, prefix in ((-1,'R'), (1,'L')):
        shoulder = actor.bone(prefix+'Shoulder','Chest',[side*.043,1.353,0])
        upper = actor.bone(prefix+'UpperArm',prefix+'Shoulder',[side*.155,1.363,-.006])
        lower = actor.bone(prefix+'LowerArm',prefix+'UpperArm',[side*.405,1.36,-.012])
        hand = actor.bone(prefix+'Hand',prefix+'LowerArm',[side*.675,1.356,-.009])
        elbow = actor.bone(prefix+'Elbow',prefix+'UpperArm',[side*.405,1.36,-.012])
        twist = actor.bone(prefix+'ForearmBase',prefix+'UpperArm',[side*.405,1.36,-.012])
        knuckle = actor.bone(prefix+'Knuckles',prefix+'Hand',[side*.736,1.36,-.01])
        fingers = actor.bone(prefix+'Fingers',prefix+'Knuckles',[side*.778,1.36,-.01])
        thigh = actor.bone(prefix+'UpperLeg','Hips',[side*.081,.924,0])
        shin = actor.bone(prefix+'LowerLeg',prefix+'UpperLeg',[side*.098,.57,.004])
        foot = actor.bone(prefix+'Foot',prefix+'LowerLeg',[side*.111,.122,0])
        sel = x*side >= 0
        d, h = abs(x[sel]), y[sel]
        # Bind the lower panels of the coat to the pelvis, not to the legs.
        panels = (rgb[sel,2] > rgb[sel,0]+6) & (h > -.17)
        legs = smooth(.048,-.052,h)*(~panels)
        knee, ankle = smooth(-.145,-.205,h), smooth(-.38,-.44,h)
        spine = smooth(.015,.123,h)
        chest = smooth(.124,.217,h)
        blade = smooth(.017,.107,d)*smooth(.164,.273,h)
        arm = smooth(.049,.13,d)*smooth(.156,.242,h)
        bend = smooth(.181,.225,d)
        roll = smooth(.222,.246,d)
        wrist = smooth(.256,.343,d)
        palm = smooth(.351,.391,d)
        curl = smooth(.394,.423,d)
        tips = smooth(.42,.449,d)
        ids = [0,1,2,shoulder,upper,elbow,twist,lower,hand,knuckle,fingers,thigh,shin,foot]
        weights = np.stack(((1-spine)*(1-legs),spine*(1-chest),chest*(1-blade)*(1-arm),
            blade*(1-arm),arm*(1-bend),bend*(1-roll),roll*(1-wrist),wrist*(1-palm),
            palm*(1-curl),curl*(1-tips),tips,legs*(1-knee),legs*knee*(1-ankle),legs*ankle),axis=1)
        ranked = np.argsort(-weights, axis=1)[:,:4]
        w = np.take_along_axis(weights,ranked,axis=1)
        v['w'][sel] = w/w.sum(1, keepdims=True)
        v['j'][sel] = np.asarray(ids)[ranked]
    # Opaque piping and the neoprene suit need depth and shadows. The clear panels don't.
    coat = (rgb[:, 2]>125) & (rgb[:, 0]<rgb[:, 2]+4) & (y>-.17) & (y<.131)
    clear = coat[tri].sum(1)>=2
    actor.add(1,v,tri[~clear])
    actor.add(5,v,tri[clear])


# Work in the head sculpt's front elevation (1280 samples across) until binding.
SCALE = np.array([.000235, -.000235, -.000235])
ORIGIN = np.array([0, 1.56674, -.076]) - [563, 705, 1052]*SCALE


def complexion(im, v, tri):
    # Register the concept to the REST sculpt, so pigment follows all seven morphs.
    # Rasterize triangle IDs in the original atlas, including padding for mipmaps.
    p = (640 + v['p']*[1280,-1280,-1280] - [563,0,0]).astype('f')
    x,y,z = p[tri].mean(1).T
    tri = tri[(abs(x)<267)&(y>448)&(y<1110)&(z>875)]
    uv = v['uv'][tri]*im.width
    ids = Image.new('I', im.size)
    draw = ImageDraw.Draw(ids)
    for i, corners in enumerate(uv):
        draw.polygon(tuple(corners.ravel()), i+1)
    index = np.asarray(ids)
    index = np.where(index, index, ndimage.maximum_filter(index, size=5))
    j,i = np.nonzero(index)
    t = index[j,i]-1
    a,b,c = uv[t].transpose(1,0,2)
    def cross(u,w):
        return u[:,0]*w[:,1]-u[:,1]*w[:,0]
    q = np.column_stack((i,j)).astype('f')+.5-a
    area = cross(b-a,c-a)
    area[abs(area)<1e-6] = 1
    weights = np.column_stack([cross(b-a-q,c-a-q),cross(q,c-a),cross(b-a,q)])/area[:,None]
    weights = np.clip(weights,0,1)
    x,y,z = (np.einsum('ij,ijk->ik',weights,p[tri[t]])/weights.sum(1,keepdims=True)).T
    # Keep only the colour variation and fine relief, not the studio highlights,
    # painted pupils or shadows cast by the loose strands in the illustration.
    ref = np.asarray(Image.open(ROOT/'art/cast/QiaoLan/Portrait.png').convert('RGB'), 'f')
    grain = ref[:,:,1]-ndimage.gaussian_filter(ref[:,:,1], 1.8)
    ref = np.minimum(ref, ndimage.gaussian_filter(ref,(5,5,0))+5)
    dx = abs(x)-119
    orbit = np.hypot(dx/78,(y-708+.138*dx)/43)
    brow = smooth(613,637,y)*smooth(687,663,y)*smooth(15,51,abs(x))*smooth(211,163,abs(x))
    rx = 530+.795*abs(x)
    ry = np.interp(y,[450,620,660,705,785,865,886,948,985,1093],
                       [350,482,513,551,618,679,696,742,770,853])
    ry -= 4*brow
    # Borrow the unobstructed brow across the parting; fade back to the
    # original side below the lid, retaining asymmetry in the cheeks and lips.
    def project(u):
        return np.column_stack([ndimage.map_coordinates(ch,(ry,u),order=1) for ch in (*ref.transpose(2,0,1),grain)])
    sample = project(rx)
    sample += (project(530+.795*x)-sample)*smooth(714,773,y)[:,None]
    image = np.array(im.filter(ImageFilter.UnsharpMask(radius=2,percent=90,threshold=3)))
    base = image[j,i].astype('f')
    face = smooth(893,1000,z)*smooth(493,575,y)*smooth(1093,1031,y)*smooth(244,172,abs(x))
    skin = smooth(4,29,base[:,0]-base[:,2])*smooth(1.02,1.38,orbit)
    lip = smooth(1.14,.72,np.hypot(x/97,(y-949)/41))
    cheek = np.exp(-((abs(x)-155)/83)**2-((y-795)/65)**2)
    tone = sample[:,:3]*[.97,.947,.94]
    tone -= cheek[:,None]*[0,11,4]
    tone += np.clip(sample[:,3:],-6,6)*(.85+.55*brow[:,None])
    strength = face*np.maximum(skin*(.60+.16*lip),.96*brow*smooth(1110,1085,z))
    image[j,i] = np.clip(base+(tone-base)*strength[:,None],0,255)
    return Image.fromarray(image)


def grid(rows, cols):
    i = np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()[:,None]
    return np.vstack([i+[0,1,cols],i+[1,cols+1,cols]])


def attached(actor, count, color):
    v = np.zeros(count, vertex)
    v['c'][:,:3] = color
    v['n'][:,2] = -1
    v['t'] = [1,0,0,-1]
    v['j'][:,0] = actor.names['Head']
    v['w'][:,0] = 1
    return v


def flyaways(actor):
    # Cubic guides follow the swept locks, in the same coordinates as the lids.
    # Tapered ribbons break up the solid Tripo fringe without alpha sorting.
    guides = [
        [(-30,384,1107),(-101,343,1256),(13,640,1230),(-134,683,1138)],
        [(-53,386,1126),(-122,410,1215),(-28,560,1232),(-183,676,1128)],
        [(-68,353,1110),(-195,338,1250),(-127,710,1133),(-343,745,1024)],
        [(-96,355,1098),(-262,388,1204),(-262,725,1126),(-401,644,938)],
        [(-119,309,1032),(-216,258,1070),(-359,513,941),(-320,624,860)],
        [(31,392,1071),(145,284,1254),(42,615,1206),(236,685,1061)],
        [(66,371,1094),(224,295,1187),(155,789,1128),(344,702,979)],
        [(106,344,1083),(281,349,1150),(240,723,1078),(373,613,928)],
        [(121,318,1018),(233,285,1052),(324,474,962),(325,635,816)],
    ]
    rng = np.random.default_rng(731)
    t = np.linspace(0,1,33)[:,None]
    basis = np.hstack([(1-t)**3,3*t*(1-t)**2,3*t**2*(1-t),t**3])
    for guide in guides:
        for _ in range(7):
            path = basis @ (guide+rng.normal(size=(4,3))*[[5,7,5],[19,16,8],[24,18,13],[21,14,12]])
            tangent = np.gradient(path,axis=0)
            lateral = unit(np.cross(tangent,[0,0,1]))
            half = lateral*rng.uniform(.48,1.1)*(1-.94*t**2)
            shade = rng.uniform(.6,1.18)*(1-.39*t+.14*np.sin(12*t))
            v = attached(actor,2*len(t),np.repeat(shade*[143,153,191],2,axis=0))
            v['p'] = ORIGIN+(np.stack([path-half,path+half],axis=1).reshape(-1,3)+[563,0,0])*SCALE
            v['n'] = np.repeat(unit(np.cross(lateral,tangent))*[1,-1,-1],2,axis=0)
            actor.add(2,v,grid(len(t),2))


def socket(dx, y):
    h = y-708+dx*.138
    r = np.hypot(dx/82,h/44)
    depth = 1060-.27*dx-.00095*dx**2-.31*h+.0065*h**2
    dxn = .27+.0019*dx+.138*(.31-.013*h)
    dyn = -.31+.013*h
    normal = unit(np.stack([dxn,dyn,-np.ones_like(h)],axis=-1))
    return r,depth,normal


def lashes(actor, side, blink, upper, opened, closed):
    # Lock centres (from duct to temple), outward sweep and curl. The last
    # three locks carry the wing past the corner rather than pointing up.
    if upper:
        guides = [(-42,-4,5),(-36,-6,9),(-29,-7,13),(-22,-7,10),(-15,-5,16),
                  (-10,-3,13),(-5,2,22),(0,6,18),(7,11,24),(13,12,17),
                  (18,15,24),(23,16,18),(27,20,21),(31,21,17),(35,25,21),
                  (38,29,16),(41,32,21),(43,32,11),(45,42,21),(47,36,5)]
        strands = [(-2.6,.86),(-1.3,.50),(0,1),(1,.57),(2,.77)]
    else:
        guides = [(-37,-8,6),(-29,-7,8),(-21,-5,12),(-11,-2,14),(-1,2,11),
                  (8,6,17),(15,7,13),(22,9,17),(28,13,13),(34,15,14),(40,17,10),(45,14,7)]
        strands = [(-1.3,.52),(0,1),(1.8,.79)]
    rng = np.random.default_rng(83+side)
    # Short crossing strands fill the roots without closing the gaps at the tips.
    x, sweep, curl = np.repeat(guides,len(strands),axis=0).T
    offsets, lengths = np.tile(strands,(len(guides),1)).T
    main = offsets==0
    spacing = offsets + rng.uniform(-.65,.65,len(x))
    scale = np.where(main,1,lengths*rng.uniform(.86,1.14,len(x)))
    reach = scale*sweep - .55*spacing + rng.uniform(-1.4,1.4,len(x))
    lift = scale*curl + rng.uniform(-1.6,1.6,len(x))
    depth = (6+.67*np.hypot(sweep,curl))*scale
    radius = np.where(main,2.05,1.39) if upper else np.where(main,1.55,1.03)
    bend = rng.uniform(-1.6,2.8,len(x)) + .6*spacing
    t = np.linspace(0,1,9)[None,:]

    def ribbons(lid, shut):
        # Both poses start at the same barycentric point of the moving edge.
        rim = lid[1 if upper else 2]
        root = np.column_stack([np.interp(x+spacing,side*(rim[:,0]-563)-119,c) for c in rim.T])
        dx = reach[:,None]*t + bend[:,None]*t*(1-t)*2.1
        dz = depth[:,None]*t*(1.75-.75*t)
        if not upper:
            dy = lift[:,None]*t**1.65
        elif shut:
            # A curled tip turns back towards the lid during the blink.
            dy = (.47*depth+1.3*bend)[:,None]*t*(2.5-1.5*t)
        else:
            # A low sweep before the upturn keeps a full outer silhouette.
            dy = -lift[:,None]*t**1.7 + (.65*reach-2)[:,None]*t*(1-t)
        path = root[:,None,:] + np.stack([side*dx,dy,dz+.3],axis=2)
        lateral = unit(np.cross(np.gradient(path,axis=1),[0,0,1]))
        if upper and not shut:
            # Keep the transverse axis on the same side through half-blink.
            lateral[abs(reach)<.69*depth] *= -1
        half = lateral * (radius[:,None]*(1-(.75 if upper and shut else .51)*t))[:,:,None]
        return np.stack([path-half,path+half],axis=2).reshape(-1,3)

    fans = ribbons(opened,False)
    v = attached(actor,len(fans),[13,7,9] if upper else [24,10,10])
    v['p'] = ORIGIN+fans*SCALE
    opacity = np.where(main,238,177) if upper else np.where(main,151,81)
    opacity = opacity*(.36+.64*smooth(-46,-9,x))
    v['c'][:,3] = np.repeat(opacity,2*t.size)
    v['uv'][:,0] = np.tile([0,1],len(fans)//2)
    v['uv'][:,1] = np.tile(np.repeat(t,2),len(x))
    tri = grid(t.size,2) + np.arange(0,len(fans),2*t.size)[:,None,None]
    actor.add(6,v,tri.reshape(-1,3),{blink:(ribbons(closed,True)-fans)*SCALE})


def lid_margin(actor, side, blink, upper, opened, closed, curve):
    # Continue each cut edge behind the eyeball's surface. Without a lining,
    # oblique cameras can see into the head through the inner corner.
    x = side*(opened[0,:,0]-563)-119
    duct = smooth(-33,-55,x)
    t = np.linspace(0,1,6)[:,None]

    def lining(lid):
        dx = x+9*duct*t
        y = lid[0,:,1] + (2.3 if upper else -.9)*t*curve
        inside = 969+np.sqrt(86**2-dx**2-(y-705)**2)
        z = lid[0,:,2]*(1-t)+inside*t
        return np.stack([563+side*(119+dx),y,z],axis=2).reshape(-1,3)

    color = np.array([.049,.019,.023] if upper else [.38,.157,.139])
    pigment = color + (np.array([.28,.086,.074])-color)*duct[:,None]
    pigment = pigment[None,:,:]*(1-.4*t[:,:,None])
    v = attached(actor,len(t)*len(x),255*pigment.reshape(-1,3))
    shape = lining(opened)
    v['p'] = ORIGIN+shape*SCALE
    if upper:
        # Roll the wet part of the tear duct into the socket. Its reflection
        # comes from the same light as the lower waterline.
        nx = side*(1.6*t-.92)*duct
        ny = (x+51)*.23*duct + .2*t
        v['n'] = unit(np.stack([nx,ny,-np.ones_like(nx)],axis=2)).reshape(-1,3)
        v['uv'][:,0] = np.tile(2*duct,len(t))
    else:
        v['n'] = unit(np.stack([side*x/86+0*t,.18-.6*t+0*x,-np.ones_like(t*x)],axis=2)).reshape(-1,3)
        v['uv'][:,0] = 2+np.tile(x/120,len(t))
    actor.add(2,v,grid(len(t),len(x)),{blink:(lining(closed)-shape)*SCALE})

    # Feather the contact shadow along the eyeball, not across the lid skin.
    def shadow(lid):
        dx = np.broadcast_to(x,(len(t),len(x)))
        y = lid[0,:,1] + (22*t-3 if upper else 2-11*t)
        z = 973.3+np.sqrt(86**2-dx**2-(y-705)**2)
        return np.stack([563+side*(119+dx),y,z],axis=2).reshape(-1,3)

    shade = attached(actor,len(t)*len(x),[4,2,5] if upper else [47,15,19])
    shade['uv'][:,0] = .5
    strength = (154 if upper else 66) + 55*smooth(18,46,abs(x))
    shade['c'][:,3] = ((1-t)**1.5*strength).ravel()
    shape = shadow(opened)
    shade['p'] = ORIGIN+shape*SCALE
    actor.add(6,shade,grid(len(t),len(x)),{blink:(shadow(closed)-shape)*SCALE})


def eyes(actor, src):
    # Trace the two contours separately: a low tear duct, a flatter lower
    # waterline and an upper lid that peaks just outside the pupil.
    stations = [-56,-48,-35,-20,-6,6,18,31,43,50]
    arch = CubicSpline(stations,[725,714.2,704.5,695.2,691.2,690.1,691.5,695.8,700.2,702])
    waterline = CubicSpline(stations,[725,721.5,720.5,722.6,725.4,726.1,724.7,720,711.9,702])
    seam = CubicSpline(stations,[725,721.4,720,720.6,720.9,720,717.8,713.2,706.9,702])
    for side, key in [(-1,'R'),(1,'L')]:
        cx = 563 + 119*side
        prim = src.doc['meshes'][int(side>0)]['primitives'][0]
        p = src.read(prim['attributes']['POSITION'])*[1,1,-1]
        pivot = (p.min(0)+p.max(0))/2
        eye = attached(actor,len(p),255)
        eye['n'] = unit(p-pivot)
        eye['uv'] = src.read(prim['attributes']['TEXCOORD_0'])
        eye['uv'] = .5 + (eye['uv']-.5)*1.035 + [0,.019]
        center = ORIGIN + SCALE*[cx,705,971]
        eye['j'][:,0] = actor.bone(key+'Eye','Head',center)
        eye['p'] = center+eye['n']*SCALE[0]*86
        actor.add(0,eye,src.read(prim['indices']).reshape(-1,3)[:,[0,2,1]])

        # Match the sculpt and the two moving lids to one continuous socket.
        for upper in (True, False):
            s, r = np.meshgrid(np.sin(np.linspace(-np.pi/2,np.pi/2,97)),np.linspace(0,1,33)**1.22)
            curve = np.maximum(0,1-s*s)
            edge_x = stations[0]+(stations[-1]-stations[0])*(s+1)*.5
            dx = edge_x*(1-r)+98*s*r
            line = 708-.143*dx
            open_edge = (arch if upper else waterline)(edge_x)
            shut_edge = seam(edge_x)
            rim = line + (-1 if upper else 1)*53*np.sqrt(curve)
            fade = smooth(.0,.80,r)[:,:,None]
            inner = [.41,.19,.15] if upper else [.49,.226,.198]
            tint = np.array([.65,.375,.307])*fade+np.array(inner)*(1-fade)
            if upper:
                offset = r-.344+.024*s
                crease = np.exp(-(offset/.037)**2)*curve**.46
                # Taper only the painted fold toward the nose, not the lid or its blink shape.
                fold = smooth(-20,stations[0],edge_x)
                shadow = np.exp(-((offset+.16*fold)/.037)**2)*curve**.46*(1-fold)
                tint *= (1-.71*shadow+.30*np.exp(-((r-.22)/.09)**2))[:,:,None]
                width = .031+.106*smooth(-.56,.80,s)
                liner = (1-smooth(width-.037,width+.073,r))*smooth(-.99,-.65,s)*smooth(1,.92,s)
                tint += (np.array([.054,.028,.026])-tint)*liner[:,:,None]
            else:
                tint *= (1+.13*np.exp(-((r-.25)/.15)**2)-.12*np.exp(-((r-.49)/.12)**2))[:,:,None]
                tint[0] = [.45,.197,.18]
                tint[1] = [.6,.287,.25] + np.exp(-((s[1,:,None]-.08)/.31)**2)*[.32,.29,.25]
                tint[2] = [.48,.195,.171]
                tint[3] = [.33,.14,.12]
                tint *= (1-.39*smooth(.24,1,s)*smooth(.41,.0,r))[:,:,None]
            corner = smooth(-.67,-.96,s)*smooth(.19,.025,r)
            tint += (np.array([.226,.064,.054])-tint)*corner[:,:,None]

            def lid(edge):
                h = edge*(1-r)+rim*r
                sphere = 971+np.sqrt(np.maximum(0,86**2-dx**2-(h-705)**2))
                radius,depth,_ = socket(dx,h)
                k = smooth(.02,.5,r)
                k = np.maximum(k,smooth(.46,.94,radius))
                w = np.maximum(sphere+3, (sphere+5)*(1-k)+(depth+4)*k)
                if upper:
                    w += smooth(0,.12,r)*(2.6*curve*np.exp(-((r-.21)/.14)**2)-.7*crease)
                w -= 10*smooth(.94,1.19,radius)
                return np.stack([cx+side*dx,h,w],axis=2)

            opened, closed = lid(open_edge), lid(shut_edge)
            v = attached(actor,r.size,np.clip(255*tint.reshape(-1,3),0,255))
            v['p'] = ORIGIN+opened.reshape(-1,3)*SCALE
            # Unwrapped lid coordinates stay with the skin during a blink.
            v['uv'] = opened[:,:,:2].reshape(-1,2)/1152
            du,dv = np.gradient(opened*SCALE,axis=(1,0))
            normal = unit(np.cross(du,dv))
            normal[normal[:,:,2]>0] *= -1
            _,_,outer = socket(dx,opened[:,:,1])
            outer[:,:,0] *= side
            blend = np.maximum(smooth(.07,.61,r),smooth(.48,.90,abs(s)))[:,:,None]
            blend = np.maximum(blend,smooth(-.18,-.65,s)[:,:,None])
            v['n'] = unit(normal*(1-blend)+outer*blend).reshape(-1,3)
            tri = grid(*s.shape)
            if (side>0)==upper:
                tri = tri[:,[0,2,1]]
            blink = 'Blink.'+key
            actor.add(2,v,tri,{blink:(closed-opened).reshape(-1,3)*SCALE})
            lid_margin(actor,side,blink,upper,opened,closed,curve[0])
            lashes(actor,side,blink,upper,opened,closed)

    iris = np.asarray(Image.open(ASSETS/'Surface/LinCheIris.jpg'),float)
    h,w = iris.shape[:2]
    yy,xx = np.ogrid[-.5:.5:h*1j,-.5:.5:w*1j]
    radius = np.hypot(xx,yy)
    mask = smooth(.107,.094,radius)[:,:,None]
    # Keep the radial fibres, but compress their brightest tips so the corneal
    # reflection remains the lightest feature on a sunlit close-up.
    blue = iris[:,:,:1]*[.28,.30,.455]+[13,8,9]
    fibre = smooth(.025,.046,radius)*smooth(.108,.075,radius)
    angle = np.arctan2(yy,xx)
    fibre *= 1+.09*np.sin(angle*23+radius*97)*np.sin(angle*9-radius*61)
    blue += fibre[:,:,None]*[48,64,89]
    glint = (iris[:,:,2]>137)&(radius<.04)
    blue[glint] = np.maximum(iris[glint],[215,232,251])
    sclera = iris - smooth(.24,.104,radius)[:,:,None]*[6,7,7]
    Image.fromarray(np.clip(blue*mask+sclera*(1-mask),0,255).astype('u1')).save(
        ASSETS/'Surface/QiaoLanIris.jpg',quality=100,subsampling=0)


def lip_seam(x):
    return 948-8*(x/88)**4-2*np.sin(x*.089)**2


def split_lips(v, tri):
    # Intersect each crossing triangle with the lip line. Duplicate the new
    # edge so the two sides can part without tearing the corners or the UVs.
    x,y,w = v['p'].T
    delta = y-lip_seam(x-563)
    mask = (abs(x-563)<123)&(w>990)
    cut = mask[tri].all(1)&(delta[tri].min(1)<0)&(delta[tri].max(1)>=0)
    extra, faces = [], []
    lower = list(delta>=0)
    for face in tri[cut]:
        for bottom in (True,False):
            poly = []
            for a,b in zip(face,np.roll(face,-1)):
                if lower[a]==bottom:
                    poly.append(a)
                if lower[a]!=lower[b]:
                    row = v[a].copy()
                    f = delta[a]/(delta[a]-delta[b])
                    for attr in ('p','n','uv'):
                        row[attr] += f*(v[b][attr]-v[a][attr])
                    row['n'] = unit(row['n'])
                    poly.append(len(v)+len(extra))
                    extra.append(row)
                    lower.append(bottom)
            for k in range(2,len(poly)):
                faces.append([poly[0],poly[k-1],poly[k]])
    return np.concatenate([v,np.array(extra,dtype=vertex)]),np.vstack([tri[~cut],faces]),np.array(lower)


def speech(x, y, w, lower):
    depth = smooth(933,1002,w)
    dist = abs(x)
    lip = smooth(78,18,dist)*depth*smooth(882,938,y)*smooth(1110,976,y)
    jaw = smooth(160,15,dist)*depth*smooth(1110,1060,y)*smooth(940,996,y)
    gap = np.where(lower, 36*lip, -6*lip)+18*jaw
    corner = np.exp(-((dist-72)/48)**2-((y-944)/50)**2)*depth
    kiss = smooth(108,36,dist)*smooth(65,14,abs(y-946))*depth
    return {
        'JawOpen':np.column_stack([-x*.037*lip,gap,-gap*.21])*SCALE,
        'Smile':np.column_stack([.179*x*corner,-17*corner,-4*corner])*SCALE,
        'Pucker':np.column_stack([-.24*x*kiss,-.095*(y-946)*kiss,16*kiss])*SCALE,
    }


def mouth(actor, src):
    # Recessed lip returns and continuous lining behind the teeth.
    x,d = np.meshgrid(np.linspace(-104,104,121),[0,1,2,3])
    x = x.ravel()
    d = d.ravel()
    bottom = d>=2
    y = lip_seam(x)+np.choose(d,[-3,-24,49,3])
    w = 1064-44*(x/80)**2-np.choose(d,[0,64,64,0])
    v = attached(actor,len(x),[21,2,3])
    v['p'] = ORIGIN+np.column_stack([563+x,y,w])*SCALE
    v['uv'] = np.column_stack([x/104,np.choose(d,[1,0,-1,1])])
    actor.add(3,v,grid(4,121),speech(x,y,w,bottom))
    prim = src.doc['meshes'][6]['primitives'][0]
    p = src.read(prim['attributes']['POSITION'])*[1,1,-1]
    teeth = attached(actor,len(p),[145,103,82])
    teeth['p'] = (p-[0,1.508,-.081])*[.88,.65,.9]+[0,1.509,-.075]
    teeth['n'] = src.read(prim['attributes']['NORMAL'])*[1,1,-1]
    teeth['uv'][:,0] = p[:,0]/abs(p[:,0]).max()
    teeth['uv'][:,1] = (p[:,1].max()-p[:,1])/np.ptp(p[:,1])
    actor.add(4,teeth,src.read(prim['indices']).reshape(-1,3)[:,[0,2,1]])


def face(actor):
    v, tri, _ = sculpt('QiaoLan/Head-H31.glb','Face',186000)
    v['p'] = 640+v['p']*[1280,-1280,-1280]
    src = CastGLB('LinChe/LinChe.glb')
    flyaways(actor)
    eyes(actor,src)
    mouth(actor,src)
    u,y,w = v['p'][tri].mean(axis=1).T
    radius,depth,_ = socket(abs(u-563)-119,y)
    tri = main_shell(v, tri[~((radius<.90)&(w>945)&(w<depth+19))])
    v,tri,lower = split_lips(v,tri)
    u,y,w = v['p'].copy().T
    x = u-563
    radius,depth,normal = socket(abs(x)-119,y)
    normal[:,0] *= np.sign(x)
    blend = smooth(1.48,1.08,radius)*(w>940)*(w<depth+19)
    # Recess the cut triangles under the new lids. Coarse triangles near the
    # tear ducts can otherwise poke through the crease during a blink.
    v['p'][:,2] += (depth-w-16*smooth(1.04,.80,radius))*blend
    v['n'] = unit(v['n']*(1-blend[:,None])+normal*blend[:,None])
    # Ease the narrow jaw and restore the cheek volume lost below the socket.
    cheek = np.exp(-((abs(x)-158)/91)**2-((y-825)/82)**2)*smooth(925,1030,w)
    jaw = smooth(850,1010,y)*smooth(1125,1070,y)*smooth(800,982,w)
    nose = np.exp(-(x/58)**2-((y-852)/58)**2)*smooth(1040,1080,w)
    v['p'][:,0] += x*(.039*cheek+.058*jaw-.106*nose)
    v['p'][:,1] -= 5*nose+10*jaw*smooth(975,1090,y)
    v['p'][:,2] += 8*cheek-5*nose
    v['n'] = unit(v['n']+np.column_stack([.0018*(abs(x)-158)*np.sign(x)*cheek,.002*(825-y)*cheek,0*x]))
    v['p'] = ORIGIN+v['p']*SCALE
    tail = (w<402)&(y>315)
    length = smooth(420,1270,y)*tail
    v['p'][:,1] -= .38*length
    v['p'][:,2] += .058*length
    v['p'][:,0] *= 1-.68*length**4
    v['p'][:,1] += .043*length**3*np.cos(x*.071)
    v['c'][:,:3] = 255*np.column_stack([1-.88*length,1-.70*length,np.ones(len(x))])
    v['c'][:,3] = 255*(1-blend*smooth(1.39,.99,radius))
    v['c'][(radius<2.25)&(w>890),:3] = [166,96,78]
    neck = smooth(1050,1240,y)*smooth(955,867,w)*(~tail)
    v['p'][:,0] *= 1-.21*neck
    v['p'][:,1] -= .02*neck
    v['p'][:,2] -= .012*neck
    fringe = smooth(738,960,y)*smooth(200,250,abs(x))*smooth(825,990,w)*(1-neck)
    for side, key in [(-1,'R'),(1,'L')]:
        hair = actor.bone(key+'Hair','Head',[.045*side,1.625,-.025])
        sel = x*side>=0
        v['j'][sel,:3] = [actor.names['Head'],actor.names['Neck'],hair]
        v['w'][sel,:3] = np.column_stack([1-neck-fringe,neck,fringe])[sel]
    pony = actor.bone('Ponytail','Head',[0,1.657,.089])
    v['j'][tail,1] = pony
    k = smooth(325,855,y[tail])
    v['w'][tail,:3] = np.column_stack([1-k,k,np.zeros_like(k)])
    brow = np.exp(-((abs(x)-110)/78)**2-((y-649)/31)**2)*smooth(996,1070,w)*(1-blend)
    shapes = speech(x,y,w,lower)
    shapes['BrowUp'] = brow[:,None]*[0,.005,0]
    shapes['BrowIn'] = np.column_stack([-.002*np.sign(x)*brow,-.002*brow,0*brow])
    tangents(v,tri)
    actor.add(2,v,tri,shapes)


if __name__ == '__main__':
    actor = Actor()
    suit(actor)
    face(actor)
    actor.export()
