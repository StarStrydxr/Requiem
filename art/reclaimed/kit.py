"""The scrapyard kit: the parts The Reclaimed's units are bolted together from.

Every part is made twice from the same call. MODE 'hi' makes it with all its bevels, bolts and ribs.
MODE 'lo' makes the light version the game draws. build.py bakes the first onto the second's textures.

Units: forward is -Y, up is +Z, and +X is the unit's left. export.py turns that into the game's axes.
A part belongs to the bone named last with bone(), and moves with it.
"""
import math
import random

import bpy      # first: bmesh comes with it
import bmesh
from mathutils import Euler, Matrix, Vector

R = math.radians
MATS = {}
MODE = 'hi'
CUR = None       # collection being filled
BONES = []       # dicts: name, parent, at (Vector), rot (degrees)
_bone = None
FINE = (.11, .045)     # the light version leaves out parts smaller than this: longest side, middle side


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def begin(name, mode):
    global MODE, CUR, _bone, FINE
    MODE = mode; FINE = (.11, .045)
    CUR = bpy.data.collections.new(f'{name}_{mode}')
    bpy.context.scene.collection.children.link(CUR)
    BONES.clear()
    BONES.append(dict(name=name, parent=None, at=Vector((0, 0, 0)), rot=(0, 0, 0)))
    _bone = name


def bone(name, parent=None, at=(0, 0, 0), rot=(0, 0, 0), use=True):
    """Adds a bone where it turns, and makes the parts that follow belong to it. `parent` defaults to
    the root. With use=False it's only a marker: a muzzle, an exhaust, an attach point."""
    global _bone
    if not any(b['name'] == name for b in BONES):
        BONES.append(dict(name=name, parent=parent or BONES[0]['name'], at=Vector(at), rot=rot))
    if use:
        _bone = name


def coarse(longest, middle):
    """For something big: the light version leaves out more. Call it first."""
    global FINE
    FINE = (longest, middle)


def root():
    global _bone
    _bone = BONES[0]['name']


def _hex(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (1,)


# base, second, wear colour, how much wear, metal, rough, noise scale, smoothness in the game (0..1)
SPEC = {
    'rust':   ('#5b3421', '#8f5530', '#2b1a12', .50, .25, .88, 5, .06),
    'rustd':  ('#3f271b', '#643a22', '#22160f', .50, .30, .88, 6, .06),
    'steel':  ('#4a4744', '#6a6560', '#6d3a1d', .30, .80, .50, 6, .42),
    'dark':   ('#2b2826', '#3c3835', '#4a2a18', .25, .60, .60, 7, .30),
    'zinc':   ('#8f8d86', '#aaa79e', '#7c4423', .34, .60, .50, 5, .38),
    'yellow': ('#b97d1c', '#cf9a35', '#3f2718', .50, .10, .65, 5, .18),
    'team':   ('#0c8580', '#129a92', '#43301f', .36, .05, .60, 5, .20),
    'bone':   ('#b5a98f', '#c9bfa6', '#5a3821', .44, .05, .75, 5, .12),
    'wood':   ('#6e5233', '#8d6c45', '#3a2a1b', .35, .00, .90, 4, .02),
    'red':    ('#7d2417', '#9c3321', '#35180f', .42, .10, .65, 5, .18),
    'uef':    ('#4a6078', '#587089', '#6b3f22', .28, .30, .50, 5, .30),
    'cybran': ('#1c1817', '#2a2423', '#5a2c18', .22, .40, .45, 5, .34),
    'aeon':   ('#9fb9a6', '#b7ccba', '#5f4a30', .22, .70, .30, 5, .55),
    'sera':   ('#c5b083', '#d8c79f', '#6b4a2a', .22, .80, .30, 5, .55),
    'copper': ('#7c4322', '#a5623a', '#3d5a4a', .30, .70, .45, 6, .40),
    'canvas': ('#a8977a', '#bcab8c', '#6a5238', .30, .00, .95, 4, .00),
}
FLAT = {'rubber': ('#1c1b1a', .9, .02), 'hole': ('#070606', 1, 0), 'rope': ('#b89a68', 1, 0)}
GLOW = {'eye': ('#ff9408', 1.2), 'torch': ('#ffd9a0', 6), 'redline': ('#ff2412', 1.2), 'ember': ('#ff4d0a', 1.4), 'lit': ('#ffb347', 1.2)}


def mat(name):
    """A material with two extra outputs for baking: its colour, and a mask (team, glow, smoothness)."""
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    bsdf = next(n for n in N if n.type == 'BSDF_PRINCIPLED')
    out = next(n for n in N if n.type == 'OUTPUT_MATERIAL')
    alb = N.new('ShaderNodeEmission'); alb.name = 'ALB'
    msk = N.new('ShaderNodeEmission'); msk.name = 'MSK'
    if name in GLOW:
        col, s = GLOW[name]
        bsdf.inputs['Base Color'].default_value = _hex(col)
        bsdf.inputs['Emission Color'].default_value = _hex(col)
        bsdf.inputs['Emission Strength'].default_value = s
        alb.inputs[0].default_value = _hex(col)
        msk.inputs[0].default_value = (0, 1, 0, 1)
    elif name in FLAT:
        col, r, smooth = FLAT[name]
        bsdf.inputs['Base Color'].default_value = _hex(col)
        bsdf.inputs['Roughness'].default_value = r
        alb.inputs[0].default_value = _hex(col)
        msk.inputs[0].default_value = (0, 0, smooth, 1)
    else:
        a, b, w, amt, metal, rough, sc, smooth = SPEC[name]
        tc = N.new('ShaderNodeTexCoord'); info = N.new('ShaderNodeObjectInfo')
        add = N.new('ShaderNodeVectorMath'); add.operation = 'ADD'
        mul = N.new('ShaderNodeVectorMath'); mul.operation = 'SCALE'; mul.inputs['Scale'].default_value = 37
        comb = N.new('ShaderNodeCombineXYZ')
        for i in range(3):
            L.new(info.outputs['Random'], comb.inputs[i])
        L.new(comb.outputs[0], mul.inputs[0]); L.new(tc.outputs['Object'], add.inputs[0]); L.new(mul.outputs[0], add.inputs[1])
        at = N.new('ShaderNodeVectorMath'); at.operation = 'ADD'; at.name = 'AT'; add.name = 'OWN'; L.new(add.outputs[0], at.inputs[0])
        given = N.new('ShaderNodeAttribute'); given.attribute_name = 'grain'; given.name = 'GIVEN'
        vec = at.outputs[0]
        if name in ('wood', 'canvas'):
            mp = N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (6, 1, 6) if name == 'wood' else (2, 2, 2)
            L.new(vec, mp.inputs[0]); vec = mp.outputs[0]

        def noise(scale, rough_):
            n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale
            n.inputs['Detail'].default_value = 8; n.inputs['Roughness'].default_value = rough_
            L.new(vec, n.inputs['Vector']); return n

        def mix(fac, x, y, blend='MIX'):
            q = N.new('ShaderNodeMix'); q.data_type = 'RGBA'; q.blend_type = blend
            for sock, v in ((0, fac), (6, x), (7, y)):
                if isinstance(v, (int, float, tuple)):
                    q.inputs[sock].default_value = v
                else:
                    L.new(v, q.inputs[sock])
            return q.outputs[2]

        def ramp(src, p0, c0, p1, c1):
            r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
            e[0].position, e[0].color, e[1].position, e[1].color = p0, c0, p1, c1
            L.new(src, r.inputs[0]); return r.outputs[0]
        W, K = (1, 1, 1, 1), (0, 0, 0, 1)
        n1, n2 = noise(sc, .68), noise(sc * 2.7, .72)
        t = .66 - .30 * amt
        worn = ramp(n2.outputs[0], t, K, t + .06, W)
        paint = mix(n1.outputs[0], _hex(a), _hex(b))
        bev = N.new('ShaderNodeBevel'); bev.samples = 4; bev.inputs['Radius'].default_value = .024
        geo = N.new('ShaderNodeNewGeometry'); dot = N.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'
        L.new(bev.outputs[0], dot.inputs[0]); L.new(geo.outputs['Normal'], dot.inputs[1])
        edge = N.new('ShaderNodeMath'); edge.operation = 'MULTIPLY'
        L.new(ramp(dot.outputs['Value'], .80, W, .97, K), edge.inputs[0]); L.new(n1.outputs[0], edge.inputs[1])
        ao = N.new('ShaderNodeAmbientOcclusion'); ao.samples = 6; ao.inputs['Distance'].default_value = .18
        dirt = ramp(ao.outputs['AO'], .20, (.18, .13, .09, 1), .85, W)
        colour = mix(worn, paint, _hex(w))
        colour = mix(edge.outputs[0], colour, _hex({'wood': '#a98a5e', 'canvas': '#cbbd9d'}.get(name, '#b9a58c')))
        L.new(mix(1.0, colour, dirt, 'MULTIPLY'), bsdf.inputs['Base Color'])
        bsdf.inputs['Metallic'].default_value = metal; bsdf.inputs['Roughness'].default_value = rough
        bump = N.new('ShaderNodeBump'); bump.inputs['Strength'].default_value = .35; bump.inputs['Distance'].default_value = .02
        L.new(n2.outputs[0], bump.inputs['Height']); L.new(bump.outputs[0], bsdf.inputs['Normal'])
        # For the game. Under team paint the colour is bare primer, which shows where the paint is gone.
        base = mix(worn, _hex('#6a665f'), _hex(w)) if name == 'team' else colour
        L.new(mix(1.0, base, dirt, 'MULTIPLY'), alb.inputs[0])
        team = N.new('ShaderNodeMath'); team.operation = 'SUBTRACT'; team.use_clamp = True
        team.inputs[0].default_value = 1 if name == 'team' else 0
        L.new(worn, team.inputs[1])
        sm = N.new('ShaderNodeMath'); sm.operation = 'MULTIPLY_ADD'
        sm.inputs[1].default_value = .35; sm.inputs[2].default_value = smooth
        L.new(edge.outputs[0], sm.inputs[0])
        cc = N.new('ShaderNodeCombineColor')
        if name == 'team':
            L.new(team.outputs[0], cc.inputs[0])
        L.new(sm.outputs[0], cc.inputs[2]); L.new(cc.outputs[0], msk.inputs[0])
    m['surface'] = bsdf.name
    MATS[name] = m
    return m


def grain(given):
    """Where every material's rust and wear come from: each part's own place, or the mesh's `grain`, for parts that were joined."""
    for m in MATS.values():
        n = m.node_tree.nodes
        if 'AT' in n:
            m.node_tree.links.new(n['GIVEN'].outputs['Vector'] if given else n['OWN'].outputs[0], n['AT'].inputs[0])


def show(output):
    """Which of its outputs every material gives: 'BSDF', 'ALB' or 'MSK'."""
    for m in MATS.values():
        nt = m.node_tree
        out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
        src = nt.nodes[m['surface']] if output == 'BSDF' else nt.nodes[output]
        nt.links.new(src.outputs[0], out.inputs['Surface'])


# ---------- making parts ----------
def _add(bm, material, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0, smooth=False, parent=None, tread=None):
    me = bpy.data.meshes.new('p')
    bm.normal_update(); bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    o = bpy.data.objects.new('p', me)
    CUR.objects.link(o)
    o.data.materials.append(mat(material))
    o.location = loc
    o.rotation_euler = rot if isinstance(rot, Euler) else Euler([R(a) for a in rot])
    o.parent = parent
    o['bone'] = _bone
    if tread is not None:
        o['tread'] = tread
    if MODE == 'hi':
        if bevel:
            b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = 2; b.limit_method = 'ANGLE'
        if smooth:
            e = o.modifiers.new('e', 'EDGE_SPLIT'); e.split_angle = R(38)
    return o


def pivot(loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    """An empty to hang parts from. Only for building: it isn't a bone."""
    o = bpy.data.objects.new('pivot', None)
    CUR.objects.link(o)
    o.location = loc; o.rotation_euler = Euler([R(a) for a in rot]); o.parent = parent
    return o


def _skip(lo, dims):
    """Whether the light version leaves a part out. It's still baked onto what's behind it."""
    if MODE == 'hi':
        return False
    if lo is not None:
        return not lo
    d = sorted(dims)
    return d[2] < FINE[0] or d[1] < FINE[1]


def _prism(a_pts, b_pts):
    bm = bmesh.new()
    a = [bm.verts.new(p) for p in a_pts]; b = [bm.verts.new(p) for p in b_pts]
    n = len(a)
    bm.faces.new(a); bm.faces.new(list(reversed(b)))
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def box(size, loc=(0, 0, 0), m='steel', rot=(0, 0, 0), bevel=.012, parent=None, taper=None, lo=None):
    if _skip(lo, size):
        return pivot(loc, rot, parent)
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        if taper and v.co.z > 0:
            v.co.x *= taper[0]; v.co.y = v.co.y * taper[1] + (taper[2] if len(taper) > 2 else 0)
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return _add(bm, m, loc, rot, bevel, parent=parent)


def wedge(pts, width, loc=(0, 0, 0), m='steel', rot=(0, 0, 0), bevel=.012, parent=None, lo=None):
    """A side profile [(y, z), ...] pulled out across X."""
    if _skip(lo, (1, 1, 1)):
        return None
    return _add(_prism([(-width / 2, y, z) for y, z in pts], [(width / 2, y, z) for y, z in pts]), m, loc, rot, bevel, parent=parent)


def panel(pts, thick, loc=(0, 0, 0), m='zinc', rot=(0, 0, 0), bevel=.006, parent=None, lo=None):
    """A plan shape [(x, y), ...] with a thickness: wings, fins, plates."""
    d = [max(p[k] for p in pts) - min(p[k] for p in pts) for k in (0, 1)]
    if _skip(lo, (d[0], d[1], thick)):
        return pivot(loc, rot, parent)
    return _add(_prism([(x, y, -thick / 2) for x, y in pts], [(x, y, thick / 2) for x, y in pts]), m, loc, rot, bevel, parent=parent)


def cyl(r, d, loc=(0, 0, 0), m='steel', rot=(0, 0, 0), n=20, r2=None, bevel=.008, parent=None, lo=None, lon=None, caps=True):
    big = max(r, r2 or 0)
    if _skip(lo, (2 * big, 2 * big, d)):
        return pivot(loc, rot, parent)
    if MODE == 'lo':
        n = min(n, lon or (5 if big < .05 else 6 if big < .09 else 10 if big < .18 else 12 if big < .30 else 16 if big < 1 else 24))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=d)
    return _add(bm, m, loc, rot, bevel, smooth=n > 4, parent=parent)


def sph(r, loc=(0, 0, 0), m='steel', scale=(1, 1, 1), rot=(0, 0, 0), parent=None, lo=None):
    if _skip(lo, (2 * r,) * 3):
        return None
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20 if MODE == 'hi' else 8, v_segments=12 if MODE == 'hi' else 5, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * scale[0], v.co.y * scale[1], v.co.z * scale[2]))
    return _add(bm, m, loc, rot, smooth=True, parent=parent)


def _along(o, d):
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y')
    return o


def strut(p, q, r=.03, m='steel', n=10, parent=None, lo=None):
    p, q = Vector(p), Vector(q); d = q - p
    if lo is None:
        lo = r >= FINE[1] * .45 and d.length > FINE[0] * 1.1
    if MODE == 'lo' and not lo:
        return None
    return _along(cyl(r, d.length, (p + q) / 2, m, n=n, bevel=0, parent=parent, lo=True, lon=4 if r < .035 else 5, caps=MODE == 'hi' or r > .05), d)


def beam(p, q, w=.08, h=.08, m='wood', parent=None, lo=True):
    p, q = Vector(p), Vector(q); d = q - p
    if MODE == 'lo' and not lo:
        return None
    return _along(box((w, h, d.length), (p + q) / 2, m, bevel=.008, parent=parent, lo=True), d)


def hose(pts, r=.025, m='rubber', parent=None, lo=None):
    if MODE == 'lo' and not (r >= .024 if lo is None else lo):
        return None
    cu = bpy.data.curves.new('h', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r
    cu.bevel_resolution = 3 if MODE == 'hi' else 0; cu.resolution_u = 12 if MODE == 'hi' else 2
    sp = cu.splines.new('BEZIER'); sp.bezier_points.add(len(pts) - 1)
    for bp, p in zip(sp.bezier_points, pts):
        bp.co = p; bp.handle_left_type = bp.handle_right_type = 'AUTO'
    t = bpy.data.objects.new('h', cu); CUR.objects.link(t)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(t)
    bm = bmesh.new(); bm.from_mesh(me)
    return _add(bm, m, smooth=True, parent=parent)


def ring(r, w, d, loc, m='steel', rot=(0, 0, 0), n=28, parent=None, lo=False):
    """A hollow ring: fan ducts, tyres, pipe ends. r outer radius, w wall, d depth."""
    if MODE == 'lo':
        if not lo:
            return None
        n = 16 if r < 1 else 24
    bm = bmesh.new(); vs = []
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        vs.append([bm.verts.new((c * q, s * q, z)) for q, z in ((r, -d / 2), (r, d / 2), (r - w, d / 2), (r - w, -d / 2))])
    for i in range(n):
        A, B = vs[i], vs[(i + 1) % n]
        for k in range(4):
            bm.faces.new((A[k], B[k], B[(k + 1) % 4], A[(k + 1) % 4]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _add(bm, m, loc, rot, .008, smooth=True, parent=parent)


def pipe(r, d, loc, m='steel', rot=(0, 0, 0), parent=None):
    """An open pipe pointing along its local Z: a barrel or a stack. The light one is a plain rod."""
    p = pivot(loc, rot, parent)
    if MODE == 'lo':
        cyl(r, d, (0, 0, 0), m, parent=p, lo=True, lon=10 if r > .2 else 8 if r > .1 else 6 if r > .035 else 5)
    else:
        ring(r, r * .32, d, (0, 0, 0), m, parent=p)
        cyl(r * .7, d * .9, (0, 0, -d * .055), 'hole', bevel=0, parent=p)
    return p


def drum(r, d, loc, m='rust', rot=(0, 0, 0), parent=None):
    p = pivot(loc, rot, parent)
    if MODE == 'lo':
        cyl(r * 1.03, d, (0, 0, 0), m, parent=p, lo=True, lon=10)
        return p
    cyl(r, d, (0, 0, 0), m, parent=p, bevel=.012)
    for z in (-d * .48, -d * .17, d * .17, d * .48):
        ring(r * 1.05, r * .12, d * .045, (0, 0, z), m, parent=p)
    cyl(r * .13, .02, (r * .5, 0, d / 2 + .004), 'dark', parent=p, bevel=0)
    return p


def wheel(r, w, loc, m='rubber', hub='rust', parent=None):
    p = pivot(loc, (0, 90, 0), parent)
    if MODE == 'lo':
        cyl(r * 1.02, w, (0, 0, 0), m, parent=p, lo=True, lon=14)
        return p
    ring(r, r * .38, w, (0, 0, 0), m, parent=p)
    n = 14
    for i in range(n):
        a = 2 * math.pi * i / n
        box((r * .1, r * .2, w * 1.04), (math.cos(a) * r, math.sin(a) * r, 0), m, (0, 0, math.degrees(a)), .004, p)
    cyl(r * .64, w * .7, (0, 0, 0), hub, parent=p)
    for s in (-1, 1):
        cyl(r * .22, .04, (0, 0, s * w * .37), 'steel', parent=p)
        for i in range(5):
            a = 2 * math.pi * i / 5
            cyl(r * .06, .03, (math.cos(a) * r * .42, math.sin(a) * r * .42, s * w * .36), 'dark', n=6, bevel=0, parent=p)
    return p


def track(x, y0, y1, h, w, z=0, wheels=4, side=0):
    """A caterpillar track from y0 (front) to y1. `side` picks its strip of the texture: 0 for the
    unit's left (+X), 1 for its right. The strip scrolls in the game, so it's painted, not baked."""
    r = h / 2; L = (y1 - y0) - h
    if MODE == 'hi':
        cyl(r * .97, w * .96, (x, y0 + r, z + r), 'dark', (0, 90, 0)); cyl(r * .97, w * .96, (x, y1 - r, z + r), 'dark', (0, 90, 0))
        box((w * .96, L, h * .97), (x, (y0 + y1) / 2, z + r), 'dark', bevel=0)
        for i in range(wheels):
            y = y0 + r + (L * i / (wheels - 1) if wheels > 1 else 0)
            big = i in (0, wheels - 1); q = r * (.80 if big else .62); zz = z + r * (1 if big else .72)
            cyl(q, w * .985, (x, y, zz), 'rust', (0, 90, 0))
            for s in (-1, 1):
                ring(q, q * .16, .02, (x + s * w * .5, y, zz), 'steel', (0, 90, 0))
                cyl(r * .22, .03, (x + s * w * .5, y, zz), 'steel', (0, 90, 0), n=8)
        return
    pts = []
    arc = 6
    for i in range(arc + 1):       # round the front, bottom to top
        a = math.pi * i / arc; pts.append((y0 + r - math.sin(a) * r, z + r - math.cos(a) * r))
    for i in range(arc + 1):       # round the back, top to bottom
        a = math.pi * i / arc; pts.append((y1 - r + math.sin(a) * r, z + r + math.cos(a) * r))
    n = len(pts)
    bm = bmesh.new()
    a = [bm.verts.new((x - w * .49, *p)) for p in pts]; b = [bm.verts.new((x + w * .49, *p)) for p in pts]
    bm.faces.new(a); bm.faces.new(list(reversed(b)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _add(bm, 'dark')
    # The belt: its own strip of faces, with the texture running along it.
    bm = bmesh.new(); uv = bm.loops.layers.uv.new('UVMap')
    a = [bm.verts.new((x - w / 2, *p)) for p in pts + pts[:1]]; b = [bm.verts.new((x + w / 2, *p)) for p in pts + pts[:1]]
    s = [0]
    for i in range(n):
        q0, q1 = pts[i], pts[(i + 1) % n]; s.append(s[-1] + math.hypot(q1[0] - q0[0], q1[1] - q0[1]))
    for i in range(n):
        f = bm.faces.new((a[i], b[i], b[i + 1], a[i + 1])); f.smooth = True
        for lp, (k, e) in zip(f.loops, ((i, 0), (i, 1), (i + 1, 1), (i + 1, 0))):
            lp[uv].uv = (s[k], e)      # u in kit units, v across the belt: build.py puts it on the strip
    f0 = bm.faces[:] if hasattr(bm.faces, 'ensure_lookup_table') else list(bm.faces)
    bm.normal_update()
    c = Vector((x, (y0 + y1) / 2, z + r))
    if sum((f.calc_center_median() - c).dot(f.normal) for f in f0) < 0:
        bmesh.ops.reverse_faces(bm, faces=f0)
    _add(bm, 'dark', tread=side, smooth=False)


def disc_teeth(r, d, loc, m='steel', rot=(0, 0, 0), teeth=16, depth=.14, rake=.5, parent=None, lo=None, lot=None):
    if _skip(lo, (2 * r, 2 * r, d)):
        return None
    if MODE == 'lo' and lot:
        teeth = lot
    if MODE == 'lo' and not lot:
        return cyl(r * .96, d, loc, m, rot, parent=parent, lo=True, lon=12)
    prof = []
    for i in range(teeth):
        a = 2 * math.pi * i / teeth; b = 2 * math.pi * (i + rake) / teeth
        prof += [(math.cos(a) * r, math.sin(a) * r), (math.cos(b) * r * (1 - depth), math.sin(b) * r * (1 - depth))]
    o = _add(_prism([(x, y, -d / 2) for x, y in prof], [(x, y, d / 2) for x, y in prof]), m, loc, rot, 0, parent=parent)
    if MODE == 'hi':
        cyl(r * .2, d * 2.4, (0, 0, 0), 'dark', parent=o)
    return o


def dish(r, loc, m='zinc', rot=(0, 0, 0), depth=.35, parent=None):
    seg, rings = (24, 6) if MODE == 'hi' else (12, 3)
    p = pivot(loc, rot, parent)

    def shell(off, flip):
        bm = bmesh.new(); rows = []
        for j in range(1, rings + 1):
            q = r * j / rings
            rows.append([bm.verts.new((q * math.cos(2 * math.pi * i / seg), q * math.sin(2 * math.pi * i / seg), depth * r * (j / rings) ** 2 + (off if j < rings else 0))) for i in range(seg)])
        c = bm.verts.new((0, 0, off))
        for i in range(seg):
            fs = [(c, rows[0][i], rows[0][(i + 1) % seg])] + [(rows[j][i], rows[j + 1][i], rows[j + 1][(i + 1) % seg], rows[j][(i + 1) % seg]) for j in range(rings - 1)]
            for f in fs:
                bm.faces.new(tuple(reversed(f)) if flip else f)
        _add(bm, m, smooth=True, parent=p)
    shell(0, False); shell(-.022, True)
    strut((0, 0, 0), (0, 0, r * .8), .014, 'dark', parent=p, lo=True)
    if MODE == 'hi':
        sph(r * .1, (0, 0, r * .8), 'eye', parent=p)
    else:
        box((r * .17,) * 3, (0, 0, r * .8), 'eye', parent=p, lo=True)
    return p


def corrugated(w, h, loc, m='zinc', rot=(0, 0, 0), waves=7, amp=.018, parent=None, lo=True):
    """A corrugated sheet, w across, ribs running along h."""
    if MODE == 'lo':
        return box((w, h, .03), loc, m, rot, parent=parent, lo=lo)
    bm = bmesh.new(); n = waves * 6; a, b = [], []
    for i in range(n + 1):
        x = -w / 2 + w * i / n; z = math.sin(i / n * waves * 2 * math.pi) * amp
        a.append(bm.verts.new((x, -h / 2, z))); b.append(bm.verts.new((x, h / 2, z)))
    for i in range(n):
        bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    o = _add(bm, m, loc, rot, smooth=True, parent=parent)
    s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .014
    return o


def plate(w, h, loc, m='zinc', rot=(0, 0, 0), t=.025, parent=None, lo=None):
    """A riveted plate. Lying flat on something it only needs baking, so give lo=False."""
    o = box((w, h, t), loc, m, rot, .006, parent, lo=lo)
    if MODE == 'hi':
        for sx in (-1, 1):
            for sy in (-1, 1):
                sph(.017, (sx * (w / 2 - .04), sy * (h / 2 - .04), t / 2), 'steel', parent=o)
    return o


def stripes(w, h, loc, rot=(0, 0, 0), n=5, parent=None, lo=None):
    """A hazard-striped board."""
    p = box((w, h, .02), loc, 'yellow', rot, .004, parent, lo=lo)
    if MODE == 'hi':
        s = w / n
        for i in range(n):
            x = -w / 2 + s * (i + .5)
            panel([(x - s * .25 - h * .2, -h / 2), (x + s * .1 - h * .2, -h / 2), (x + s * .1 + h * .2, h / 2), (x - s * .25 + h * .2, h / 2)], .006, (0, 0, .012), 'dark', bevel=0, parent=p)
    return p


def duct(r, loc, rot=(0, 0, 0), m='rust', d=.16, parent=None):
    """The ring a fan turns in, and the arm that holds the fan."""
    p = pivot(loc, rot, parent)
    ring(r, r * .1, d, (0, 0, 0), m, parent=p, lo=True)
    box((r * 1.9, .05, .04), (0, 0, -d * .45), 'dark', (0, 0, 20), 0, p, lo=True)
    return p


def blades(r, loc, rot=(0, 0, 0), n=5, d=.16, parent=None):
    """The part of a fan that turns, about local Z."""
    p = pivot(loc, rot, parent)
    cyl(r * .2, d * .9, (0, 0, 0), 'steel', parent=p, lo=True, lon=6)
    for i in range(n):
        q = pivot((0, 0, 0), (0, 0, 360 * i / n), p)
        box((r * .72, r * .24, .016), (r * .5, 0, 0), 'zinc', (28, 0, 0), .003, q, lo=True)
    return p


def eye(r, loc, rot=(90, 0, 0), parent=None):
    """The one amber lamp every unit sees with. It looks along local +Z."""
    p = pivot(loc, rot, parent)
    if MODE == 'lo':
        cyl(r * 1.35, r * .9, (0, 0, 0), 'steel', parent=p, lo=True, lon=10)
        return p
    ring(r * 1.35, r * .4, r * .9, (0, 0, 0), 'steel', parent=p)
    sph(r * .95, (0, 0, r * .05), 'eye', (1, 1, .55), parent=p)
    return p


def cube_scrap(s, loc, parent=None):
    """A crushed bale of scrap."""
    rng = random.Random(repr(loc))      # its own, so that both versions come out the same
    p = pivot(loc, (rng.uniform(-6, 6), rng.uniform(-6, 6), rng.uniform(0, 90)), parent)
    box((s, s, s), (0, 0, 0), 'rustd', bevel=.02, parent=p, lo=True)
    for i in range(12):
        ax = rng.randrange(3); sg = rng.choice((-1, 1)); l = [rng.uniform(-.36, .36) * s for _ in range(3)]; l[ax] = sg * s * .5
        sz = [rng.uniform(.2, .5) * s for _ in range(3)]; sz[ax] = .05 * s
        mm = rng.choice(('rust', 'steel', 'zinc', 'yellow', 'uef', 'rust')); rr = [rng.uniform(-8, 8) for _ in range(3)]
        if MODE == 'hi':
            box(sz, l, mm, rr, .004, p)
    return p


def junk(n, area, loc, s=.12, parent=None, height=.10):
    """A load of loose scrap. The light version is one lumpy sheet with the scrap baked on."""
    if MODE == 'lo':
        nx, ny = 3, 4
        bm = bmesh.new()
        g = [[bm.verts.new((loc[0] + area[0] * (i / nx - .5) * 1.04, loc[1] + area[1] * (j / ny - .5) * 1.04,
                            loc[2] + height * (.45 + .75 * (0 < i < nx and 0 < j < ny) * (.6 + .4 * ((i * 7 + j * 5) % 3) / 2)))) for j in range(ny + 1)] for i in range(nx + 1)]
        for i in range(nx):
            for j in range(ny):
                bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
        return _add(bm, 'rustd', parent=parent)
    rng = random.Random(repr(loc))
    box((area[0], area[1], height * .5), (loc[0], loc[1], loc[2]), 'rustd', parent=parent)
    for i in range(n):
        x, y = rng.uniform(-area[0], area[0]) / 2, rng.uniform(-area[1], area[1]) / 2
        k = rng.random(); rot = [rng.uniform(0, 180) for _ in range(3)]
        l = (loc[0] + x, loc[1] + y, loc[2] + rng.uniform(0, s * .9))
        m = rng.choice(('rust', 'steel', 'rustd', 'zinc', 'rust', 'yellow', 'dark'))
        if k < .45: box((s * rng.uniform(.6, 1.6), s * rng.uniform(.5, 1.2), s * rng.uniform(.1, .6)), l, m, rot, .005, parent)
        elif k < .75: cyl(s * rng.uniform(.12, .35), s * rng.uniform(.8, 2), l, m, rot, 10, parent=parent)
        else: disc_teeth(s * rng.uniform(.5, .8), s * .15, l, m, rot, 10, .2, .5, parent)


# ---------- bigger parts, mostly for buildings ----------
def tyre(r, w, loc, rot=(0, 0, 0), parent=None):
    """A tyre lying flat. The light one is a plain drum with the hole baked on."""
    p = pivot(loc, rot, parent)
    if MODE == 'lo':
        cyl(r * 1.02, w, (0, 0, 0), 'rubber', parent=p, lo=True, lon=12)
        return p
    ring(r, r * .42, w, (0, 0, 0), 'rubber', parent=p, n=24); cyl(r * .6, w * .5, (0, 0, 0), 'hole', parent=p, bevel=0)
    for i in range(18):
        a = 2 * math.pi * i / 18
        box((r * .08, r * .16, w * 1.03), (math.cos(a) * r, math.sin(a) * r, 0), 'rubber', (0, 0, math.degrees(a)), .003, p)
    return p


def lattice(at, h, w0, w1=None, m='rust', m2='rustd', segs=4, r=.05, parent=None):
    """A square lattice mast standing up from a point."""
    w1 = w0 if w1 is None else w1; p = pivot(at, (0, 0, 0), parent); c = ((-1, -1), (1, -1), (1, 1), (-1, 1))

    def corner(k, i):
        w = (w0 + (w1 - w0) * i / segs) / 2
        return (c[k % 4][0] * w, c[k % 4][1] * w, h * i / segs)
    for k in range(4):
        strut(corner(k, 0), corner(k, segs), r, m, parent=p, lo=True)
        for i in range(segs):
            strut(corner(k + i % 2, i), corner(k + 1 - i % 2, i + 1), r * .6, m2, 6, p, lo=True)
            if MODE == 'hi':
                strut(corner(k + 1 - i % 2, i), corner(k + i % 2, i + 1), r * .4, m, 6, p)
    return p


def jib(p, q, w=.5, m='yellow', m2='rust', segs=8, r=.05, parent=None):
    """A lattice beam between two points, triangular in section."""
    p, q = Vector(p), Vector(q); d = (q - p).normalized(); side = d.cross(Vector((0, 0, 1))).normalized() * (w / 2); up = side.cross(d).normalized() * w * .8

    def row(t):
        c = p.lerp(q, t)
        return c - side, c + side, c + up
    for i in range(3):
        strut(row(0)[i], row(1)[i], r, m, parent=parent, lo=True)
    n = segs if MODE == 'hi' else max(2, segs // 2)
    for i in range(n):
        a, b = row(i / n), row((i + 1) / n)
        strut(a[0], b[2], r * .5, m2, 6, parent, lo=True); strut(a[1], b[2], r * .5, m2, 6, parent, lo=True); strut(a[i % 2], b[1 - i % 2], r * .5, m2, 6, parent, lo=True)


def chain(p, q, r=.035, m='dark', parent=None):
    p, q = Vector(p), Vector(q)
    if MODE == 'lo':
        return strut(p, q, r * 1.3, m, 4, parent, lo=True)
    n = max(2, int((q - p).length / (r * 2.6)))
    for i in range(n):
        o = ring(r, r * .35, r * .8, p.lerp(q, (i + .5) / n), m, n=8, parent=parent)
        o.rotation_euler = Euler((R(90), 0, R(90 * (i % 2)))); o.scale = (1, 1.5, 1)


def hook(at, s=.2, parent=None):
    p = pivot(at, (0, 0, 0), parent); cyl(s * .55, s * .7, (0, 0, 0), 'yellow', (0, 90, 0), parent=p, lo=True, lon=8)
    if MODE == 'lo':
        return box((s * .3, s * 1.1, s * 1.3), (0, s * .35, -s * 1.1), 'steel', parent=p, lo=True)
    hose([(0, 0, -s * .3), (0, 0, -s * 1.1), (0, s * .5, -s * 1.7), (0, s * .95, -s * 1.1)], s * .16, 'steel', p)


def deck(w, d, z, nx, ny, mats=('steel', 'rustd', 'zinc', 'rust', 'dark'), t=.09, gap=.05, parent=None):
    """A floor of odd plates."""
    if MODE == 'lo':
        return box((w, d, t), (0, 0, z), 'steel', parent=parent, lo=True)
    g = random.Random(repr((w, d, nx)))
    for i in range(nx):
        for j in range(ny):
            box((w / nx - gap, d / ny - gap, t), (-w / 2 + w / nx * (i + .5), -d / 2 + d / ny * (j + .5), z + g.uniform(-.02, .02)), g.choice(mats), (g.uniform(-.6, .6), g.uniform(-.6, .6), g.uniform(-.8, .8)), .015, parent)


def planks(w, d, z, n, along='x', m='wood', t=.09, parent=None):
    if MODE == 'lo':
        return box((w, d, t), (0, 0, z), m, parent=parent, lo=True)
    g = random.Random(repr((w, d, n)))
    for i in range(n):
        k = g.uniform(-.10, .10); a = -.5 + (i + .5) / n
        if along == 'x':
            box((w + k, d / n - .03, t), (k / 2, a * d, z + g.uniform(-.012, .012)), m, (0, 0, g.uniform(-.5, .5)), .008, parent)
        else:
            box((w / n - .03, d + k, t), (a * w, k / 2, z + g.uniform(-.012, .012)), m, (0, 0, g.uniform(-.5, .5)), .008, parent)


def heap(area, h, at, n, s=.3, bales=4, parent=None):
    """A pile of scrap: a lumpy mound with things lying on it, and a few bales."""
    g = random.Random(repr(at)); seg, rows = 11, 4; bm = bmesh.new(); off = 0 if MODE == 'hi' else .06
    lump = [[g.uniform(.82, 1.12) for _ in range(seg)] for _ in range(rows + 1)]

    def point(j, i):
        q = j / rows; a = 2 * math.pi * i / seg; k = lump[j][i % seg]
        return Vector((math.cos(a) * area[0] * q * k, math.sin(a) * area[1] * q * k, h * (1 - q ** 1.5) * lump[j][(i + 3) % seg])) * 1 + Vector((0, 0, off if j < rows else -.02))
    top = bm.verts.new((0, 0, h * 1.02 + off)); vs = [[bm.verts.new(point(j, i)) for i in range(seg)] for j in range(1, rows + 1)]
    for i in range(seg):
        bm.faces.new((top, vs[0][i], vs[0][(i + 1) % seg]))
        for j in range(rows - 1):
            bm.faces.new((vs[j][i], vs[j + 1][i], vs[j + 1][(i + 1) % seg], vs[j][(i + 1) % seg]))
    p = pivot(at, (0, 0, 0), parent); _add(bm, 'rustd', smooth=MODE == 'lo', parent=p)
    if MODE == 'hi':
        for _ in range(n * 3):
            q = g.random() ** .6 * rows; j = min(rows - 1, int(q)); i = g.randrange(seg); a = point(max(j, 0), i) if j else Vector((0, 0, h)); b = point(j + 1, i + g.randrange(2)); c = a.lerp(b, q - j)
            k = g.random(); m = g.choice(('rust', 'steel', 'rustd', 'zinc', 'rust', 'yellow', 'dark', 'steel')); rot = [g.uniform(-40, 40), g.uniform(-40, 40), g.uniform(0, 360)]; z = s * g.uniform(.6, 1.4)
            if k < .55: box((z * g.uniform(.6, 1.5), z * g.uniform(.4, 1.1), z * .22), c, m, rot, .006, p)
            elif k < .8: cyl(z * .16, z * g.uniform(1, 2), c, m, (rot[0] + 90, rot[1], rot[2]), 10, parent=p)
            else: disc_teeth(z * .5, z * .14, c, m, rot, 12, .2, .5, p)
    for k in range(bales):
        a = g.uniform(0, 6.283); q = g.uniform(.15, .7)
        cube_scrap(s * 1.7, (math.cos(a) * q * area[0], math.sin(a) * q * area[1], h * (1 - q ** 1.5) + s * .3), p)
    return p


def container(size, loc, m='rust', rot=(0, 0, 0), parent=None, door=True):
    """A shipping container, its long side along Y."""
    w, d, h = size; p = pivot(loc, rot, parent)
    if MODE == 'lo':
        box((w * 1.005, d * 1.005, h), (0, 0, h / 2), m, parent=p, lo=True)
        return p
    box((w * .97, d * .985, h * .96), (0, 0, h / 2), m, parent=p, bevel=.01)
    n = int(d / .22)
    for i in range(n):
        y = -d / 2 + d * (i + .5) / n
        for s in (-1, 1): box((.05, d / n * .5, h * .84), (s * w * .485, y, h / 2), m, bevel=.008, parent=p)
    for i in range(int(d / .4)): box((w * .9, .16, .04), (0, -d / 2 + .25 + i * .4, h * .98), m, bevel=.005, parent=p)
    for sx in (-1, 1):
        for sy in (-1, 1): box((.12, .12, h), (sx * (w / 2 - .06), sy * (d / 2 - .06), h / 2), 'dark', parent=p)
        for z in (.06, h - .06): box((.12, d, .12), (sx * (w / 2 - .06), 0, z), 'rustd', parent=p)
    for sy in (-1, 1):
        for z in (.06, h - .06): box((w, .12, .12), (0, sy * (d / 2 - .06), z), 'rustd', parent=p)
    if door:
        box((.03, .03, h * .9), (0, -d / 2 - .01, h / 2), 'dark', parent=p, bevel=0)
        for x in (-.3, -.14, .14, .3): strut((x * w, -d / 2 - .03, .1), (x * w, -d / 2 - .03, h - .1), .022, 'zinc', 8, p)
        for x in (-.22, .22): box((.2 * w, .03, .06), (x * w, -d / 2 - .05, h * .42), 'zinc', parent=p)
    return p


def gauge(r, loc, rot=(90, 0, 0), a=50, parent=None, needle=True, lo=False):
    """A dial. Lying on something, it only needs baking."""
    p = pivot(loc, rot, parent)
    if MODE == 'lo':
        if lo:
            cyl(r, r * .3, (0, 0, 0), 'steel', parent=p, lo=True, lon=10)
        return p
    ring(r, r * .14, r * .3, (0, 0, 0), 'steel', parent=p); cyl(r * .88, r * .12, (0, 0, 0), 'bone', parent=p, bevel=0)
    for i in range(9):
        b = R(-120 + i * 30); box((r * .05, r * .16, .01), (math.sin(b) * r * .7, math.cos(b) * r * .7, r * .07), 'dark', (0, 0, -math.degrees(b)), 0, p)
    if needle:
        q = pivot((0, 0, r * .10), (0, 0, -a), p); box((r * .07, r * .75, .012), (0, r * .28, 0), 'redline', bevel=0, parent=q); cyl(r * .10, .03, (0, 0, 0), 'dark', parent=q, bevel=0)
    return p


def bolts(r, n, at, s=.03, rot=(0, 0, 0), parent=None, m='steel'):
    if MODE == 'hi':
        p = pivot(at, rot, parent)
        for i in range(n):
            a = 2 * math.pi * i / n; sph(s, (math.cos(a) * r, math.sin(a) * r, 0), m, parent=p)


def rag(at, s=.4, m='team', rot=(90, 0, 60), parent=None):
    panel([(0, -.28 * s), (s, -.2 * s), (.78 * s, 0), (1.05 * s, .22 * s), (0, .28 * s)], .012, at, m, rot, 0, parent, lo=True)


def claw(at, s=1, n=4, rot=(0, 0, 0), spread=1, parent=None):
    w = pivot(at, rot, parent); cyl(.10 * s, .12 * s, (0, 0, 0), 'dark', parent=w, lo=True, lon=6)
    for i in range(n):
        q = pivot((0, 0, 0), (0, 0, 360 / n * i), w)
        if MODE == 'lo':
            strut((.04 * s, 0, 0), (.25 * s * spread, 0, -.18 * s), .040 * s, 'steel', 4, q, lo=True); strut((.25 * s * spread, 0, -.18 * s), (.07 * s, 0, -.48 * s), .034 * s, 'steel', 4, q, lo=True)
        else:
            strut((.04 * s, 0, 0), (.25 * s * spread, 0, -.12 * s), .036 * s, 'steel', parent=q); strut((.25 * s * spread, 0, -.12 * s), (.22 * s * spread, 0, -.36 * s), .034 * s, 'steel', parent=q); strut((.22 * s * spread, 0, -.36 * s), (.07 * s, 0, -.48 * s), .024 * s, 'zinc', parent=q)
    return w
