"""Builds The Reclaimed's models from units.py, buildings.py, their tier2 files and ships.py: the .scm meshes and .dds textures the
game loads, and a .blend file of each to open and change.

    pip install bpy numpy etcpak
    python art/reclaimed/build.py                  # all of them, a minute or two each
    python art/reclaimed/build.py RCL0201 --fast   # one, with rough textures

How: every part is made twice (kit.py). The light ones are joined into one mesh and unwrapped, and
the detailed ones are baked onto its textures, one bone's parts at a time, so that a turret doesn't
leave its shadow on the hull.
"""
import math
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import bpy            # first: the others come with it
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

import buildings
import export
import grow
import kit
import ships
import tier2
import tier2_buildings
import units
import walk

REPO = HERE.parents[1]
MOD = REPO / 'mods' / 'requiem'
TREAD = .105            # the bottom of the texture is kept for the two tracks: the game scrolls it
STRIP = 6.4             # kit units of track along the whole width of the texture
PROJECTILES = {**units.PROJECTILES, **tier2.PROJECTILES, **tier2_buildings.PROJECTILES}
MODELS = {**units.UNITS, **tier2.UNITS, **buildings.BUILDINGS, **tier2_buildings.BUILDINGS, **ships.SHIPS, **PROJECTILES}
LINKS = 64              # track links along the same


def make(name, function, mode, lift):
    kit.begin(name, mode)
    function()
    bpy.context.view_layer.update()
    up = Matrix.Translation((0, 0, lift))
    out = []
    for o in kit.CUR.objects:
        if o.type == 'MESH':
            out.append((o, up @ o.matrix_world))
    for o, m in out:
        o.parent = None; o.matrix_world = m
    for o in [o for o in kit.CUR.objects if o.type == 'EMPTY']:
        bpy.data.objects.remove(o)
    bones = [dict(b, at=b['at'] + Vector((0, 0, lift if b['parent'] else 0))) for b in kit.BONES]
    bpy.context.view_layer.update()
    return [o for o, _ in out], bones


def inside(tree, p, d=Vector((.137, .291, .947))):
    """Whether a point is inside a closed part: a ray out of it crosses the surface an odd number of times."""
    n = 0; d = d.normalized(); at = Vector(p)
    for _ in range(40):
        hit = tree.ray_cast(at, d)
        if hit[0] is None:
            break
        n += 1; at = hit[0] + d * 1e-4
    return n % 2 == 1


def join(name, parts, bones):
    """One mesh of the light parts, without the faces buried inside other parts of the same bone."""
    solids = []
    for o in parts:
        bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world)
        closed = all(len(e.link_faces) == 2 for e in bm.edges)
        lo = Vector([min(v.co[k] for v in bm.verts) for k in range(3)]); hi = Vector([max(v.co[k] for v in bm.verts) for k in range(3)])
        solids.append((o['bone'], BVHTree.FromBMesh(bm) if closed else None, lo, hi)); bm.free()
    out = bmesh.new()
    deform = out.verts.layers.deform.verify(); tread = out.faces.layers.int.new('tread'); uv = out.loops.layers.uv.new('UVMap')
    index = {b['name']: i for i, b in enumerate(bones)}
    part = out.faces.layers.int.new('part')     # whose detail a face is baked from. Cloth between two bones moves with both
    glow = out.faces.layers.int.new('glow'); stuff = out.faces.layers.int.new('stuff'); stuffs = sorted({o.data.materials[0].name for o in parts})
    buried = 0
    for k, o in enumerate(parts):
        bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); bm.normal_update()
        old_uv = bm.loops.layers.uv.active
        near = [s for j, s in enumerate(solids) if j != k and s[0] == o['bone'] and s[1]]
        new = {}; owners = o.get('owners')
        for f in bm.faces:
            c = f.calc_center_median()
            if 'tread' not in o:
                spots = [c + f.normal * .006] + [v.co.lerp(c, .12) + f.normal * .006 for v in f.verts]
                if any(all(all(s[2][a] <= p[a] <= s[3][a] for a in range(3)) and inside(s[1], p) for p in spots) for s in near):
                    buried += 1; continue
            vs = []
            for v in f.verts:
                if v not in new:
                    new[v] = out.verts.new(v.co); new[v][deform][index[owners[v.index] if owners else o['bone']]] = 1.0
                vs.append(new[v])
            g = out.faces.new(vs); g.smooth = True
            g[tread] = o['tread'] + 1 if 'tread' in o else 0; g[part] = index[o['bone']]
            g[glow] = 1 if o.data.materials[0].name == 'eye' else 0
            g[stuff] = stuffs.index(o.data.materials[0].name)
            if 'tread' in o:
                for a, b in zip(g.loops, f.loops):
                    a[uv].uv = b[old_uv].uv
        bm.free()
    for e in out.edges:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(42)
    bmesh.ops.triangulate(out, faces=out.faces[:], quad_method='BEAUTY', ngon_method='BEAUTY')
    me = bpy.data.meshes.new(f'{name}_lod0'); out.to_mesh(me); out.free()
    ob = bpy.data.objects.new(f'{name}_lod0', me); bpy.context.scene.collection.objects.link(ob)
    for b in bones:
        ob.vertex_groups.new(name=b['name'])
    return ob, buried


def islands(bm, uv):
    """Groups of faces joined in the texture."""
    seen, out = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        seen.add(f.index); group, todo = [], [f]
        while todo:
            g = todo.pop(); group.append(g)
            for lp in g.loops:
                for other in lp.edge.link_faces:
                    if other.index in seen:
                        continue
                    a = {tuple(round(c, 5) for c in x[uv].uv) for x in lp.edge.verts for x in x.link_loops if x.face is g}
                    b = {tuple(round(c, 5) for c in x[uv].uv) for x in lp.edge.verts for x in x.link_loops if x.face is other}
                    if len(a & b) >= 2:
                        seen.add(other.index); todo.append(other)
        out.append(group)
    return out


def unwrap(ob, size):
    has_tracks = any(a.value for a in ob.data.attributes['tread'].data)
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    keep = {}
    if has_tracks:
        layer = ob.data.uv_layers.active.data
        for p in ob.data.polygons:
            if ob.data.attributes['tread'].data[p.index].value:
                keep.update({li: tuple(layer[li].uv) for li in p.loop_indices})
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0, area_weight=.2, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    # What's seen from above gets the texture. Undersides get little, and the tracks' own strip none.
    bm = bmesh.new(); bm.from_mesh(ob.data); uv = bm.loops.layers.uv.active; tread = bm.faces.layers.int['tread']; glow = bm.faces.layers.int['glow']
    bm.faces.ensure_lookup_table(); bm.faces.index_update()
    for g in islands(bm, uv):
        area = sum(f.calc_area() for f in g); up = sum(f.normal.z * f.calc_area() for f in g) / max(area, 1e-9)
        k = .001 if any(f[tread] for f in g) else .45 if up < -.6 else 1.15 if up > .5 else 1
        tex = sum(abs(sum((a[uv].uv.cross(b[uv].uv)) for a, b in zip(f.loops, list(f.loops)[1:] + [f.loops[0]]))) / 2 for f in g)
        k *= math.sqrt(area / max(tex, 1e-12))      # the same detail everywhere, before that
        c = Vector((0, 0)); n = 0
        for f in g:
            for lp in f.loops:
                c += lp[uv].uv; n += 1
        c /= n
        for f in g:
            for lp in f.loops:
                lp[uv].uv = (lp[uv].uv - c) * k
    bm.to_mesh(ob.data); bm.free()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=3 / size, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')
    if has_tracks:
        layer = ob.data.uv_layers.active.data
        for d in layer:
            d.uv = (d.uv[0], TREAD + d.uv[1] * (1 - TREAD))
        for p in ob.data.polygons:
            side = ob.data.attributes['tread'].data[p.index].value
            if side:
                for li in p.loop_indices:
                    s, across = keep[li]; low = .003 if side == 1 else .053
                    layer[li].uv = (s / STRIP, low + across * .044)
    return has_tracks


def joined(parts, seed):
    """One object of many parts: baking from it takes a tenth of the time. Every part keeps its own grain."""
    graph = bpy.context.evaluated_depsgraph_get(); r = random.Random(seed); copies = []
    for o in parts:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(graph)); n = len(me.vertices)
        if not n:
            continue
        co = np.empty(n * 3, np.float32); me.vertices.foreach_get('co', co); me.attributes.new('grain', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', co + 37 * r.random())
        c = bpy.data.objects.new('copy', me); c.matrix_world = o.matrix_world; bpy.context.scene.collection.objects.link(c); copies.append(c)
    bpy.ops.object.select_all(action='DESELECT')
    for c in copies:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]; bpy.ops.object.join()
    return copies[0]


def bake(ob, detail, bones, size, samples, reach=1):
    """The three textures as arrays, top row first: colour, mask (team, glow, smoothness), normal; and
    which pixels were reached."""
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'; scene.cycles.samples = samples; scene.cycles.use_denoising = False
    scene.render.bake.use_selected_to_active = True; scene.render.bake.margin = 0; scene.render.bake.use_clear = False
    m = bpy.data.materials.new('target'); m.use_nodes = True; node = m.node_tree.nodes.new('ShaderNodeTexImage'); m.node_tree.nodes.active = node
    images = {}
    for ch in ('ALB', 'MSK', 'NRM'):
        im = bpy.data.images.new(f'bake_{ch}', size, size, alpha=True, float_buffer=True, is_data=True)
        im.pixels.foreach_set(np.zeros(size * size * 4, np.float32)); images[ch] = im
    groups = {b['name']: [o for o in detail if o['bone'] == b['name']] for b in bones}
    ob.hide_render = True
    for o in detail:
        o.hide_render = True
    kit.grain(True)
    for k, (name, sources) in enumerate(groups.items()):
        bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table(); tread = bm.faces.layers.int['tread']; part = bm.faces.layers.int['part']
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[part] != k or f[tread]], context='FACES')
        if not bm.faces or not sources:
            bm.free(); continue
        whole = joined(sources, k); whole.hide_render = False
        me = bpy.data.meshes.new('part'); bm.to_mesh(me); bm.free(); me.materials.clear(); me.materials.append(m)
        piece = bpy.data.objects.new('part', me); scene.collection.objects.link(piece)
        bpy.ops.object.select_all(action='DESELECT')
        whole.select_set(True); piece.select_set(True); bpy.context.view_layer.objects.active = piece
        for ch in ('ALB', 'MSK', 'NRM'):
            node.image = images[ch]; kit.show('BSDF' if ch == 'NRM' else ch)
            scene.cycles.samples = samples if ch == 'ALB' else 4      # only the colour has soft shadows in it
            bpy.ops.object.bake(type='NORMAL' if ch == 'NRM' else 'EMIT', cage_extrusion=.05 * reach, max_ray_distance=.16 * reach, use_selected_to_active=True, margin=0, use_clear=False)
        bpy.data.objects.remove(piece); bpy.data.objects.remove(whole)
    kit.show('BSDF'); kit.grain(False)
    got = {}
    for ch, im in images.items():
        a = np.empty(size * size * 4, np.float32); im.pixels.foreach_get(a); got[ch] = a.reshape(size, size, 4)[::-1].astype(np.float64); bpy.data.images.remove(im)
    return got


def patch(got, ob, size):
    """Where no ray found anything, as on a thin rod that's elsewhere on the detailed model, a part gets the usual
    colour of what it's made of. Otherwise its neighbour in the texture would show there."""
    hit = got['ALB'][..., 3] > .5; made_of = np.full((size, size), -1); uv = ob.data.uv_layers.active.data; stuff = ob.data.attributes['stuff'].data; tread = ob.data.attributes['tread'].data
    for p in ob.data.polygons:
        if tread[p.index].value:
            continue
        a = np.array([uv[li].uv for li in p.loop_indices]); a[:, 1] = 1 - a[:, 1]; a *= size
        lo = np.maximum(np.floor(a.min(0)).astype(int), 0); hi = np.minimum(np.ceil(a.max(0)).astype(int), size)
        if (hi <= lo).any():
            continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5); (bx, by), (cx, cy) = a[1] - a[0], a[2] - a[0]; X -= a[0, 0]; Y -= a[0, 1]; d = bx * cy - cx * by
        if abs(d) > 1e-9:
            u, v = (X * cy - cx * Y) / d, (bx * Y - X * by) / d
            made_of[lo[1]:hi[1], lo[0]:hi[0]][(u >= 0) & (v >= 0) & (u + v <= 1)] = stuff[p.index].value
    lost = 0
    for k in np.unique(made_of[(made_of >= 0) & ~hit]):
        there = made_of == k; missed = there & ~hit; lost += missed.sum()
        for ch in ('ALB', 'MSK'):
            got[ch][missed] = np.median(got[ch][there & hit], 0) if (there & hit).any() else (.1, .08, .07, 1)
        got['NRM'][missed] = (.5, .5, 1, 1)
    return lost / max(1, (made_of >= 0).sum())


def spread(a, mask, steps=12):
    """Carries colour outwards from the pixels that have one, so that seams don't show."""
    a = a.copy(); mask = mask.copy()
    for _ in range(steps):
        total = np.zeros_like(a); n = np.zeros(mask.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            total += np.roll(a * mask[..., None], (dy, dx), (0, 1)); n += np.roll(mask.astype(float), (dy, dx), (0, 1))
        new = (n > 0) & ~mask
        a[new] = total[new] / n[new][:, None]; mask |= new
    a[~mask] = a[mask].mean(0) if mask.any() else 0
    return a


def track_strips(size):
    """The two track strips, painted: links with a raised bar and a guide tooth. (colour, height)"""
    h = int(round(size * .05)); x = np.arange(size) / size * LINKS % 1; y = (np.arange(h) + .5) / h
    X, Y = np.meshgrid(x, y)
    bar = np.clip(1 - np.abs(X - .5) / .22, 0, 1) ** .5; gap = np.clip((np.minimum(X, 1 - X)) / .10, 0, 1)
    tooth = np.clip(1 - np.abs(Y - .5) / .10, 0, 1) * np.clip(1 - np.abs(X - .5) / .36, 0, 1)
    height = gap * (.45 + .40 * bar * (np.abs(Y - .5) < .46)) + .25 * tooth
    r = np.random.default_rng(3); link = r.uniform(.8, 1.15, LINKS)[(np.arange(size) * LINKS // size)]
    rust = r.random((h, size)); rust = (rust + np.roll(rust, 1, 1) + np.roll(rust, 1, 0) + np.roll(rust, -1, 1)) / 4
    steel, brown = np.array([.30, .285, .27]), np.array([.36, .22, .14])
    c = steel + (brown - steel) * np.clip((rust - .47) * 6, 0, 1)[..., None]
    c = c * (.30 + .85 * height)[..., None] * link[None, :, None]
    return np.clip(c, 0, 1), height


def textures(got, size, has_tracks):
    """What the game's shader wants, from what was baked.

    It treats all that isn't team colour as metal and nearly doubles its colour, so ours goes in
    darker. Normals: the second channel is the tilt up the texture, and alpha the tilt against U."""
    mask = got['ALB'][..., 3] > .5
    alb = spread(got['ALB'][..., :3], mask); msk = spread(got['MSK'][..., :3], got['MSK'][..., 3] > .5); nrm = spread(got['NRM'][..., :3], got['NRM'][..., 3] > .5)
    srgb = np.where(alb <= .0031308, alb * 12.92, 1.055 * np.clip(alb, 0, None) ** (1 / 2.4) - .055)
    team, glow, smooth = msk[..., 0], msk[..., 1], msk[..., 2]
    dark = np.where(glow > .4, 1.0, .70)[..., None]
    srgb = srgb * dark
    n = nrm * 2 - 1; n[..., :2] *= 1.25; n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    if has_tracks:
        strip, height = track_strips(size); h = strip.shape[0]
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 1.6; dy = np.gradient(height, axis=0) * 1.6
        t = np.dstack([-dx, dy, np.ones_like(dx)]); t /= np.linalg.norm(t, axis=2, keepdims=True)
        top = size - 2 * h
        srgb[top - 3:] = strip[0]; team[top - 3:] = 0; glow[top - 3:] = 0; smooth[top - 3:] = .25
        for i in (1, 2):
            srgb[size - i * h:size - (i - 1) * h] = strip; n[size - i * h:size - (i - 1) * h] = t
    one = np.ones(team.shape)
    colour = np.dstack([srgb, one])
    normal = np.dstack([one * 0, n[..., 1] * .5 + .5, one * 0, .5 - n[..., 0] * .5])
    spec = np.dstack([smooth * .6, smooth, glow, np.clip(team, 0, 1)])
    return colour, normal, spec


def pose(detail, bones, turns):
    """Turns some bones' parts, and what hangs from them, for the icon."""
    at = grow.places(bones, {b: lambda t, turn=turn: ((0, 0, 0), turn) for b, turn in turns.items()})
    for o in detail:
        o.matrix_world = at[o['bone']] @ o.matrix_world
    bpy.context.view_layer.update()


def icon(name, detail, folder):
    """The picture for build menus and tooltips, from the detailed parts."""
    scene = bpy.context.scene; folder.mkdir(parents=True, exist_ok=True)
    for o in bpy.data.objects:
        o.hide_render = o.type == 'MESH' and o not in detail
    lo = Vector([min((o.matrix_world @ Vector(c))[k] for o in detail for c in o.bound_box) for k in range(3)]); hi = Vector([max((o.matrix_world @ Vector(c))[k] for o in detail for c in o.bound_box) for k in range(3)])
    d = Vector((math.sin(.70) * .84, -math.cos(.70) * .84, .54)).normalized()
    cam = bpy.data.objects.new('icon', bpy.data.cameras.new('icon')); scene.collection.objects.link(cam); cam.data.type = 'ORTHO'
    cam.location = (lo + hi) / 2 + d * 20; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); bpy.context.view_layer.update()
    into = cam.matrix_world.inverted(); pts = [into @ (o.matrix_world @ Vector(c)) for o in detail for c in o.bound_box]
    w = max(p.x for p in pts) - min(p.x for p in pts); h = max(p.y for p in pts) - min(p.y for p in pts)
    cam.location += cam.matrix_world.to_3x3() @ Vector(((max(p.x for p in pts) + min(p.x for p in pts)) / 2, (max(p.y for p in pts) + min(p.y for p in pts)) / 2, 0))
    cam.data.ortho_scale = max(w, h) * .98; scene.camera = cam
    for energy, colour, turn in ((5, (1, .9, .78), (48, 8, 62)), (1.6, (.65, .8, 1), (62, 0, -140))):
        l = bpy.data.lights.new('l', 'SUN'); l.energy = energy; l.color = colour; o = bpy.data.objects.new('l', l); scene.collection.objects.link(o); o.rotation_euler = [math.radians(a) for a in turn]
    world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND').inputs[0].default_value = (.5, .47, .42, 1)
    r = scene.render; r.film_transparent = True; r.resolution_x = r.resolution_y = 128; r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'
    scene.cycles.samples = 48; scene.cycles.use_denoising = False; r.filepath = str(folder / f'{name}.png'); bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(r.filepath); a = np.empty(128 * 128 * 4, np.float32); im.pixels.foreach_get(a); a = a.reshape(128, 128, 4)[::-1].astype(np.float64)
    a = a.reshape(64, 2, 64, 2, 4).mean((1, 3)); export.write_dds(folder / f'{name.lower()}_icon.dds', a, True, 'numbers')
    bpy.data.images.remove(im); (folder / f'{name}.png').unlink()
    for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]:
        bpy.data.objects.remove(o)


def far(ob, name, share):
    """A lighter copy for a distance: small loose parts go, and the rest loses detail."""
    me = ob.data.copy(); o = bpy.data.objects.new(f'{name}_lod1', me); bpy.context.scene.collection.objects.link(o)
    for g in ob.vertex_groups:
        o.vertex_groups.new(name=g.name)
    bm = bmesh.new(); bm.from_mesh(me); seen, small = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        group, todo = [], [v]; seen.add(v)
        while todo:
            a = todo.pop(); group.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in seen:
                    seen.add(b); todo.append(b)
        d = sorted(max(a.co[k] for a in group) - min(a.co[k] for a in group) for k in range(3))
        if d[2] < .22 or d[1] < .055:
            small += group
    bmesh.ops.delete(bm, geom=small, context='VERTS'); bm.to_mesh(me); n = len(bm.faces); bm.free()
    if n > share:
        bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = share / n; d.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier='d')
    return o


def grown(ob, name, bones, ways, without):
    """The mesh an upgrade ends as: every part at the end of its way, without the parts that stay folded. And its bones."""
    at = grow.places(bones, ways); o = bpy.data.objects.new(name, ob.data.copy()); bpy.context.scene.collection.objects.link(o)
    for g in ob.vertex_groups:
        o.vertex_groups.new(name=g.name)
    bm = bmesh.new(); bm.from_mesh(o.data); deform = bm.verts.layers.deform.active; names = [g.name for g in ob.vertex_groups]
    for v in bm.verts:
        v.co = at[names[max(v[deform].items(), key=lambda g: g[1])[0]]] @ v.co
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if names[max(v[deform].items(), key=lambda g: g[1])[0]] in without], context='VERTS')
    bm.normal_update(); bm.to_mesh(o.data); bm.free()
    return o, [dict(b, at=at[b['name']] @ b['at']) for b in bones if b['name'] not in without]


def write(name, folder, meshes, bones):
    """Both meshes, and how many triangles they have."""
    folder.mkdir(parents=True, exist_ok=True); counts = []
    for i, o in enumerate(meshes):
        groups = {v.index: o.vertex_groups[max(v.groups, key=lambda g: g.weight).group].name for v in o.data.vertices}
        rows, tris = export.mesh_rows(o.data, groups, bones); counts.append(len(tris))
        export.write_scm(folder / f'{name}_lod{i}.scm', bones, rows, tris)
    return counts


def skeleton(name, bones):
    arm = bpy.data.armatures.new(f'{name}_bones'); o = bpy.data.objects.new(f'{name}_bones', arm); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT')
    for b in bones:
        e = arm.edit_bones.new(b['name']); e.head = b['at']; e.tail = Vector(b['at']) + Vector((0, -.12, 0))
        if b['parent']:
            e.parent = arm.edit_bones[b['parent']]
    bpy.ops.object.mode_set(mode='OBJECT')
    for b in bones:
        arm.bones[b['name']]['turn'] = [float(a) for a in b['rot']]
    o.show_in_front = True
    return o


def build(name, fast=False, out=None, blend=None):
    function, scale, lift, size, *more = MODELS[name]
    more = more[0] if more else {}
    if fast:
        size //= 2
    grows = [g for g in grow.GROW.get(name, ()) if (MOD / 'units' / g[0] / f'{g[0]}_unit.bp').is_file()]      # what has no blueprint isn't wanted yet
    kit.reset()
    detail, bones = make(name, function, 'hi', lift)
    light, same = make(name, function, 'lo', lift)
    assert [b['name'] for b in bones] == [b['name'] for b in same]
    ob, buried = join(name, light, bones)
    for o in light:
        bpy.data.objects.remove(o)
    has_tracks = unwrap(ob, size)
    got = bake(ob, detail, bones, size, 4 if fast else 16 if size <= 1024 else 8, more.get('reach', 1)); lost = patch(got, ob, size)
    colour, normal, spec = textures(got, size, has_tracks)
    out = Path(out or MOD / ('projectiles' if name in PROJECTILES else 'units') / name); out.mkdir(parents=True, exist_ok=True)
    export.write_dds(out / f'{name}_albedo.dds', colour, False)
    if size > 1024:         # the colour is what you see
        normal, spec = (export._half(a) for a in (normal, spec))
    export.write_dds(out / f'{name}_normalsTS.dds', normal, True, 'numbers')
    export.write_dds(out / f'{name}_specTeam.dds', spec, True, 'numbers')
    if name not in PROJECTILES:
        pose(detail, bones, more.get('pose', {}))
        icons = out.parents[1] / 'icons' / 'units'; own = {o: o.matrix_world.copy() for o in detail}
        icon(name, [o for o in detail if o['bone'] not in more.get('without', ())], icons)
        for new, _, without, ways in grows:
            at = grow.places(bones, ways)
            for o in detail:
                o.matrix_world = at[o['bone']] @ own[o]
            bpy.context.view_layer.update(); icon(new, [o for o in detail if o['bone'] not in without], icons)
    for o in detail:
        bpy.data.objects.remove(o)
    if name in PROJECTILES:
        groups = {v.index: name for v in ob.data.vertices}; rows, tris = export.mesh_rows(ob.data, groups, bones)
        export.write_scm(out / f'{name}_lod0.scm', bones, rows, tris)
        print(f'BUILT {name}: {len(tris)} triangles')
        return bones
    lod1 = far(ob, name, more.get('far', 260 if name != 'RCA0107' else 420))
    counts = write(name, out, (ob, lod1), bones)
    for new, _, without, ways in grows:       # its T2 factories, in the same textures
        (near, theirs), (distant, _) = (grown(o, f'{new}_lod{i}', bones, ways, without) for i, o in enumerate((ob, lod1)))
        n = write(new, out.parent / new, (near, distant), theirs); print(f'BUILT {new}: {n[0]} and {n[1]} triangles, {len(theirs)} bones')
        bpy.data.objects.remove(near); bpy.data.objects.remove(distant)
    for motion, (seconds, frames) in {**walk.motions(name, bones), **grow.motions(grows, bones), **grow.rises(name, bones)}.items():
        export.write_sca(out / f'{name}_{motion}.sca', bones, seconds, frames)
    if blend:
        save(name, ob, lod1, bones, out, Path(blend))
    low = min(v.co.z for v in ob.data.vertices); print(f'BUILT {name}: {counts[0]} and {counts[1]} triangles, {len(bones)} bones, {buried} buried faces left out, {lost:.1%} of the texture patched, stands at {low:.3f}')
    return bones


def save(name, ob, lod1, bones, textures_at, folder):
    """The .blend file: both meshes, their bones, and the game's own textures by path."""
    folder.mkdir(parents=True, exist_ok=True)
    arm = skeleton(name, bones)
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    for suffix, sock in (('albedo', 'Base Color'), ('specTeam', None), ('normalsTS', None)):
        im = bpy.data.images.load(str(textures_at / f'{name}_{suffix}.dds')); node = nt.nodes.new('ShaderNodeTexImage'); node.image = im; node.location = (-600, 300 - 320 * len(nt.nodes))
        if sock:
            nt.links.new(node.outputs[0], bsdf.inputs[sock])
        else:
            im.colorspace_settings.name = 'Non-Color'
    bsdf.inputs['Metallic'].default_value = .5; bsdf.inputs['Roughness'].default_value = .6
    for o in (ob, lod1):
        o.data.materials.clear(); o.data.materials.append(m); o.hide_render = False; o.parent = arm
        o.modifiers.new('bones', 'ARMATURE').object = arm
    lod1.hide_set(True); lod1.hide_render = True
    for c in [c for c in bpy.data.collections]:
        bpy.data.collections.remove(c)
    for _ in range(3):
        bpy.data.orphans_purge(do_recursive=True)
    path = folder / f'{name}.blend'
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=True, check_existing=False)
    bpy.ops.file.make_paths_relative(); bpy.ops.wm.save_mainfile(compress=True)
    for extra in folder.glob(f'{name}.blend1'):
        extra.unlink()


if __name__ == '__main__':
    every = [*MODELS]
    names = [a for a in sys.argv[1:] if a in every] or every
    for n in names:
        build(n, '--fast' in sys.argv, blend=HERE / 'blend')
