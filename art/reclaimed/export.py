"""Writes the game's files: .scm meshes, .sca animations and .dds textures.

Also a script of its own, for models changed by hand in Blender:

    blender RCL0201.blend --background --python export.py -- <folder to write the .scm files to>

A model is a mesh called <id>_lod0, <id>_lod1... whose vertex groups are named after bones, and an
armature called <id>_bones. A bone's head is where it turns. Its "turn" property (degrees about X, Y
and Z) is for markers that point somewhere other than forward, such as exhausts.
"""
import math
import struct
import sys

import numpy as np

SCALE = 10      # mesh units for one kit unit. The blueprint's UniformScale undoes it


def axes(v):
    """Blender's axes (forward -Y, up +Z) to the game's (forward +Z, up +Y). +X is left in both."""
    return (v[0], v[2], -v[1])


def quat(q):
    """The same for a rotation, as (w, x, y, z)."""
    return (q[0], q[1], q[3], -q[2])


def qmul(a, b):
    w, x, y, z = a; W, X, Y, Z = b
    return (w * W - x * X - y * Y - z * Z, w * X + x * W + y * Z - z * Y, w * Y - x * Z + y * W + z * X, w * Z + x * Y - y * X + z * W)


def conj(q):
    return (q[0], -q[1], -q[2], -q[3])


def turn(q, v):
    return qmul(qmul(q, (0, *v)), conj(q))[1:]


def rest(bones):
    """Each bone's rest pose against its parent, in the game's axes: [(name, parent index, position,
    rotation, position in the model, rotation in the model)]. `bones` is kit.BONES."""
    from mathutils import Euler
    index = {b['name']: i for i, b in enumerate(bones)}
    world = [(axes([c * SCALE for c in b['at']]), quat(Euler([math.radians(a) for a in b['rot']]).to_quaternion())) for b in bones]
    out = []
    for b, (p, q) in zip(bones, world):
        k = index[b['parent']] if b['parent'] else -1
        if k < 0:
            out.append((b['name'], k, p, q, p, q)); continue
        P, Q = world[k]
        out.append((b['name'], k, turn(conj(Q), [p[i] - P[i] for i in range(3)]), qmul(conj(Q), q), p, q))
    return out


def _pad(b, mark):
    """The game's own files start every section on 16 bytes, filled with 0xC5 and a four-letter mark."""
    n = 16 - len(b) % 16
    if n < 4:
        n += 16
    return b + b'\xc5' * (n - 4) + mark


def write_scm(path, bones, verts, tris):
    """verts: rows of position, normal, tangent, binormal, uv (14 floats) and a bone index."""
    poses = rest(bones)
    assert len(verts) < 65536 and len(bones) < 256, (len(verts), len(bones))
    used = sorted({int(v[14]) for v in verts})
    names, at = b'', []
    b = _pad(b'MODL' + bytes(44), b'NAME')
    for p in poses:
        at.append(len(b) + len(names)); names += p[0].encode() + b'\0'
    b = _pad(b + names, b'SKEL'); bone_at = len(b)
    for (name, parent, pos, rot, P, Q), name_at in zip(poses, at):
        rows = [turn(conj(Q), e) for e in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]     # the inverse, row by row
        t = turn(conj(Q), [-c for c in P])
        b += struct.pack('<16f', *rows[0], 0, *rows[1], 0, *rows[2], 0, *t, 1)
        b += struct.pack('<3f4f4i', *pos, *rot, name_at, parent, 0, 0)
    b = _pad(b, b'VTXL'); vert_at = len(b)
    for v in verts:
        k = int(v[14])
        b += struct.pack('<16f4B', *v[:14], v[12], v[13], k, 0, 0, 0)
    b = _pad(b, b'TRIS'); tri_at = len(b)
    b += struct.pack(f'<{len(tris) * 3}H', *[i for t in tris for i in t])
    b = _pad(b, b'INFO'); info_at = len(b)
    info = b'Requiem: The Reclaimed\0'
    b += info
    head = struct.pack('<4s11i', b'MODL', 5, bone_at, max(used) + 1, vert_at, 0, len(verts), tri_at, len(tris) * 3, info_at, len(info), len(bones))
    with open(path, 'wb') as f:
        f.write(head + b[48:])


def write_sca(path, bones, duration, frames):
    """frames: for each, {bone: (move, turn)} in Blender's axes, against the bone's rest pose. `move`
    is in kit units, `turn` in degrees about X, Y and Z through the bone's own point."""
    from mathutils import Euler
    poses = rest(bones); n = len(frames)
    names = b''.join(p[0].encode() + b'\0' for p in poses)
    b = _pad(b'ANIM' + bytes(32), b'NAME'); names_at = len(b)
    b = _pad(b + names, b'LINK'); links_at = len(b)
    b += struct.pack(f'<{len(poses)}i', *[p[1] for p in poses])
    b = _pad(b, b'DATA'); first = len(b)
    b += struct.pack('<7f', 0, 0, 0, 1, 0, 0, 0)
    for i, frame in enumerate(frames):
        b += struct.pack('<fI', duration * i / (n - 1), 0)
        for name, parent, pos, rot, P, Q in poses:
            move, angles = frame.get(name, ((0, 0, 0), (0, 0, 0)))
            q = quat(Euler([math.radians(a) for a in angles]).to_quaternion())
            m = axes([c * SCALE for c in move])
            b += struct.pack('<3f4f', *[pos[k] + m[k] for k in range(3)], *qmul(rot, q))
    head = struct.pack('<4s2if5i', b'ANIM', 5, n, duration, len(poses), names_at, links_at, first, 8 + 28 * len(poses))
    with open(path, 'wb') as f:
        f.write(head + b[36:])


def mesh_rows(me, groups, bones):
    """A triangulated Blender mesh as write_scm wants it. `groups`: vertex index -> bone name."""
    index = {b['name']: i for i, b in enumerate(bones)}
    uv = me.uv_layers.active.data
    me.calc_tangents(uvmap=me.uv_layers.active.name)
    rows, tris, seen = [], [], {}
    for p in me.polygons:
        assert p.loop_total == 3, 'the mesh has to be triangles'
        t = []
        for li in p.loop_indices:
            lp = me.loops[li]; co = me.vertices[lp.vertex_index].co
            n, tan, bi = lp.normal, lp.tangent, lp.bitangent
            u, v = uv[li].uv
            # Where the game's normal map reads: +V runs down the texture, and it wants the direction
            # against U, then the direction against V.
            row = (*axes([c * SCALE for c in co]), *axes(n), *[-c for c in axes(tan)], *axes(bi), u, 1 - v, index[groups[lp.vertex_index]])
            key = tuple(round(c, 4) for c in row)
            if key not in seen:
                seen[key] = len(rows); rows.append(row)
            t.append(seen[key])
        tris.append(t)
    me.free_tangents()
    return rows, tris


# ---------- textures ----------
def _half(a):
    h, w = a.shape[:2]
    if h > 1: a = (a[0::2] + a[1::2]) / 2
    if w > 1: a = (a[:, 0::2] + a[:, 1::2]) / 2
    return a


def write_dds(path, rgba, alpha, kind='colour'):
    """rgba: floats 0..1, top row first. DXT1 without alpha, DXT5 with it, down to 1 x 1."""
    import etcpak
    h, w = rgba.shape[:2]; level = rgba.astype(np.float64); data = b''; mips = 0
    while True:
        lh, lw = level.shape[:2]
        px = (np.clip(level, 0, 1) * 255 + .5).astype(np.uint8)
        if lh < 4 or lw < 4:
            px = np.tile(px, (4 // lh, 4 // lw, 1))
        px = np.ascontiguousarray(px); H, W = px.shape[:2]
        data += (etcpak.compress_bc3 if alpha else etcpak.compress_bc1)(px.tobytes(), W, H); mips += 1
        if lh == lw == 1:
            break
        if kind == 'colour':        # average light, not numbers
            level = np.dstack([_half(level[..., :3] ** 2.2) ** (1 / 2.2), _half(level[..., 3:])])
        else:
            level = _half(level)
    size = max(1, w // 4) * max(1, h // 4) * (16 if alpha else 8)
    head = struct.pack('<4s7I44x', b'DDS ', 124, 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x80000, h, w, size, 0, mips)
    head += struct.pack('<2I4s5I', 32, 4, b'DXT5' if alpha else b'DXT1', 0, 0, 0, 0, 0) + struct.pack('<5I', 0x401008, 0, 0, 0, 0)
    with open(path, 'wb') as f:
        f.write(head + data)


def from_blend(folder):
    """Writes every model in the open .blend file."""
    import bpy
    for arm in [o for o in bpy.data.objects if o.type == 'ARMATURE' and o.name.endswith('_bones')]:
        name = arm.name[:-len('_bones')]
        bones = [dict(name=b.name, parent=b.parent.name if b.parent else None, at=tuple(b.head_local), rot=tuple(b.get('turn', (0, 0, 0)))) for b in arm.data.bones]
        for o in [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(name + '_lod')]:
            groups = {v.index: o.vertex_groups[max(v.groups, key=lambda g: g.weight).group].name for v in o.data.vertices}
            rows, tris = mesh_rows(o.data, groups, bones)
            write_scm(f'{folder}/{o.name}.scm', bones, rows, tris)
            print(f'{o.name}: {len(tris)} triangles, {len(bones)} bones')


if __name__ == '__main__' and '--' in sys.argv:
    from_blend(sys.argv[sys.argv.index('--') + 1])
