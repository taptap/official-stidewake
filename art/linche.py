"""Bake the dialogue rig from the two approved T-pose GLBs. Run with python art/linche.py."""
import io
import json
import struct

import numpy as np
from PIL import Image

from mesh import ASSETS, ROOT

vertex = np.dtype([('p', '3f'), ('n', '3f'), ('c', '4u1'), ('uv', '2f'),
                   ('t', '4f'), ('w', '4f'), ('j', '4u1')])


class CastGLB:
    def __init__(self, name):
        data = (ROOT / 'art/cast' / name).read_bytes()
        size = struct.unpack_from('<I', data, 12)[0]
        self.doc = json.loads(data[20:20+size])
        self.bin = memoryview(data)[28+size:]

    def view(self, index):
        v = self.doc['bufferViews'][index]
        offset = v.get('byteOffset', 0)
        assert 'byteStride' not in v
        return self.bin[offset:offset+v['byteLength']]

    def read(self, index):
        a = self.doc['accessors'][index]
        dtype = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
        width = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        values = np.zeros((a['count'], width), dtype[a['componentType']])
        if 'bufferView' in a:
            values[:] = np.frombuffer(self.view(a['bufferView']), values.dtype,
                                      offset=a.get('byteOffset', 0)).reshape(values.shape)
        if 'sparse' in a:
            sparse = a['sparse']
            idx = sparse['indices']
            rows = np.frombuffer(self.view(idx['bufferView']), dtype[idx['componentType']])
            values[rows] = np.frombuffer(self.view(sparse['values']['bufferView']), values.dtype).reshape(-1, width)
        if a.get('normalized'):
            return values.astype('f') / np.iinfo(values.dtype).max
        return values


def inner_lips(v, triangles):
    # The two ribbons each have an outer and a recessed row. The source has
    # alternating winding along each row; orient both towards the oral cavity.
    outer, inner = np.split(v, 2)
    assert np.allclose(outer['p'][:, 0], inner['p'][:, 0])
    # Overlap the mouth lining even when Pucker pushes the lips forward.
    inner['p'][:, 2] += .006
    for row in (outer, inner):
        upper, lower = np.split(row['n'], 2)
        upper[upper[:, 1] > 0] *= -1
        lower[lower[:, 1] < 0] *= -1
    xyz = v['p'][triangles]
    faces = np.cross(xyz[:, 1]-xyz[:, 0], xyz[:, 2]-xyz[:, 0])
    flip = np.einsum('ij,ij->i', faces, v['n'][triangles].mean(axis=1)) < 0
    triangles[flip] = triangles[flip][:, [0, 2, 1]]
    v['uv'][:, 0] = v['p'][:, 0] / np.abs(v['p'][:, 0]).max()
    outer['uv'][:, 1] = 1


def waist_normals(v):
    # The decimation folded the cloth normals onto the skin. Extend the clean
    # midriff shading up to the hem and down to the inside of the waistband.
    x, y, z = v['p'].T
    front = (z < 0) & (np.abs(x) < .095)
    ring = v[front & (y > 1.114) & (y < 1.145)]
    hem = np.clip((.015 - np.abs(y - 1.159)) / .009, 0, 1)
    belt = np.clip((.012 - np.abs(y - 1.088)) / .006, 0, 1) * (z < -.06)
    rows = front & ((hem + belt) > 0)
    delta = v['p'][rows, None, ::2] - ring['p'][None, :, ::2]
    weights = np.exp(-np.sum(delta**2, axis=2) / .024**2)
    target = weights @ ring['n'] / weights.sum(axis=1, keepdims=True)
    blend = (.82 * hem + .88 * belt)[rows, None]
    n = v['n'][rows] * (1 - blend) + target * blend
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    t = v['t'][rows, :3]
    t -= n * np.sum(t * n, axis=1, keepdims=True)
    v['n'][rows] = n
    v['t'][rows, :3] = t / np.linalg.norm(t, axis=1, keepdims=True)


def bake():
    full, light = CastGLB('LinChe/LinChe.glb'), CastGLB('LinChe/LinChe-LOD.glb')
    doc = full.doc
    joints = doc['skins'][0]['joints']
    assert joints == list(range(25)) and doc['nodes'][:25] == light.doc['nodes'][:25]
    assert np.array_equal(full.read(doc['skins'][0]['inverseBindMatrices']),
                          light.read(light.doc['skins'][0]['inverseBindMatrices']))
    # Additional deform bones are leaves of the original rig (except for the fingertips).
    bind = full.read(doc['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
    bind[:, 2, 3] *= -1
    parent = {child: j for j in joints for child in doc['nodes'][j].get('children', [])}
    bones = [(doc['nodes'][j]['name'], parent.get(j, j), -bind[j, :3, 3]) for j in joints]
    for side, prefix, arm in [(-1, 'R', 8), (1, 'L', 18)]:
        bones.append((prefix+'Elbow', arm, bones[arm+1][2]))
        bones.append((prefix+'ForearmBase', arm, bones[arm+1][2]))
        bones.append((prefix+'Knuckles', arm+2, np.array([side*.708, 1.382, 0], 'f')))
        bones.append((prefix+'Fingers', len(bones)-1, np.array([side*.754, 1.381, 0], 'f')))
    buffers, indices, groups, morphs = [], [], [], {}
    flip = np.array([1, 1, -1], 'f')
    start = offset = 0
    for i, mesh in enumerate(doc['meshes']):
        src = light if mesh['name'] == 'Deck | Flight suit' else full
        for prim in src.doc['meshes'][i]['primitives']:
            mat = prim['material']
            factors = doc['materials'][mat]['pbrMetallicRoughness']
            attrs = {key: src.read(j) for key, j in prim['attributes'].items()}
            v = np.zeros(len(attrs['POSITION']), vertex)
            v['p'] = attrs['POSITION'] * flip
            v['n'] = attrs['NORMAL'] * flip
            v['uv'] = attrs.get('TEXCOORD_0', 0)
            v['t'] = attrs.get('TANGENT', [1, 0, 0, 1]) * np.array([1, 1, -1, -1])
            v['w'], v['j'] = attrs['WEIGHTS_0'], attrs['JOINTS_0']
            if src is light:
                waist_normals(v)
                # Skin BBW + painted elbow, twist and glove weights on the LOD suit only.
                with np.load(ROOT/'art/cast/LinChe/Arms.npz') as layer:
                    rows = layer['rows']
                    assert np.array_equal(v['p'][rows], layer['positions']), 'Rebind changed suit topology'
                    v['w'][rows], v['j'][rows] = layer['weights'], layer['bones']
            assert v['j'].max() < len(bones) and np.allclose(v['w'].sum(1), 1, atol=.0001)
            rgb = attrs.get('COLOR_0', factors.get('baseColorFactor', [1, 1, 1])[:3])
            v['c'][:, :3] = np.rint(np.clip(rgb, 0, 1) * 255)
            v['c'][:, 3] = round(255 * factors['roughnessFactor'])
            tri = src.read(prim['indices']).reshape(-1, 3)[:, [0, 2, 1]]
            # Head and eyelids must go through the same skin response. Alpha
            # selects texture vs vertex pigment, not transparency.
            if mat in (2, 7):
                v['c'][:, 3] = 255 if mat == 2 else 0
            if mesh['name'] == 'Lips | inside':
                inner_lips(v, tri)
            if mesh['name'] in ('Mouth', 'Incisors'):
                v['uv'][:, 0] = v['p'][:, 0] / np.abs(v['p'][:, 0]).max()
                depth = (v['p'][:, 1].max()-v['p'][:, 1]) / np.ptp(v['p'][:, 1])
                v['uv'][:, 1] = -depth if mesh['name'] == 'Mouth' else depth

            # Iris, suit, head (including eyelids), oral cavity, enamel, flyaways.
            slot = (0, 1, 2, 3, 4, 5, 5, 2)[mat]
            if not groups or slot != groups[-1][0]:
                assert slot == len(groups)
                groups.append([slot, start, 0])
            groups[-1][2] += tri.size
            start += tri.size
            indices.append(tri.ravel() + offset)
            buffers.append(v)
            for name, target in zip(mesh.get('extras', {}).get('targetNames', []), prim.get('targets', [])):
                pos = src.read(target['POSITION']) * flip
                norm = src.read(target['NORMAL']) * flip if 'NORMAL' in target else np.zeros_like(pos)
                rows = np.flatnonzero((pos != 0).any(1) | (norm != 0).any(1))
                delta = np.empty(len(rows), [('i', '<u4'), ('p', '3f'), ('n', '3f')])
                delta['i'], delta['p'], delta['n'] = rows+offset, pos[rows], norm[rows]
                morphs.setdefault(name, []).append(delta)
            offset += len(v)

    vb = np.concatenate(buffers)
    ib = np.concatenate(indices).astype('<u4')
    assert ib.max() < len(vb) and len(groups) == 6 and len(morphs) == 7
    assert all('rotation' not in doc['nodes'][j] and 'scale' not in doc['nodes'][j] for j in joints)
    translations = [doc['nodes'][j]['translation']*flip for j in joints]
    write_rig('LinChe', vb, ib, groups, morphs, bones, translations)
    textures = ['Iris', 'Deck', 'DeckORM', 'DeckNormal', 'Face', 'FaceORM', 'FaceNormal']
    for img, name in zip(doc['images'], textures, strict=True):
        data = full.view(img['bufferView'])
        save_map('LinChe'+name, Image.open(io.BytesIO(data)))


def save_map(name, image):
    # The desktop texture loader needs four channels and a sibling XML for mip generation.
    image.convert('RGBA').save(ASSETS/f'Surface/{name}.png', compress_level=7)


def write_rig(actor, vb, ib, groups, morphs, bones, translations=()):
    affected = np.concatenate([part['i'] for parts in morphs.values() for part in parts])
    out = bytearray(b'UMD2')

    def pack(fmt, *values):
        out.extend(struct.pack('<'+fmt, *values))

    def string(name):
        out.extend(name.encode()+b'\0')

    # One skinned buffer; morph ranges and indices exceed 16 bits on the portrait mesh.
    pack('12I', 1, len(vb), 7, 3, 259, 1286, 1026, 772, 1540, 1797,
         affected.min(), np.ptp(affected)+1)
    out.extend(vb.tobytes())
    pack('3I', 1, len(ib), ib.itemsize)
    out.extend(ib.tobytes())
    pack('I', len(groups))
    for _, first, count in groups:
        pack('8I', 0, 1, 0, 0, 0, 0, first, count)
    pack('I', len(morphs))
    for name, parts in morphs.items():
        string(name)
        data = np.concatenate(parts)
        pack('4I', 1, 0, 3, len(data))
        out.extend(data.tobytes())

    pack('I', len(bones))
    for j, (name, owner, pivot) in enumerate(bones):
        if j < len(translations):
            translation = translations[j]
        else:
            translation = pivot-bones[owner][2] if owner != j else pivot
        string(name)
        pack('I10f', owner, *translation, 1, 0, 0, 0, 1, 1, 1)
        pack('12f', *np.column_stack((np.eye(3), -pivot)).ravel())
        mask = (vb['w'] * (vb['j'] == j)).sum(1) > .05
        pts = vb['p'][mask] - pivot
        if len(pts):
            pack('B7f', 3, np.linalg.norm(pts, axis=1).max(), *pts.min(0), *pts.max(0))
        else:
            pack('B', 0)
    pack('6f', *vb['p'].min(0), *vb['p'].max(0))
    for _, first, count in groups:
        pack('3f', *vb['p'][ib[first:first+count]].mean(0))
    pack('BIBI', 0, 0, 0, 0)
    (ASSETS/'Models'/f'{actor}.mdl').write_bytes(out)
    print(len(vb), 'vertices,', len(ib)//3, 'triangles,', len(out), 'bytes')


if __name__ == '__main__':
    bake()
