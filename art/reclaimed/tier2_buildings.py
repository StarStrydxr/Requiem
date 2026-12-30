"""The Reclaimed's T2 buildings, from kit.py's parts. 2.1 kit units are one of the game's. Forward is -Y, up is +Z,
and +X is the unit's left.

Three of them are what a T1 building becomes. What rises or unfolds then has bones of its own, and walk.py says how.
"""
from kit import *
import kit

UP = (-90, 0, 0)        # a marker that points up


def sin(a):
    return math.sin(R(a))


def cos(a):
    return math.cos(R(a))


def hi():
    return kit.MODE == 'hi'


# ---------- a few more parts ----------
def lathe(prof, loc, m, rot=(0, 0, 0), n=32, parent=None, lon=12, low=None):
    """A profile [(r, z), ...] turned round Z: bells, helmets, domes. `low` is a simpler one for the light version."""
    n = n if hi() else lon; prof = prof if hi() else low or prof; bm = bmesh.new(); rows = []
    for r, z in prof: rows.append([bm.verts.new((r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z)) for i in range(n)] if r > 1e-4 else [bm.verts.new((0, 0, z))])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n; f = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]; f = [v for k, v in enumerate(f) if v not in f[:k]]
            if len(f) > 2: bm.faces.new(f)
    return kit._add(bm, m, loc, rot, 0, smooth=True, parent=parent)


def spiral(r, h, loc, mats, turns=1.5, parent=None, rot=(0, 0, 0)):
    """A barber's pole."""
    p = pivot(loc, rot, parent)
    if not hi(): return cyl(r, h, (0, 0, h / 2), mats[0], parent=p, lo=True, lon=10)
    n, rows = 36, 60
    for k, m in enumerate(mats):
        bm = bmesh.new()
        for j in range(rows):
            for i in range(n):
                if int((i / n + j / rows * turns) * len(mats)) % len(mats) != k: continue
                v = [bm.verts.new((r * math.cos(2 * math.pi * a / n), r * math.sin(2 * math.pi * a / n), h * b / rows)) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]; bm.faces.new(v)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); kit._add(bm, m, smooth=True, parent=p)
    return p


def rib(r, drop, t, curl=1.9):
    """A point on an umbrella's rib, t of the way out: (how far from the pole, how high)."""
    return r * t, -drop * t ** curl


def canopy(r, drop, mats, at, tilt, parent):
    """An umbrella's cloth and ribs, open: one patch between each pair of ribs. None leaves a hole. Every rib and
    the middle of every patch is a bone, and walk.py folds them."""
    n = len(mats); turned = Matrix.Translation(at) @ Euler([R(a) for a in tilt]).to_matrix().to_4x4(); rows = 6 if hi() else 4

    def frame(i):
        return turned @ Matrix.Rotation(2 * math.pi * i / n, 4, 'Z')

    def on(i, t):
        x, z = rib(r, drop, t); return frame(i) @ Vector((x, 0, z))
    for i in range(n):
        bone(f'Rib_{i + 1}', parent, at, [math.degrees(a) for a in frame(i).to_euler()])
        hose([on(i, t) for t in (.0, .25, .5, .75, 1.0)] if hi() else [on(i, t) for t in (0, .5, 1)], .035, 'steel', lo=True); sph(.05, on(i, 1.0), 'dark'); sph(.07, on(i, 1.02), 'copper')
    for i, m in enumerate(mats):
        if not m:
            continue
        bone(f'Fold_{i + 1}', parent, at, [math.degrees(a) for a in frame(i + .5).to_euler()]); bone(f'Rib_{i + 1}')
        cols = 6 if hi() else 2; bm = bmesh.new(); grid = []; owners = []
        for off in ((0,) if hi() else (0, -.03)):
            g = []
            for j in range(rows + 1):
                t = .03 + .95 * j / rows; row = []
                for k in range(cols + 1):
                    q = k / cols; v = turned.inverted() @ on(i, t).lerp(on(i + 1, t), q); v.z += -.01 + off - .10 * t * sin(q * 180); v *= 1 - (.09 * t * sin(q * 180) if j == rows else 0)
                    row.append(bm.verts.new(turned @ v)); owners.append((f'Rib_{i + 1}', f'Fold_{i + 1}', f'Rib_{(i + 1) % n + 1}')[k] if not hi() else f'Rib_{i + 1}')
                g.append(row)
            grid.append(g)
        for g, back in zip(grid, (False, True)):
            for j in range(rows):
                for k in range(cols):
                    f = (g[j][k], g[j + 1][k], g[j + 1][k + 1], g[j][k + 1]); bm.faces.new(tuple(reversed(f)) if back else f)
        o = kit._add(bm, m, smooth=True); o['owners'] = owners
        if hi(): d = o.modifiers.new('s', 'SOLIDIFY'); d.thickness = .03; d.offset = -1


def horn(at, tilt, p, k=1, m='yellow', inside='copper'):
    """A ship's foghorn: a throat, a flare and a lip."""
    q = pivot(at, tilt, p)
    cyl(.115 * k, .50 * k, (0, 0, .25 * k), 'dark', parent=q, lon=8); ring(.15 * k, .04, .08, (0, 0, .30 * k), 'copper', parent=q)
    lathe([(.10 * k, .40 * k), (.13 * k, .60 * k), (.18 * k, .84 * k), (.27 * k, 1.06 * k), (.42 * k, 1.24 * k), (.46 * k, 1.27 * k), (.40 * k, 1.23 * k), (.24 * k, 1.04 * k), (.14 * k, .80 * k)], (0, 0, 0), m, parent=q, n=32, lon=8, low=[(.10 * k, .40 * k), (.20 * k, .90 * k), (.48 * k, 1.27 * k), (.12 * k, .78 * k), (0, .78 * k)])
    ring(.46 * k, .05 * k, .05, (0, 0, 1.265 * k), 'rust', parent=q, n=36); cyl(.15 * k, .012, (0, 0, .82 * k), 'hole', parent=q, bevel=0, lo=False); sph(.09 * k, (0, 0, 1.02 * k), inside, parent=q, lo=False)
    return q


def insulator(at, h, r=.13, parent=None, rot=(0, 0, 0), top='copper'):
    p = pivot(at, rot, parent); n = max(2, int(h / .11))
    if not hi(): cyl(r, h, (0, 0, h / 2), 'bone', r2=r * .7, parent=p, lo=True, lon=8)
    else: cyl(r * .5, h, (0, 0, h / 2), 'bone', parent=p); [cyl(r * (1 - .35 * i / n), .055, (0, 0, .05 + i * h / n), 'bone', r2=r * (.72 - .3 * i / n), parent=p, bevel=.004) for i in range(n)]
    sph(r * .5, (0, 0, h + r * .3), top, parent=p, lo=True); return p


def gable(w, d, h, over, at, m, parent=None, rot=(0, 0, 0), m2=None, waves=9):
    """Two corrugated sheets leaning on each other, the ridge along Y."""
    p = pivot(at, rot, parent); s = math.hypot(w / 2 + over, h * (1 + 2 * over / w)); a = math.degrees(math.atan2(h, w / 2))
    for sd in (-1, 1): q = pivot((sd * (w / 2 + over) / 2, 0, h - h * (1 + 2 * over / w) / 2), (0, sd * a, 0), p); corrugated(d, s, (0, 0, .03), m if sd < 0 or not m2 else m2, (0, 0, 90), waves, .03, q)
    box((.16, d + .04, .06), (0, 0, h + .05), 'dark', parent=p, lo=True); return p


def ladder(p, q, w=.34, n=8, m='zinc', parent=None, out=(1, 0, 0)):
    p, q = Vector(p), Vector(q); s = Vector(out).normalized() * (w / 2); strut(p - s, q - s, .024, m, 6, parent, lo=True); strut(p + s, q + s, .024, m, 6, parent, lo=True)
    if hi(): [strut(p.lerp(q, (i + .5) / n) - s, p.lerp(q, (i + .5) / n) + s, .018, m, 6, parent) for i in range(n)]


def vane(at, parent=None, s=1, rot=0):
    """A weathercock."""
    p = pivot(at, (0, 0, rot), parent); strut((0, 0, -.5 * s), (0, 0, .2 * s), .02, 'dark', parent=p, lo=True)
    panel([(-.42 * s, .02 * s), (-.30 * s, .30 * s), (-.44 * s, .46 * s), (-.18 * s, .40 * s), (-.06 * s, .16 * s), (.12 * s, .20 * s), (.20 * s, .46 * s), (.30 * s, .52 * s), (.44 * s, .40 * s), (.32 * s, .36 * s), (.28 * s, .06 * s), (.06 * s, -.10 * s), (-.20 * s, -.08 * s)], .03, (0, 0, .24 * s), 'dark', (90, 0, 0), .004, p, lo=True)


def torpedo(at, rot, m, parent=None, L=1.5, r=.19):
    b = pivot(at, rot, parent); cyl(r, L, (0, 0, 0), m, parent=b, n=20); sph(r, (0, 0, L / 2), m, (1, 1, .9), parent=b); cyl(r * .8, .2, (0, 0, -L / 2 - .08), 'dark', r2=r, parent=b); ring(r * 1.05, .03, .06, (0, 0, L * .22), 'steel', parent=b); cyl(.05, .10, (0, 0, L / 2 + r * .85), 'dark', parent=b)
    [box((.02, r * 1.9, .26), (0, 0, -L / 2 - .04), 'steel', (0, 0, 45 + 90 * i), parent=b, lo=True) for i in range(2)]; return b


def dish(*a, **k):
    """A dish without a lamp in it, because a unit has one eye."""
    p = kit.dish(*a, **k)
    for o in p.children:
        if o.type == 'MESH' and o.data.materials[0].name == 'eye': o.data.materials[0] = mat('copper')
    return p


# ---------- economy ----------
AXLES = (-1.95, -.35, 1.25)     # the Stoker's
DRIVE = 2.1                     # how long the rod is that drives the middle one


def crank(s):
    """Where a side's crank pins are, against their axles."""
    return Vector((0, 0, -.30)) if s > 0 else Vector((0, .30, 0))


def crosshead(y, z):
    """Where the front end of a driving rod is, for a pin at y and z above the axles."""
    return y - math.sqrt(DRIVE ** 2 - z ** 2)


def stoker():
    """T2 power generator: a steam locomotive off its rails, driving two dynamos."""
    [beam((-2.0, y, .16), (1.9, y, .16), .42, .30) for y in (-4.6, -3.5, -2.4, -1.3, -.2, .9, 2.0, 3.1, 4.2)]; [beam((x, -4.9, .40), (x, 4.6, .40), .14, .22, 'rustd') for x in (-.95, .95)]; kit.coarse(.30, .09)
    e = pivot((0, 0, .15))
    # frames, buffers and cylinders
    box((1.5, 9.0, .34), (0, -.2, 1.20), 'dark', parent=e, bevel=.03); box((2.5, .20, .46), (0, -4.75, 1.22), 'red', parent=e, bevel=.02)
    for s in (-1, 1): cyl(.13, .34, (s * .80, -4.98, 1.22), 'dark', (90, 0, 0), parent=e); cyl(.26, .08, (s * .80, -5.16, 1.22), 'steel', (90, 0, 0), parent=e); cyl(.34, 1.15, (s * 1.16, -3.70, 1.0), 'rustd' if s < 0 else 'uef', (90, 0, 0), parent=e, n=24); [cyl(.38, .08, (s * 1.16, y, 1.0), 'steel', (90, 0, 0), parent=e) for y in (-4.28, -3.12)]; box((.12, 1.5, .10), (s * 1.24, -2.35, 1.20), 'steel', parent=e, lo=True); box((.12, .16, .34), (s * 1.24, -1.62, 1.10), 'steel', parent=e, lo=True); [box((.34, 1.0, .42), (s * 1.12, y, .22), ('rustd', 'wood')[(int(y * 2) + s) % 2], (0, 0, s * 4), parent=e) for y in (-4.0, 2.6)]
    # boiler
    b = pivot((0, 0, 2.55), (90, 0, 0), e); cyl(1.02, 5.2, (0, 0, 1.55), 'rust', parent=b, n=40, bevel=.02); cyl(1.08, 1.05, (0, 0, 4.20), 'dark', parent=b, n=40, bevel=.03); [ring(1.075, .06, .10, (0, 0, z), 'steel', parent=b, n=40) for z in (-.6, .75, 2.1, 3.45)]; bolts(1.08, 30, (0, 0, 3.75), .03, parent=b); cyl(.86, .10, (0, 0, 4.76), 'rustd', parent=b, n=36, bevel=.03); sph(.80, (0, 0, 4.76), 'rustd', (1, 1, .22), parent=b); eye(.36, (0, .06, 4.94), (0, 0, 0), b); [box((.10, .50, .05), (x, .0, 4.86), 'steel', (0, 0, 0), parent=b, lo=False) for x in (-.62,)]
    if hi():
        for a, z, m, w in ((62, 1.2, 'team', 1.1), (-50, 1.3, 'aeon', 1.1), (112, 2.75, 'yellow', 1.1), (-96, 2.75, 'team', 1.1), (15, 2.75, 'zinc', .9), (100, -.0, 'cybran', .9), (-20, 0, 'zinc', .9)):
            q = pivot((0, 0, z), (0, 0, a - 90), b); [box((.24, .05, w), (math.sin(R(k * 12)) * 1.035, math.cos(R(k * 12)) * 1.035, 0), m, (0, 0, -k * 12), .008, q) for k in range(-2, 3)]
    lathe([(.36, 0), (.28, .22), (.25, .9), (.34, 1.05), (.46, 1.42), (.48, 1.56), (.38, 1.52), (.24, 1.0)], (0, -4.15, 3.52), 'dark', parent=e); ring(.46, .06, .09, (0, -4.15, 5.06), 'copper', parent=e); lathe([(.46, 0), (.44, .30), (.34, .52), (0, .62)], (0, -1.9, 3.5), 'copper', parent=e); cyl(.26, .44, (0, -2.95, 3.66), 'yellow', parent=e); sph(.26, (0, -2.95, 3.88), 'yellow', (1, 1, .5), parent=e); [cyl(.07, .4, (x, -.35, 3.72), 'copper', parent=e) for x in (-.16, .16)]
    [strut((s * 1.12, -4.4, 2.95), (s * 1.12, .7, 2.95), .03, 'zinc', parent=e, lo=True) for s in (-1, 1)]; hose([(-1.0, -3.6, 1.6), (-1.35, -2.8, 2.0), (-1.25, -1.0, 2.0), (-1.0, .2, 2.2)], .07, 'copper', e); box((2.6, 4.9, .07), (0, -1.3, 1.82), 'rustd', parent=e, bevel=.01)
    # cab, and the tender with a heap of scrap to burn
    c = pivot((0, 1.75, 1.35), parent=e); [box((.10, 1.7, 1.0), (s * 1.18, 0, .55), 'team' if s < 0 else 'uef', parent=c, bevel=.02) for s in (-1, 1)]; [box((.10, .22, 2.4), (s * 1.18, y, 1.2), 'team' if s < 0 else 'rust', parent=c, bevel=.02) for s in (-1, 1) for y in (-.74, .74)]; box((2.2, .10, 1.5), (0, -.80, 1.65), 'rust', parent=c, bevel=.02); [box((.5, .12, .5), (x, -.82, 1.95), 'lit', parent=c, bevel=0, lo=False) for x in (-.72, .72)]; box((1.0, .05, .8), (0, -.60, .85), 'ember', parent=c, bevel=0, lo=False)
    for k in range(5): a = -40 + 20 * k; box((.62, 2.1, .06), (sin(a) * 1.75, -.02, 1.02 + cos(a) * 1.62), 'team', (0, a, 0), .01, c, lo=True)
    box((2.4, 1.9, 1.15), (0, 3.65, 1.85), 'dark', parent=e, bevel=.04); [box((2.5, .10, 1.2), (0, y, 1.85), 'rustd', parent=e, lo=False) for y in (2.9, 3.65, 4.4)]; heap((1.05, .85), .95, (0, 3.65, 2.38), 16, .28, 3, e)
    bone('Smoke', None, (0, -4.15, 5.30), UP, use=False); bone('Steam', None, (0, -2.95, 4.20), UP, use=False)
    # Driving wheels, and the rods that turn them. The cranks on the right are a quarter turn ahead, as they should be.
    for k, y in enumerate(AXLES):
        bone(f'Axle_{k + 1}', None, (0, y, 1.17)); cyl(.12, 1.8, (0, y, 1.02), 'dark', (0, 90, 0), parent=e, lo=False)
        for s in (-1, 1):
            w = pivot((s * .98, y, 1.02), (0, 90, 0), e); pin = crank(s)
            if hi(): ring(.88, .15, .20, (0, 0, 0), 'steel', parent=w, n=36); cyl(.76, .06, (0, 0, 0), 'hole', parent=w, bevel=0); cyl(.20, .30, (0, 0, 0), 'dark', parent=w); [box((.62, .08, .14), (cos(36 * i) * .42, sin(36 * i) * .42, 0), 'red', (0, 0, 36 * i), parent=w) for i in range(10)]
            else: cyl(.89, .20, (0, 0, 0), 'steel', parent=w, lo=True, lon=14)
            q = pivot((s * .98, y, 1.02), (0, 0, 0), e); box((.14, .46, .40), (0, -pin.y * 1.6, -pin.z * 1.6), 'rustd', parent=q, lo=False); cyl(.10, .34, (s * .22, pin.y, pin.z), 'dark', (0, 90, 0), parent=q, lo=True, lon=6)
    for s, side in ((1, 'Left'), (-1, 'Right')):
        pin = crank(s) + Vector((s * 1.20, 0, 1.02)); mid = pin + Vector((0, AXLES[1], 0)); cross = Vector((s * 1.28, crosshead(mid.y, mid.z - 1.02), 1.02))
        bone(f'Rod_{side}', None, mid + Vector((0, 0, .15))); beam(pin + Vector((0, AXLES[0] - .16, 0)), pin + Vector((0, AXLES[2] + .16, 0)), .08, .16, 'zinc', e)
        bone(f'Drive_{side}', None, Vector((s * 1.28, mid.y, mid.z + .15))); beam((s * 1.28, mid.y, mid.z), cross, .07, .14, 'steel', e); cyl(.13, .10, (s * 1.28, mid.y, mid.z), 'copper', (0, 90, 0), parent=e)
        bone(f'Piston_{side}', None, cross + Vector((0, 0, .15))); box((.16, .26, .22), cross, 'copper', parent=e, bevel=.02); strut(cross, cross + Vector((-s * .06, -1.05, 0)), .05, 'zinc', parent=e, lo=True)
    root()
    # two dynamos, on belts off the left-hand wheels
    for y, rr, m, L in ((-1.95, .72, 'copper', 1.5), (1.25, .60, 'copper', 1.3)):
        d = pivot((3.35, y, 1.0)); box((1.9, 1.5, .30), (0, 0, -.82), 'dark', parent=d, bevel=.03); cyl(rr, L, (0, 0, 0), 'steel', (0, 90, 0), parent=d, n=28); [ring(rr * 1.06, .07, .10, (-L / 2 + .16 + i * .17, 0, 0), m, (0, 90, 0), parent=d) for i in range(int(L / .17) - 1)]; cyl(rr * .5, L + .5, (0, 0, 0), 'dark', (0, 90, 0), parent=d); box((1.2, .9, .3), (0, 0, -.56), 'rustd', parent=d); bone(f'Pulley_{1 if y < 0 else 2}', None, (2.2, y, 1.0)); cyl(.46, .30, (-1.15, 0, 0), 'rustd', (0, 90, 0), parent=d); [box((.03, .80, .10), (-1.31, 0, 0), 'yellow', (60 * i, 0, 0), parent=d, lo=False) for i in range(3)]; root()
        [strut((1.5, y + a, 1.17 + b), (2.35, y + a * .55, 1.0 + b * .55), .03, 'rubber', parent=None, lo=True) for a, b in ((0, .8), (0, -.8))]; box((.98, .26, .04), (1.86, y, 1.78), 'rubber', (0, 13, 0), 0, lo=True); box((.98, .26, .04), (1.86, y, .45), 'rubber', (0, -14, 0), 0, lo=True); cyl(.12, 1.2, (1.6, y, 1.15), 'steel', (0, 90, 0))
    # switchgear, and a roof over it
    box((1.5, 1.3, 1.3), (3.45, -.35, .75), 'zinc', bevel=.03); plate(.8, .6, (4.21, -.35, .9), 'sera', (90, 0, 90), .04, lo=False); gauge(.24, (3.1, -1.02, 1.0), a=60); gauge(.24, (3.7, -1.02, 1.0), a=-20); [insulator((3.0 + .45 * i, -.35, 1.4), .75, .17) for i in range(3)]; hose([(3.0, -.35, 2.2), (3.1, .5, 2.0), (3.35, 1.25, 1.65)], .035); hose([(3.9, -.35, 2.2), (3.7, -1.2, 2.1), (3.4, -1.95, 1.75)], .035)
    corrugated(2.7, 2.2, (3.35, 2.0, 2.75), 'team', (-7, 5, 3), 11, .05); [strut((x, y, .2), (x, y, 2.75), .055, 'wood') for x, y in ((2.3, 1.1), (4.5, 1.1), (2.3, 2.9), (4.5, 2.9))]; drum(.34, .95, (4.3, 2.7, .5), 'yellow'); drum(.34, .95, (3.5, 2.95, .5), 'rust'); [tyre(.5, .26, (4.35, -3.4, .15 + i * .25), (0, 0, 40 * i)) for i in range(3)]
    heap((.95, .9), .75, (-2.9, 3.6, 0), 18, .3, 3); hose([(-1.2, 1.6, 1.3), (-2.0, 1.2, .5), (-2.8, .4, .2), (-3.2, -.8, .3)], .09, 'rubber'); q = pivot((-3.1, -1.6, 0)); cyl(.62, 1.9, (0, 0, 1.0), 'zinc', parent=q, n=28); [ring(.66, .05, .10, (0, 0, z), 'rustd', parent=q) for z in (.3, 1.0, 1.7)]; sph(.62, (0, 0, 1.95), 'zinc', (1, 1, .35), parent=q); hose([(0, 0, 2.1), (.6, .2, 2.7), (1.6, .5, 2.6), (2.2, .3, 2.7)], .10, 'zinc', q)


def head(y, face, m, b, one=False):
    """A pump's horse head. `face` is -1 for one that looks forward."""
    prof = [(0, .46)] + [(-.66 * cos(a), .10 + .78 * sin(a)) for a in range(38, -64, -12 if hi() else -25)] + [(0, -.42)]
    if face > 0: prof = [(-p, z) for p, z in reversed(prof)]
    wedge(prof, .30, (0, y, 0), m, bevel=.02, parent=b)
    if one: eye(.15, (0, y - .54, .36), (62, 0, 0), b)
    else: plate(.26, .3, (0, y + face * .52, .40), 'steel', (-55 if face > 0 else 55, 0, 0), .03, b, lo=False)


ROCK = 11       # degrees the Wildcat's beam goes each way. It rests with its front up


def wildcat():
    """T2 mass extractor: the Nodder grown up. A head at each end of the beam, two wells, and a derrick."""
    bone('Frame', None, (0, 0, 0))
    for x in (-.72, .72): beam((x, -2.0, .12), (x, 2.0, .12), .26, .24)
    [beam((-1.3, y, .30), (1.3, y, .30), .24, .14) for y in (-1.7, -.95, 0, .95, 1.7)]; box((1.7, 2.1, .08), (0, 0, .41), 'steel', lo=True)
    for s, m in ((-1, 'rust'), (1, 'steel')): y = s * 2.12; cyl(.19, .5, (0, y, .55), m); ring(.29, .10, .11, (0, y, .84), 'steel'); cyl(.40, .14, (0, y, .28), 'dark'); bolts(.31, 8, (0, y, .37), .035); ring(.19, .035, .035, (.52, y, .58), 'redline', (0, 90, 0)); cyl(.10, .4, (.28, y, .58), 'steel', (0, 90, 0))
    for y, m in ((-.66, 'copper'), (.66, 'uef')): cyl(.24, 1.25, (0, y, 1.06), m); [ring(.28, .05, .08, (0, y, z), 'steel') for z in (.55, 1.05, 1.62)]
    # the derrick
    bone('Derrick', None, (0, 0, .4)); lattice((0, 0, .40), 4.9, 1.72, .52, 'yellow', 'rust', 6 if hi() else 5, .065); box((.80, .80, .10), (0, 0, 5.34), 'dark', bevel=.02); [strut((s * .40, -.4, 5.4), (s * .40, .4, 5.4), .03, 'steel') for s in (-1, 1)]; cyl(.28, .14, (0, 0, 5.56), 'rust', (0, 90, 0)); [wedge([(-.24, 0), (.24, 0), (.08, .34), (-.08, .34)], .06, (s * .14, 0, 5.36), 'steel') for s in (-1, 1)]; strut((.3, .3, 5.3), (.3, .3, 6.2), .022, 'dark', lo=True, n=4); rag((.3, .3, 6.05), .55, rot=(90, 0, 20))
    q = pivot((0, 0, 3.55)); box((1.34, .05, .55), (0, -.50, .10), 'team', (6, 0, 0), .01, q); box((.05, 1.0, .46), (-.50, 0, .16), 'uef', (0, 6, 0), .01, q); plate(.5, .4, (.50, .0, .15), 'cybran', (90, 0, 90), .03, q, lo=False)
    [strut((0, y, 5.70), (0, y * .3, 3.85), .022, 'dark', lo=True, n=4) for y in (-.24, .24)]; hook((0, 0, 3.72), .22); [box((.12, .30, .30), (s * .62, 0, 2.60), 'rustd') for s in (-1, 1)]; [strut((s * .62, -.62, 2.5), (s * .62, .62, 2.5), .05, 'yellow') for s in (-1, 1)]
    # the beam and its two heads
    bone('Beam', 'Derrick', (0, 0, 2.62)); t = pivot((0, 0, 2.62), (-ROCK, 0, 0)); box((.24, 3.1, .32), (0, 0, .10), 'rust', parent=t, bevel=.02); [box((.30, 3.0, .06), (0, 0, z), 'rustd', parent=t, lo=False) for z in (-.06, .26)]; [plate(.6, .26, (s * .14, .55, .10), 'team', (0, s * 90, 0), .03, t, lo=False) for s in (-1, 1)]; head(-1.45, -1, 'yellow', t, True); cyl(.14, .9, (0, 0, 0), 'dark', (0, 90, 0), parent=t)
    bone('Head_Back', 'Beam', Vector((0, 0, 2.62)) + Euler((R(-ROCK), 0, 0)).to_matrix() @ Vector((0, 1.45, .28))); head(1.45, 1, 'bone', t)
    # what hangs from them, and the two pistons that push
    for s, name in ((-1, 'Front'), (1, 'Back')):
        dz = -s * 2.1 * sin(ROCK)
        bone(f'String_{name}', 'Derrick', (0, s * 2.12, 2.0 + dz)); [strut((x, s * 2.10, 2.60 + dz), (x * .5, s * 2.12, 1.42 + dz), .022, 'dark', lo=True, n=4) for x in (-.09, .09)]; cyl(.055, 1.2, (0, s * 2.12, .82 + dz), 'zinc', lo=True); box((.30, .12, .08), (0, s * 2.12, 1.40 + dz), 'steel', lo=True)
        bone(f'Piston_{name}', 'Derrick', (0, s * .66, 2.0 - s * .66 * sin(ROCK))); cyl(.09, 1.15, (0, s * .66, 1.98 - s * .66 * sin(ROCK)), 'zinc', lo=True)
    # tank, engine and pipes
    bone('Works', None, (0, 0, 0)); q = pivot((1.42, -.62, 0)); cyl(.46, 1.5, (0, 0, 1.05), 'team', parent=q, n=26); sph(.46, (0, 0, 1.80), 'team', (1, 1, .4), parent=q); [ring(.49, .05, .08, (0, 0, z), 'rustd', parent=q) for z in (.5, 1.1, 1.65)]; gauge(.18, (0, -.48, 1.3), a=40, parent=q); [strut((cos(a) * .4, sin(a) * .4, 0), (cos(a) * .4, sin(a) * .4, .4), .05, 'dark', parent=q) for a in (45, 135, 225, 315)]
    q = pivot((1.42, .62, 0)); cyl(.38, 1.0, (0, 0, .75), 'rust', parent=q, n=24); sph(.38, (0, 0, 1.25), 'rust', (1, 1, .4), parent=q); ring(.41, .05, .08, (0, 0, .75), 'steel', parent=q)
    hose([(.44, -2.12, .58), (1.1, -2.0, .55), (1.42, -1.6, .55), (1.42, -1.0, .6)], .085, 'zinc'); hose([(.44, 2.12, .58), (1.1, 2.0, .5), (1.42, 1.5, .5), (1.42, 1.0, .55)], .085, 'zinc')
    box((.60, 1.0, .62), (-1.38, .35, .66), 'dark', bevel=.04); [box((.64, .04, .5), (-1.38, -.06 + i * .13, .68), 'steel', bevel=0, lo=False) for i in range(7)]; pipe(.075, 1.0, (-1.46, .72, 1.45), 'dark'); drum(.22, .62, (-1.42, -1.35, .42), 'yellow'); tyre(.32, .18, (-1.35, 1.52, .20), (0, 0, 20)); tyre(.32, .18, (-1.32, 1.50, .38), (0, 0, 60)); bone('Smoke', 'Works', (-1.46, .72, 2.0), UP, use=False)
    bone('Wheel', 'Works', (-1.38, -.52, .82)); w = pivot((-1.38, -.52, .82), (90, 0, 0)); ring(.48, .10, .14, (0, 0, 0), 'rust', parent=w, lo=True); [box((.84, .07, .08), (0, 0, 0), 'yellow', (0, 0, 60 * i), parent=w, lo=True) for i in range(3)]


def crucible():
    """Mass fabricator: an arc furnace. Three carbon rods go into a pot and come out shorter."""
    box((3.0, 3.0, .14), (0, 0, .07), 'dark', bevel=.03); [box((.9, .9, .05), (x, y, .16), m, (0, 0, a), .01, lo=False) for x, y, m, a in ((-.95, -.9, 'rustd', 2), (.95, .4, 'steel', -3), (0, .95, 'rust', 1))]
    # the pot, on trunnions
    for s in (-1, 1): wedge([(-.42, .14), (.42, .14), (.16, 1.30), (-.16, 1.30)], .16, (s * 1.05, -.20, 0), 'yellow' if s < 0 else 'rustd', bevel=.02); cyl(.17, .34, (s * 1.0, -.20, 1.18), 'dark', (0, 90, 0)); 
    p = pivot((0, -.20, .52)); lathe([(0, 0), (.52, .02), (.68, .14), (.80, .60), (.86, 1.12), (.92, 1.16), (.92, 1.24), (.78, 1.24), (.74, .98), (0, .96)], (0, 0, 0), 'rust', parent=p, n=40); [ring(r, .06, .10, (0, 0, z), 'steel', parent=p, n=36) for r, z in ((.80, .40), (.88, .92))]; bolts(.90, 18, (0, 0, .92), .028, parent=p); cyl(.75, .03, (0, 0, 1.03), 'rustd', parent=p, bevel=0, n=32, lo=True); [box((.34, .22, .03), (x, y, 1.05), 'dark', (0, 0, a), parent=p, lo=False) for x, y, a in ((-.3, .2, 20), (.2, -.3, 70), (.35, .25, -30), (-.2, -.35, 5))]; wedge([(-.30, -.10), (.02, -.16), (.02, .12), (-.30, .16)], .36, (0, -.86, 1.12), 'rustd', parent=p, bevel=.02); plate(.46, .34, (.50, -.66, .62), 'team', (84, 0, 38), .03, p, lo=False)
    # what comes out
    for i, (x, z, m) in enumerate(((-.62, .24, 'zinc'), (0, .24, 'rustd'), (.62, .24, 'steel'))): wedge([(-.13, 0), (.13, 0), (.09, .15), (-.09, .15)], .52, (x, -1.28, z - .08), m, bevel=.01)
    for i in range(5): q = pivot((1.12, -1.0 - .0 * i, .20 + (i // 2) * .16), (0, 0, 90 * ((i // 2) % 2) + 4)); wedge([(-.12, 0), (.12, 0), (.08, .14), (-.08, .14)], .56, (0, (-.16, .16)[i % 2], 0), ('zinc', 'steel', 'zinc', 'steel', 'zinc')[i], parent=q, bevel=.01)
    # mast, arm and three rods
    box((.40, .40, 3.0), (0, 1.08, 1.62), 'rustd', bevel=.03); [box((.46, .46, .08), (0, 1.08, z), 'steel', lo=False) for z in (.8, 1.7, 2.6)]; box((.66, 1.6, .22), (0, .38, 3.06), 'yellow', bevel=.03); strut((0, 1.08, 2.3), (0, .1, 2.98), .07, 'rust'); box((1.0, .72, .14), (0, -.20, 2.90), 'steel', bevel=.02); box((.40, .34, .36), (.50, -.36, 3.14), 'team', bevel=.04); eye(.15, (.50, -.55, 3.14), (90, 0, 0)); box((.40, .16, .04), (.50, -.60, 3.35), 'dark', (12, 0, 0), lo=False)
    RODS = ((-.30, -.02, 1.75), (.30, -.02, 1.55), (0, -.46, 1.9))
    for x, y, h in RODS: ring(.17, .06, .14, (x, y, 2.90), 'copper'); e = (-.5, 1.30, 1.84) if x < 0 else (.5, 1.30, 1.84); hose([(x * 1.5, y + .14, 2.96), (x * 2.0, y + .55, 3.62), (e[0] * 1.5, 1.05, 3.0), e], .038)
    # the transformer behind it
    box((1.5, .62, 1.0), (0, 1.30, .68), 'zinc', bevel=.04); [box((.06, .74, .86), (-.66 + i * .165, 1.32, .66), 'zinc', bevel=.005, lo=False) for i in range(9)]; [insulator((-.5 + .5 * i, 1.30, 1.18), .55, .14) for i in range(3) if i != 1]; plate(.42, .5, (-.77, 1.28, .72), 'sera', (90, 0, -90), .03, lo=False); 
    corrugated(1.5, 1.05, (-1.30, .25, 1.05), 'team', (90, 0, 82), 8, .03); drum(.20, .60, (1.15, .95, .46), 'yellow'); q = pivot((-1.12, -1.15, .15)); [cyl(.09, 1.1, (.16 * i, 0, .55), 'dark', (0, 6 * i - 6, 0), parent=q) for i in range(3)]; ring(.30, .04, .08, (.16, 0, .35), 'steel', parent=q)
    # what glows while it's on, and the rods, which come up when it isn't
    bone('Hot', None, (0, -.2, 1.58)); cyl(.76, .03, (0, 0, 1.075), 'ember', parent=p, bevel=0, n=32, lo=True); wedge([(-.14, 0), (.14, 0), (.10, .17), (-.10, .17)], .54, (0, -1.28, .16), 'ember', bevel=0, lo=True)
    bone('Rods', None, (0, -.2, 2.9)); [cyl(.115, h + .30, (x, y, 3.47 - h / 2), 'dark', lo=True) for x, y, h in RODS]; [cyl(.14, .10, (x, y, 3.60), 'copper', lo=True) for x, y, h in RODS]
    bone('Rod_Tips', 'Rods', (0, -.2, 1.6)); [cyl(.122, .20, (x, y, 3.32 - h), 'torch', bevel=0, lo=True) for x, y, h in RODS]


# ---------- defences ----------
def yarddog():
    """T2 point defence: a kennel with three barrels in it, on a chain."""
    cyl(1.62, .14, (0, 0, .07), 'dark', n=10, lon=10); cyl(1.12, .62, (0, 0, .42), 'rustd', n=28); bolts(1.14, 20, (0, 0, .62), .035)
    for i, m in enumerate(('uef', 'rust', 'zinc', 'cybran', 'yellow', 'aeon', 'rust', 'team', 'steel')):
        a = 40 * i + 14; q = pivot((cos(a) * 1.46, sin(a) * 1.46, .16), (0, -20, a)); wedge([(-.44, 0), (.44, 0), (.40, .62), (.20, .78), (-.40, .72)], .12, (0, 0, 0), m, bevel=.02, parent=q); [sph(.028, (.07, y, z), 'steel', parent=q) for y in (-.32, .30) for z in (.12, .56)]
    bone('Turret', None, (0, 0, .78)); t = pivot((0, 0, .78)); disc_teeth(1.10, .10, (0, 0, .02), 'steel', teeth=36, depth=.08, parent=t, lo=False); cyl(.95, .16, (0, 0, .12), 'dark', parent=t, n=28)
    ring(1.0, .10, .24, (0, 0, .30), 'red', parent=t, n=36, lo=hi()); None if hi() else cyl(1.0, .24, (0, 0, .30), 'red', parent=t, lo=True, lon=18); [cyl(.075, .24, (cos(a) * 1.08, sin(a) * 1.08, .30), 'zinc', (0, 90, a), r2=.004, n=10, parent=t, lon=4) for a in range(0, 360, 24)]; ring(.14, .04, .05, (1.02, .45, .24), 'steel', (90, 0, 66), parent=t)
    # the kennel
    k = pivot((0, .12, .44), parent=t); box((1.62, 1.90, .10), (0, 0, .03), 'rustd', parent=k); [box((.10, 1.80, .20), (s * .78, 0, .20 + i * .215), 'wood', (0, 0, 0), .012, k, lo=False) for s in (-1, 1) for i in range(5)]; [box((1.56, .10, .20), (0, .88, .20 + i * .215), 'wood', bevel=.012, parent=k, lo=False) for i in range(5)]
    if not hi(): box((1.62, 1.86, 1.12), (0, 0, .62), 'wood', parent=k, lo=True)
    [box((.12, .12, 1.14), (s * .78, y, .62), 'rust', parent=k) for s in (-1, 1) for y in (-.90, .90)]; panel([(-.80, 0), (.80, 0), (.80, .30), (0, .90), (-.80, .30)], .08, (0, -.88, .92), 'wood', (90, 0, 0), .01, k); panel([(-.80, 0), (.80, 0), (.80, .30), (0, .90), (-.80, .30)], .08, (0, .90, .92), 'rust', (90, 0, 0), .01, k); box((1.44, 1.66, .84), (0, .04, .50), 'hole', parent=k, bevel=0, lo=False)
    gable(1.62, 2.24, .66, .18, (0, 0, 1.16), 'team', k, m2='rust', waves=11); eye(.17, (0, -.96, 1.22), (90, 0, 0), k); plate(.62, .5, (.85, -.18, .62), 'uef', (90, 0, 90), .05, k); plate(.62, .5, (-.85, .22, .62), 'aeon', (90, 0, -90), .05, k); plate(.4, .3, (-.40, -.94, 1.10), 'cybran', (90, 0, 0), .03, k, lo=False)
    cube_scrap(.66, (0, 1.32, .46), k); [strut((s * .6, .9, .9), (s * .2, 1.35, .75), .04, 'dark', parent=k) for s in (-1, 1)]
    # three barrels off three different tanks
    at = Vector((0, -.08, 1.72)); bone('Turret_Barrel', 'Turret', at)
    for x, z, L, r, m, c in ((-.48, .46, 2.05, .135, 'steel', 'uef'), (0, .58, 2.45, .165, 'dark', 'rust'), (.48, .46, 1.80, .125, 'aeon', 'aeon')):
        pipe(r, L, (x, -.80 - L / 2, z), m, (90, 0, 0), k); cyl(r * 1.55, .55, (x, -.98, z), c, (90, 0, 0), parent=k); ring(r * 1.45, .06, .24, (x, -.76 - L, z), 'dark', (90, 0, 0), parent=k); ring(r * 1.3, .04, .08, (x, -.8 - L * .62, z), 'yellow' if x else 'team', (90, 0, 0), parent=k); None if hi() else cyl(r * 1.45, .24, (x, -.76 - L, z), 'dark', (90, 0, 0), parent=k, lo=True, lon=8); bone(f'Turret_Muzzle_{2 if not x else 1 if x < 0 else 3}', 'Turret_Barrel', (x, -.80 - L, 1.22 + z), use=False)
    box((1.40, .16, .16), (0, -1.40, .28), 'rustd', parent=k, bevel=.02)
    # a chain and its post
    root(); cyl(.10, 1.5, (1.72, 1.35, .75), 'rust'); ring(.16, .05, .06, (1.72, 1.35, 1.36), 'steel', (90, 0, 0)); chain((1.72, 1.35, 1.32), (1.45, .95, .62), .06 if hi() else .035); chain((1.45, .95, .62), (1.02, .52, 1.0), .06 if hi() else .035); lathe([(.20, 0), (.30, .02), (.34, .16), (.30, .18), (.24, .08), (0, .06)], (-1.58, -1.45, .02), 'zinc'); cyl(.23, .02, (-1.58, -1.45, .12), 'rustd', bevel=0, lo=False)


LOW = [(0, 0), (.27, .03), (.33, .52), (.53, .88), (.32, .70), (.26, .40), (0, .36)]
BELL = [(0, 0), (.16, .0), (.25, .05), (.29, .16), (.31, .40), (.35, .60), (.44, .78), (.52, .86), (.52, .90), (.46, .90), (.34, .74), (.27, .50), (.24, .2), (0, .18)]


def belfry():
    """T2 flak: four church bells turned mouth up, with a gun in each."""
    cyl(1.50, .14, (0, 0, .07), 'dark', n=8, lon=8)
    if hi():
        g = random.Random(5)
        for j in range(3): [box((.60, .34, .24), (cos(a) * (1.10 - .06 * j), sin(a) * (1.10 - .06 * j), .27 + j * .25), g.choice(('bone', 'bone', 'zinc', 'rustd', 'uef' if j == 1 else 'bone')), (g.uniform(-2, 2), 0, a + 90 + g.uniform(-3, 3)), .03) for a in [36 * i + 18 * (j % 2) for i in range(10)]]
    cyl(1.0, .74, (0, 0, .50), 'rustd', n=20) if hi() else cyl(1.24, .76, (0, 0, .50), 'bone', r2=1.13, lon=16)
    bone('Turret', None, (0, 0, .90)); t = pivot((0, 0, .90)); disc_teeth(1.10, .10, (0, 0, .03), 'steel', teeth=34, depth=.08, parent=t, lo=False); q = pivot((0, 0, .14), parent=t); planks(2.5, 1.9, 0, 8, 'x', parent=q)
    # A-frames, and the wheels bells are rung by
    for s in (-1, 1):
        beam((s * 1.12, -.72, .16), (s * 1.12, -.02, 1.85), .15, .17, 'wood', t); beam((s * 1.12, .72, .16), (s * 1.12, .02, 1.85), .15, .17, 'wood', t); beam((s * 1.12, -.42, .82), (s * 1.12, .42, .82), .11, .13, 'wood', t); box((.24, .34, .26), (s * 1.12, 0, 1.72), 'steel', parent=t)
        hose([(s * 1.36, .71, 1.72), (s * 1.36, .74, 1.1), (s * 1.30, .80, .35)], .022, 'rope', t)
    box((.52, .34, .52), (.10, -.80, .38), 'dark', parent=t, bevel=.04); eye(.18, (.10, -.99, .42), (84, 0, 0), t); plate(.72, .5, (-.62, -.96, .34), 'team', (90, 0, 0), .04, t); plate(.44, .40, (.72, -.96, .30), 'cybran', (90, 0, 0), .03, t, lo=False); beam((.92, .86, .10), (.92, .86, 2.9), .10, .10, 'wood', t); bone('Vane', 'Turret', (.92, .86, 4.15)); vane((.92, .86, 3.25), t, 1.0, 30); bone('Turret'); drum(.20, .56, (-.75, .78, .48), 'rust', (0, 90, 0), t); [cyl(.075, .40, (-.2 + i * .19, .82, .36), 'copper' if i % 2 else 'zinc', parent=t) for i in range(4)]
    # The cradle with four bells. It's made lying down, pointing forward, because that's how the game aims it.
    at = Vector((0, 0, 2.62)); bone('Turret_Barrel', 'Turret', at); c = pivot((0, 0, 1.72), (90, 0, 0), t); cyl(.09, 2.7, (0, 0, 0), 'dark', (0, 90, 0), parent=c); box((1.84, .22, .34), (0, 0, .02), 'wood', parent=c, bevel=.03); box((.28, 1.42, .30), (0, 0, -.02), 'wood', parent=c, bevel=.03); [box((1.5, .05, .08), (0, s * .12, .08), 'steel', parent=c, lo=False) for s in (-1, 1)]
    for s in (-1, 1): w = pivot((s * 1.36, 0, 0), (0, 90, 0), c); ring(.72, .09, .10, (0, 0, 0), 'yellow' if s < 0 else 'team', parent=w, n=36, lo=True); [box((1.32, .06, .06), (0, 0, 0), 'wood', (0, 0, 45 * i), parent=w, lo=True) for i in range(4)]; cyl(.13, .16, (0, 0, 0), 'dark', parent=w)
    for i, (x, y, k, m) in enumerate(((-.52, .50, 1.0, 'copper'), (.52, .50, .92, 'sera'), (-.52, -.52, .92, 'rust'), (.52, -.52, 1.02, 'copper'))):
        bone(f'Bell_{i + 1}', 'Turret_Barrel', at + Vector((x, -.10, y))); b = pivot((x, y, .10), parent=c); lathe([(r * k, z * k * 1.12) for r, z in BELL], (0, 0, 0), m, parent=b, n=36, low=[(r * k, z * k * 1.12) for r, z in LOW]); ring(.53 * k, .05, .07, (0, 0, .98 * k), 'rustd' if m != 'rust' else 'steel', parent=b, n=36); ring(.325 * k, .03, .05, (0, 0, .42 * k), 'steel', parent=b); pipe(.115, .95, (0, 0, .72), 'dark', parent=b); ring(.15, .04, .10, (0, 0, 1.16), 'steel', parent=b); [strut((0, 0, -.10), (sx * .10, 0, .04), .03, 'dark', parent=b) for sx in (-1, 1)]
        bone(f'Turret_Muzzle_{i + 1}', f'Bell_{i + 1}', at + Vector((x, -1.32, y)), use=False)


def missile(at, rot, p=None, m='bone', wings=True, k=1):
    """A homing pigeon: a gas bottle with sheet-metal wings."""
    b = pivot(at, rot, p); cyl(.17 * k, 1.15 * k, (0, 0, 0), m, parent=b, n=20); lathe([(.17 * k, 0), (.16 * k, .12 * k), (.10 * k, .30 * k), (0, .42 * k)], (0, 0, .57 * k), 'red', parent=b); cyl(.12 * k, .16 * k, (0, 0, -.64 * k), 'dark', r2=.17 * k, parent=b); ring(.18 * k, .03, .05, (0, 0, .30 * k), 'steel', parent=b)
    if wings: [panel([(.14 * k, .24 * k), (.62 * k, -.06 * k), (.66 * k, -.26 * k), (.14 * k, -.14 * k)], .025, (0, 0, 0), 'zinc' if s > 0 else 'team', (90, 0, 0 if s > 0 else 180), .004, b, lo=True) for s in (-1, 1)]; [panel([(.12 * k, -.36 * k), (.36 * k, -.56 * k), (.36 * k, -.68 * k), (.12 * k, -.62 * k)], .02, (0, 0, 0), 'steel', (90, 0, a), .003, b, lo=True) for a in (45, 135, 225, 315)]
    return b


def pigeonloft():
    """Tactical missile launcher: a pigeon loft. The pigeons have engines."""
    box((3.3, 3.2, .12), (0, 0, .06), 'dark', bevel=.03); [box((.42, .42, .16), (sx * 1.05, .25 + sy * .82, .18), 'rustd') for sx in (-1, 1) for sy in (-1, 1)]
    [beam((sx * 1.05, .25 + sy * .82, .2), (sx * 1.05, .25 + sy * .82, 1.35), .20, .20) for sx in (-1, 1) for sy in (-1, 1)]; [strut((-1.05, y, .3), (1.05, y, 1.25), .035, 'rust') for y in (-.57, 1.07)]; [strut((1.05, y, .3), (-1.05, y, 1.25), .035, 'rust') for y in (-.57, 1.07)]
    h = pivot((0, .25, 1.36)); box((2.60, 2.0, .12), (0, 0, 0), 'wood', parent=h); box((2.36, 1.72, 1.66), (0, .03, .88), 'hole', parent=h, bevel=0)
    # the back and sides are planks, the front six holes
    for i in range(8): [box((.09, 1.84, .20), (s * 1.22, 0, .17 + i * .212), 'wood' if (i, s) not in ((3, 1), (6, -1)) else 'rust', bevel=.01, parent=h, lo=False) for s in (-1, 1)]; box((2.44, .09, .20), (0, .92, .17 + i * .212), 'wood', bevel=.01, parent=h, lo=False)
    if not hi(): box((2.5, 1.84, 1.72), (0, .02, .9), 'wood', parent=h, lo=True)
    [box((2.52, .16, .13), (0, -.88, z), 'wood', parent=h, bevel=.015) for z in (.12, .94, 1.74)]; [box((.13, .16, 1.70), (x, -.88, .92), 'wood', parent=h, bevel=.015) for x in (-1.20, -.41, .41, 1.20)]; [box((.70, .30, .06), (x, -1.04, z), 'yellow' if (x > 0) == (z > 1) else 'steel', parent=h, bevel=.01) for x in (-.80, 0, .80) for z in (.18, 1.00)]
    for i, (x, z, m) in enumerate(((-.80, .53, 'bone'), (0, .53, 'uef'), (.80, .53, 'bone'), (-.80, 1.36, 'zinc'), (0, 1.36, 'bone'), (.80, 1.36, 'uef'))): bone(f'Pigeon_{i + 1}', None, (x, -.55, 1.36 + z)); cyl(.25, .70, (x, -.72, z), m, (90, 0, 0), parent=h); ring(.265, .03, .06, (x, -.98, z), 'steel', (90, 0, 0), parent=h); lathe([(.25, 0), (.235, .12), (.16, .34), (.07, .52), (0, .56)], (x, -1.07, z), 'red' if m != 'uef' else 'yellow', (90, 0, 0), parent=h, lon=10, low=[(.25, 0), (.20, .24), (0, .56)])
    root()
    gable(2.50, 2.36, .92, .20, (0, 0, 1.80), 'team', h, m2='zinc', waves=12); panel([(-1.22, 0), (1.22, 0), (0, .90)], .08, (0, -.90, 1.80), 'wood', (90, 0, 0), .01, h); panel([(-1.22, 0), (1.22, 0), (0, .90)], .08, (0, .92, 1.80), 'rust', (90, 0, 0), .01, h); eye(.20, (0, -.98, 2.14), (90, 0, 0), h); plate(.6, .6, (-1.28, .1, .9), 'aeon', (90, 0, -90), .04, h, lo=False)
    # the ramp they leave by
    r0, r1 = Vector((1.62, 1.35, .45)), Vector((1.62, -.55, 4.25)); d = (r1 - r0).normalized(); up = Vector((0, -d.z, d.y)) * -1
    for s in (-.17, .17): beam(r0 + Vector((s, 0, 0)), r1 + Vector((s, 0, 0)), .07, .12, 'rust')
    n = 9; [strut(r0.lerp(r1, i / n) + Vector((-.17, 0, 0)), r0.lerp(r1, i / n) + Vector((.17, 0, 0)), .025, 'yellow', lo=i % 2 == 0) for i in range(n + 1)]; strut(r0.lerp(r1, .62), (1.62, 1.30, 1.9), .05, 'steel'); strut((1.62, 1.30, .1), (1.62, 1.30, 2.0), .07, 'wood'); strut(r0.lerp(r1, .75), (1.1, -.2, 3.2), .045, 'steel'); a = math.degrees(math.atan2(-d.y, d.z)); bone('Bird', None, r0.lerp(r1, .40) + Vector((0, -.17, .10))); missile(r0.lerp(r1, .40) + Vector((0, -.17, .10)), (a, 0, 0)); bone('Muzzle', None, r0.lerp(r1, .55) + Vector((0, -.17, .10)), (a - 90, 0, 0), use=False); root(); box((.62, .10, .55), (1.62, 1.52, .40), 'rustd', (a - 90 + 60, 0, 0), .02)
    ladder((-.62, -1.55, .12), (-.62, -.80, 1.42), .42, 6, 'wood'); drum(.22, .66, (.5, .6, .46), 'yellow'); drum(.22, .66, (-.05, .75, .46), 'rust'); missile((.40, -1.15, .32), (0, 90, 8), None, 'zinc', False, 1.0); [beam((x, -1.38, .17), (x, -.92, .17), .12, .12) for x in (.05, .75)]; strut((-1.35, 1.2, .1), (-1.35, 1.2, 4.7), .03, 'dark', lo=True); rag((-1.35, 1.2, 4.5), .55, rot=(90, 0, 15))


def barber():
    """Tactical missile defence: a rotary gun in a barber's chair. It takes a little off the top."""
    box((3.0, 3.0, .12), (0, 0, .06), 'dark', bevel=.03); None if hi() else box((2.86, 2.86, .06), (0, 0, .14), 'dark', lo=True)
    for i in range(5):
        for j in range(5): box((.54, .54, .06), (-1.14 + .57 * i, -1.14 + .57 * j, .14), 'bone' if (i + j) % 2 else 'cybran', (0, 0, ((i * 7 + j * 3) % 5 - 2) * .7), .01, lo=False) if (i, j) != (4, 0) else None
    lathe([(.80, 0), (.80, .06), (.62, .14), (.30, .22), (.20, .40), (.20, .84)], (0, .05, .17), 'zinc', n=36); ring(.24, .05, .08, (0, .05, .55), 'steel'); strut((.18, .05, .52), (.78, -.10, .72), .035, 'steel'); sph(.07, (.78, -.10, .72), 'dark')
    # the chair
    bone('Turret', None, (0, .05, 1.0)); t = pivot((0, .05, 1.0)); box((1.18, 1.10, .14), (0, 0, .02), 'steel', parent=t, bevel=.03); box((1.08, 1.02, .24), (0, -.02, .20), 'red', parent=t, bevel=.09); back = pivot((0, .48, .28), (-14, 0, 0), t); box((1.08, .22, 1.35), (0, .06, .64), 'red', parent=back, bevel=.09); [box((.02, .24, 1.2), (x, .05, .64), 'dark', parent=back, bevel=0, lo=False) for x in (-.18, .18)]; box((1.16, .06, 1.30), (0, .19, .64), 'team', parent=back, bevel=.02); box((.56, .20, .34), (0, .02, 1.56), 'red', parent=back, bevel=.07); [strut((x, .10, 1.2), (x, .10, 1.5), .03, 'zinc', parent=back) for x in (-.14, .14)]; eye(.15, (0, -.12, 1.56), (90, 0, 0), back)
    for s in (-1, 1): box((.18, .92, .10), (s * .66, -.02, .62), 'team' if s < 0 else 'red', parent=t, bevel=.04); [strut((s * .66, y, .06), (s * .66, y, .60), .04, 'zinc', parent=t) for y in (-.34, .32)]
    f = pivot((0, -.58, .0), (34, 0, 0), t); [strut((s * .30, 0, .05), (s * .30, -.02, -.72), .04, 'zinc', parent=f) for s in (-1, 1)]; box((.80, .10, .46), (0, -.06, -.62), 'steel', parent=f, bevel=.02); [box((.74, .03, .03), (0, -.12, -.78 + i * .11), 'dark', parent=f, bevel=0) for i in range(4)]
    # the gun, in the customer's place
    at = Vector((0, -.05, 1.82)); bone('Turret_Barrel', 'Turret', at); bone('Turret_Muzzle', 'Turret_Barrel', at + Vector((0, -1.9, 0)), use=False); g = pivot((0, -.10, .82), (90, 0, 0), t); cyl(.30, .62, (0, 0, .02), 'rust', parent=g, n=26); [ring(.33, .05, .07, (0, 0, z), 'steel', parent=g) for z in (-.24, .26)]; cyl(.10, .5, (0, 0, -.42), 'dark', parent=g); L = 1.55; bone('Barrels', 'Turret_Barrel', at)
    for i in range(6): pipe(.066, L, (cos(60 * i) * .17, sin(60 * i) * .17, .33 + L / 2), ('zinc', 'steel', 'copper', 'steel', 'zinc', 'dark')[i], parent=g)
    [cyl(.27, .06, (0, 0, z), m, parent=g, n=24) for z, m in ((.62, 'yellow'), (1.15, 'dark'), (1.70, 'rustd'))]; bone('Turret_Barrel'); q = pivot((.52, .05, .0), parent=g); drum(.26, .42, (0, 0, 0), 'uef', (0, 90, 0), q); box((.24, .16, .30), (-.26, 0, .02), 'copper', parent=q); [box((.10, .30, .03), (.25, -.12 - .10 * i, -.10 - .04 * i), 'copper', (20 * i, 0, 0), .004, g, lo=False) for i in range(3)]; box((.5, .4, .12), (0, .30, .02), 'rustd', parent=g, bevel=.02)
    # the pole, and the shelf with the tools
    root(); q = pivot((-1.18, -1.10, .12)); lathe([(.30, 0), (.30, .08), (.20, .16), (.16, .50), (.24, .56)], (0, 0, 0), 'steel', parent=q); bone('Pole', None, (-1.18, -1.10, .72)); spiral(.19, 1.75, (0, 0, .60), ('red', 'bone', 'team', 'bone'), 2.2, q); root(); lathe([(.24, 0), (.25, .10), (.15, .18), (.10, .26)], (0, 0, 2.34), 'steel', parent=q); sph(.20, (0, 0, 2.78), 'zinc', parent=q, lo=True); ring(.23, .03, .05, (0, 0, .62), 'copper', parent=q)
    q = pivot((1.16, 1.10, .12)); box((.70, .50, .90), (0, 0, .50), 'wood', parent=q, bevel=.02); [box((.62, .03, .22), (0, -.26, .28 + i * .28), 'rust' if i else 'yellow', parent=q, lo=False) for i in range(3)]; box((.80, .56, .06), (0, 0, .98), 'zinc', parent=q); box((.62, .05, .62), (0, .20, 1.34), 'aeon', (-6, 0, 0), .02, q); [cyl(.05, .24 + .05 * i, (-.24 + .15 * i, -.05, 1.13), ('copper', 'team', 'red', 'bone')[i], parent=q) for i in range(4)]
    strut((-1.18, 1.12, .15), (-1.18, 1.12, 2.55), .05, 'rust', lo=True); bone('Dish', None, (-1.18, 1.12, 2.55)); dish(.46, (-1.18, 1.02, 2.65), 'zinc', (62, 0, -14), .32); root(); drum(.20, .60, (1.15, -.95, .45), 'yellow')


def steeplejack():
    """T2 artillery: a factory chimney on a railway turntable."""
    cyl(2.0, .16, (0, 0, .08), 'dark', n=36); ring(1.92, .12, .20, (0, 0, .20), 'steel', n=48, lo=True); ring(1.35, .10, .18, (0, 0, .20), 'rust', n=40, lo=True); [box((.34, .16, .08), (cos(a) * 1.64, sin(a) * 1.64, .19), 'wood', (0, 0, a), lo=False) for a in range(0, 360, 20)]
    bone('Turret', None, (0, 0, .34)); t = pivot((0, 0, .34)); box((2.1, 3.3, .22), (0, .05, .10), 'rustd', parent=t, bevel=.03); [box((.14, 3.4, .34), (s * 1.06, .05, .12), 'rust', parent=t, bevel=.02) for s in (-1, 1)]; [cyl(.17, .14, (s * 1.0, y, -.06), 'dark', (0, 90, 0), parent=t) for s in (-1, 1) for y in (-1.4, 1.5)]
    for s in (-1, 1): wedge([(-.95, 0), (1.15, 0), (.42, 1.62), (.42, 1.86), (-.18, 1.86), (-.18, 1.55)], .16, (s * .72, 0, .20), 'rust' if s > 0 else 'uef', bevel=.03, parent=t); [cyl(.10, .20, (s * .72, y, z), 'hole', (0, 90, 0), parent=t, lo=False, bevel=0) for y, z in ((.0, .55), (.42, .55), (.12, 1.05))]; cyl(.24, .24, (s * .84, .12, 1.88), 'dark', (0, 90, 0), parent=t); bolts(.17, 6, (s * .97, .12, 1.88), .03, (0, 90, 0), t)
    drum(.30, 1.0, (0, 1.62, .55), 'rust', (0, 90, 0), t); disc_teeth(.40, .07, (.62, 1.62, .55), 'yellow', (0, 90, 0), 20, .12, parent=t, lot=10)
    eye(.18, (-1.0, -1.28, .78), (82, 0, -8), t); box((.42, .40, .62), (-1.0, -1.05, .56), 'team', parent=t, bevel=.03); q = pivot((1.02, -1.0, .24), parent=t); box((.44, 1.1, .08), (0, 0, .05), 'steel', parent=q); [torpedo((0, .02, .26), (90, 0, 0), 'yellow', q, .7, .17)]; [box((.10, .9, .5), (s * 1.18, .2, .52), 'zinc' if s > 0 else 'team', (0, s * 6, 0), .02, t) for s in (-1, 1)]
    # The chimney, pinned near its foot. It's made lying down, pointing forward, because that's how the game aims it.
    at = Vector((0, .12, 2.22)); bone('Turret_Barrel', 'Turret', at); bone('Chimney', 'Turret_Barrel', at); bone('Turret_Muzzle', 'Chimney', at + Vector((0, -4.75, 0)), use=False); c = pivot((0, .12, 1.88), (90, 0, 0), t); L = 5.4; cyl(.56, L, (0, 0, .30 + L / 2 - 1.1), 'rust', r2=.40, parent=c, n=36, bevel=.01)
    for z, m, w in ((-.35, 'steel', .16), (.55, 'steel', .16), (1.4, 'rustd', .10), (2.15, 'rustd', .10)): r = .56 - .16 * (z + .8) / L; ring(r + .07, .10, w, (0, 0, z), m, parent=c, n=36); bolts(r + .07, 16, (0, 0, z), .024, parent=c)
    for i, m in enumerate(('red', 'bone', 'red')): z = 3.0 + i * .52; r = .56 - .16 * (z + .8) / L; cyl(r + .025, .52, (0, 0, z), m, r2=r + .012, parent=c, n=36, bevel=0)
    lathe([(.41, 0), (.52, .10), (.56, .28), (.50, .36), (.34, .36), (.30, .1), (0, .06)], (0, 0, 4.42), 'dark', parent=c); cyl(.30, .02, (0, 0, 4.60), 'hole', parent=c, bevel=0, lo=False); strut((.34, .38, 3.7), (.38, .44, 5.45), .022, 'copper', parent=c, lo=True)
    ladder((-.17, .64, -.5), (-.17, .50, 4.35), .34, 20, 'zinc', c); q = pivot((0, 0, 1.75), (0, 0, 0), c); plate(.50, .72, (-.51, .05, 0), 'team', (90, 0, -90), .03, q, lo=False); plate(.42, .56, (.51, .02, -.2), 'cybran', (90, 0, 90), .03, q, lo=False)
    # the breech: a bank's safe door
    b = pivot((0, 0, -1.0), parent=c); cyl(.74, .62, (0, 0, .0), 'rustd', parent=b, n=32, bevel=.03); cyl(.62, .14, (0, 0, -.38), 'zinc', parent=b, n=32, bevel=.02); bolts(.50, 12, (0, 0, -.46), .045, parent=b); ring(.30, .05, .05, (0, 0, -.60), 'copper', parent=b, lo=True); [box((.56, .05, .05), (0, 0, -.60), 'copper', (0, 0, 60 * i), parent=b) for i in range(3)]; cyl(.07, .24, (0, 0, -.52), 'dark', parent=b)
    for s in (-1, 1): cyl(.13, 1.9, (s * .40, -.54, .72), 'steel', parent=c, lo=True); cyl(.08, .9, (s * .40, -.52, 1.95), 'zinc', parent=c)
    # Sheerlegs on the trunnions hold it straight. They tip with it, and don't kick back with the chimney.
    bone('Turret_Barrel'); a = Vector((0, 2.15, .50)); [strut((s * .92, 0, 0), a, .085, 'yellow', parent=c) for s in (-1, 1)]; strut((-.58, .80, .18), (.58, .80, .18), .05, 'rust', parent=c); cyl(.20, .30, a, 'dark', (0, 90, 0), parent=c); [strut(a + Vector((x, 0, .05)), (x, .56, 3.1), .028, 'dark', parent=c, lo=True, n=4) for x in (-.10, .10)]; [strut(a + Vector((x, 0, 0)), (x, .72, -.95), .028, 'dark', parent=c, lo=True, n=4) for x in (-.10, .10)]


# ---------- shields, sensors and support ----------
CLOTH = ('team', 'canvas', 'rust', 'zinc', 'canvas', 'team', 'canvas', None)       # the Brolly's patches, and one that's gone
WIDE, DROP, TILT = 2.55, 1.45, (4, -5, 0)
JOINT, SLIDE = .56, -1.55       # how far out the stays hold the ribs, and where on the pole they meet


def umbrella(at):
    turned = Euler([R(a) for a in TILT]).to_matrix(); bone('Top', None, at, TILT); p = pivot(at, TILT)
    lathe([(.30, -.04), (.22, .06), (.09, .14), (.07, .55), (0, .75)], (0, 0, 0), 'copper', parent=p, lon=8); canopy(WIDE, DROP, CLOTH, at, TILT, 'Top')
    # patches on the patches
    if hi():
        for i, t, f, w, d, m in ((6, .74, .52, .50, .56, 'yellow'), (6, .42, .45, .30, .26, 'rust'), (5, .66, .5, .44, .40, 'bone'), (0, .72, .5, .5, .4, 'rust'), (4, .6, .5, .4, .5, 'yellow')):
            x, z = rib(WIDE, DROP, t); q = pivot((0, 0, 0), (0, 0, 45 * (i + f)), p); bone(f'Rib_{i + 1}'); box((w, d, .02), (x * .93, 0, z - .10 * t + .02), m, (0, math.degrees(math.atan(1.9 * DROP * t ** .9 / WIDE)), 0), .003, q)
    x, z = rib(WIDE, DROP, JOINT)
    for i in range(len(CLOTH)):
        a = math.pi * 2 * i / len(CLOTH); j = Vector((math.cos(a) * x, math.sin(a) * x, z)); bone(f'Stay_{i + 1}', f'Rib_{i + 1}', Vector(at) + turned @ j, [math.degrees(v) for v in (turned @ Matrix.Rotation(a, 3, 'Z')).to_euler()]); strut((0, 0, SLIDE), j, .028, 'zinc', parent=p, lo=True)
    bone('Runner', 'Top', Vector(at) + turned @ Vector((0, 0, SLIDE)), TILT); ring(.24, .08, .22, (0, 0, SLIDE), 'yellow', parent=p, lo=hi()); None if hi() else cyl(.24, .22, (0, 0, SLIDE), 'yellow', parent=p, lo=True, lon=8)
    root()


def brolly():
    """Shield generator: a substation under the frame of an enormous umbrella."""
    cyl(2.7, .14, (0, 0, .07), 'dark', n=12, lon=12); q = pivot((0, 0, .18)); deck(3.7, 3.5, 0, 4, 4, parent=q)
    # transformer tank with its fins
    b = pivot((0, .15, .2)); box((2.0, 1.7, 1.45), (0, 0, .80), 'uef', parent=b, bevel=.05); box((2.16, 1.86, .12), (0, 0, 1.56), 'steel', parent=b, bevel=.02); [box((.34, .07, 1.05), (s * 1.18, -.66 + i * .19, .78), 'rustd' if s < 0 else 'zinc', parent=b, bevel=.01, lo=False) for s in (-1, 1) for i in range(8)]
    if not hi(): [box((.34, 1.5, 1.05), (s * 1.18, 0, .78), 'rustd', parent=b, lo=True) for s in (-1, 1)]
    eye(.24, (0, -.90, .95), (90, 0, 0), b); gauge(.17, (-.60, -.88, 1.12), a=30, parent=b); gauge(.17, (.60, -.88, 1.12), a=80, parent=b); plate(.7, .34, (-.5, -.87, .42), 'team', (90, 0, 0), .03, b, lo=False); plate(.5, .34, (.56, -.87, .42), 'sera', (90, 0, 0), .03, b, lo=False); [insulator((x, y, 1.62), .80, .17, b, (0, a, 0)) for x, y, a in ((-.72, -.45, -14), (.72, -.45, 14), (.72, .55, 14))]; drum(.26, 1.2, (-.45, .62, 1.92), 'rust', (0, 90, 0), b)
    # the stick: insulators, a coil, then a pole
    m = pivot((0, .15, 1.80)); cyl(.40, .30, (0, 0, .12), 'dark', parent=m); [cyl(.40 - .025 * i, .10, (0, 0, .34 + i * .16), 'bone', r2=.30 - .02 * i, parent=m, n=24) for i in range(5)]; cyl(.14, 4.4, (0, 0, 2.2), 'zinc', parent=m)
    [ring(.36, .07, .075, (0, 0, 1.22 + i * .10), 'copper', parent=m) for i in range(9)]; None if hi() else cyl(.36, .95, (0, 0, 1.62), 'copper', parent=m, lo=True, lon=12); [ring(.40, .28, .06, (0, 0, z), 'dark', parent=m) for z in (1.14, 2.12)]
    umbrella((0, .15, 6.35))
    [hose([Vector((x * 1.16, .15 + y, 2.72)), Vector((x * .8, .15 + y * .5, 3.2)), Vector((0, .15, 3.1))], .035) for x, y in ((-.72, -.45), (.72, -.45), (.72, .55))]
    hose([(1.0, 1.2, .4), (1.7, 1.5, .35), (2.1, .9, .3), (2.0, -.4, .3)], .07); q = pivot((-1.95, 1.0, .15)); [tyre(.42, .24, (0, 0, .12 + i * .23), (0, 0, 33 * i), q) for i in range(3)]; drum(.28, .8, (1.85, -1.15, .55), 'yellow'); drum(.28, .8, (-1.75, -1.15, .55), 'team'); hose([(-.0, 2.0, .3), (-.1, 2.35, .9), (-.0, 2.3, 1.6), (.1, 1.9, 1.85), (.2, 1.6, 1.6)], .11, 'wood')


def bothears():
    """T2 radar: the Big Ear, higher up, with a second and bigger one."""
    bone('Base', None, (0, 0, 0)); box((2.5, 2.5, .12), (0, 0, .06), 'dark', bevel=.03); [box((.5, .5, .10), (sx * .82, sy * .82, .15), 'rustd', lo=False) for sx in (-1, 1) for sy in (-1, 1)]; drum(.18, .56, (.98, -.88, .40), 'yellow')
    h = pivot((0, 0, .12)); box((.95, .90, 1.0), (0, -.05, .50), 'rust', parent=h, bevel=.03); corrugated(1.3, 1.3, (0, -.05, 1.08), 'zinc', (8, 0, 0), 8, .03, h); box((.36, .04, .70), (-.18, -.51, .40), 'wood', parent=h, lo=False); plate(.4, .4, (.49, 0, .62), 'aeon', (90, 0, 90), .03, h, lo=False)
    bone('Tower', None, (0, 0, .12)); lattice((0, 0, .12), 2.5, 1.55, .92, 'wood', 'rust', 3, .085); box((1.24, 1.24, .10), (0, 0, 2.66), 'steel', lo=True); ladder((0, .80, .15), (0, .50, 2.65), .3, 11, 'zinc'); [strut((.62, y, 2.72), (.62, y, 3.05), .02, 'zinc') for y in (-.55, .55)]
    bone('Mast', None, (0, 0, 2.7)); lattice((0, 0, 2.7), 1.5, .92, .60, 'yellow', 'rust', 3, .055); box((.86, .86, .10), (0, 0, 4.22), 'dark', lo=True); [strut((sx * 1.18, sy * 1.18, .12), (sx * .36, sy * .36, 4.2), .016, 'dark', lo=True, n=4) for sx in (-1, 1) for sy in (-1, 1)]
    # a head, with an ear on each side
    bone('Head', 'Mast', (0, 0, 4.34)); t = pivot((0, 0, 4.34)); cyl(.34, .22, (0, 0, .02), 'dark', parent=t); disc_teeth(.46, .07, (0, 0, .02), 'rust', teeth=22, depth=.12, parent=t, lot=10)
    box((.78, .84, .74), (0, 0, .52), 'team', parent=t, bevel=.05); box((.86, .92, .08), (0, 0, .92), 'rustd', parent=t, bevel=.02); eye(.22, (0, -.44, .54), (90, 0, 0), t); box((.50, .22, .05), (0, -.48, .84), 'dark', (12, 0, 0), parent=t, lo=False); box((.46, .05, .10), (0, -.43, .24), 'dark', parent=t, lo=False); box((.5, .4, .36), (0, .62, .42), 'dark', parent=t, bevel=.03)
    strut((0, .30, .9), (0, .34, 3.0), .035, 'steel', parent=t); [strut((-.62 + .07 * i, .33, 1.5 + i * .20), (.62 - .07 * i, .33, 1.5 + i * .20), .02, 'zinc', parent=t, lo=True, n=4) for i in range(7)]; rag((0, .34, 2.95), .5, rot=(90, 0, 15), parent=t); bone('Light', 'Head', (0, .34, 7.4), UP, use=False)
    for side, sx, z0, x, z, r, m, tilt, pat in (('Left', 1, .55, 1.62, 1.12, 1.42, 'zinc', (72, 0, 14), (('team', 200), ('rust', 320), ('uef', 75))), ('Right', -1, .55, -1.36, .96, 1.05, 'bone', (70, 0, -16), (('yellow', 30), ('team', 150), ('rust', 265)))):
        bone(f'Ear_{side}', 'Head', (sx * .36, .12, 4.34 + z0)); strut((sx * .3, .1, z0), (x - sx * .17, .12, z - .12), .09, 'steel', parent=t); strut((sx * .3, .3, z0 + .25), (x - sx * .17, .2, z - .10), .045, 'rust', parent=t); dish(r, (x, .02, z), m, tilt, .34, t); q = pivot((x, .02, z), tilt, t)
        [panel([(.42 * r, -.22 * r), (.90 * r, -.34 * r), (.95 * r, .10 * r), (.82 * r, .38 * r), (.44 * r, .21 * r)], .02, (0, 0, .11 * r), mm, (0, -20, 0), .004, pivot((0, 0, 0), (0, 0, a), q), lo=True) for mm, a in pat]; [strut((cos(a) * r * .92, sin(a) * r * .92, .30 * r), (0, 0, .80 * r), .02, 'dark', parent=q, lo=True, n=4) for a in (90, 210, 330)]


def speaker(w, h, d, at, rot, m, cones, p=None):
    q = pivot(at, rot, p); box((w, d, h), (0, 0, h / 2), m, parent=q, bevel=.03); box((w * .92, .04, h * .94), (0, -d / 2, h / 2), 'dark', parent=q, lo=False)
    for x, z, r in cones: cyl(r, .02, (x, -d / 2 - .02, z), 'steel', (90, 0, 0), parent=q, bevel=0, lo=False); cyl(r * .84, .02, (x, -d / 2 - .028, z), 'canvas', (90, 0, 0), parent=q, bevel=0, lo=False); [ring(r * k, r * .03, .02, (x, -d / 2 - .032, z), 'dark', (90, 0, 0), parent=q) for k in (.74, .56)]; cyl(r * .32, .02, (x, -d / 2 - .034, z), 'dark', (90, 0, 0), parent=q, bevel=0, lo=False)
    return q


def racket():
    """Stealth field generator: every loudspeaker in the county. Radar can't hear itself think."""
    cyl(2.35, .14, (0, 0, .07), 'dark', n=10, lon=10); q = pivot((0, 0, .18)); planks(3.3, 3.2, 0, 9, 'x', parent=q); lattice((0, .15, .2), 5.2, 1.05, .50, 'yellow', 'rust', 7, .055)
    # a stack of cinema speakers, a big drum and a generator at the foot
    speaker(1.25, 1.5, .80, (-.95, -.75, .22), (0, 0, -14), 'wood', ((0, .52, .42), (-.28, 1.18, .20), (.28, 1.18, .20))); speaker(1.0, .72, .7, (-.92, -.70, 1.74), (0, 0, -6), 'team', ((-.24, .36, .20), (.24, .36, .20))); speaker(.95, 1.25, .75, (1.08, -.78, .22), (0, 0, 20), 'rustd', ((0, .42, .34), (0, .98, .19)))
    d = pivot((1.05, .95, 1.0), (0, 90, 40)); cyl(.80, .62, (0, 0, 0), 'red', parent=d, n=36); [ring(.84, .07, .08, (0, 0, s * .30), 'zinc', parent=d, n=36) for s in (-1, 1)]; [cyl(.77, .02, (0, 0, s * .31), 'bone', parent=d, n=36, bevel=0) for s in (-1, 1)]; [strut((cos(a) * .83, sin(a) * .83, -.28 * (-1) ** i), (cos(a + 24) * .83, sin(a + 24) * .83, .28 * (-1) ** i), .016, 'rope', parent=d) for i, a in enumerate(range(0, 360, 24))]; beam((1.0, .9, .1), (1.0, .9, .3), .7, .7, 'wood')
    box((.95, .75, .65), (-1.05, .95, .55), 'dark', bevel=.04); [box((.98, .05, .5), (-1.05, .68 + i * .12, .58), 'steel', bevel=0, lo=False) for i in range(5)]; pipe(.08, .9, (-1.30, 1.15, 1.25), 'dark'); eye(.20, (0, -.42, 2.25), (86, 0, 0)); box((.46, .34, .46), (0, -.24, 2.25), 'cybran', bevel=.03)
    # horns, all ways, all sorts
    H = ((0, 3.0, 62, 1.25, 'yellow'), (128, 2.75, 70, 1.05, 'copper'), (238, 2.95, 66, 1.10, 'team'), (62, 3.75, 74, .92, 'zinc'), (180, 3.85, 70, 1.0, 'rust'), (300, 3.80, 72, .95, 'bone'), (20, 4.55, 80, .80, 'copper'), (140, 4.60, 76, .85, 'yellow'), (262, 4.55, 80, .78, 'zinc'))
    for n, (a, z, tl, k, m) in enumerate(H): bone(f'Horns_{n // 3 + 1}', None, (0, .15, (2.9, 3.8, 4.57)[n // 3])); horn((sin(a) * .22, .15 - cos(a) * .22, z), (tl, 0, a), None, k, m)
    root(); box((.62, .62, .08), (0, .15, 5.42), 'dark', lo=True); bone('Spinner', None, (0, .15, 5.48)); s = pivot((0, .15, 5.48)); cyl(.26, .46, (0, 0, .24), 'red', parent=s, n=24); [box((.05, .10, .40), (cos(a) * .27, sin(a) * .27, .24), 'hole', (0, 0, a), 0, s, lo=False) for a in range(0, 360, 30)]; lathe([(.36, 0), (.34, .07), (0, .20)], (0, 0, .47), 'zinc', parent=s); root(); strut((.22, .37, 5.4), (.22, .37, 6.8), .02, 'dark', lo=True); rag((.22, .37, 6.6), .55, rot=(90, 0, 25))
    [strut((sx * 1.5, .15 + sy * 1.5, .15), (sx * .26, .15 + sy * .26, 5.2), .016, 'dark', lo=True, n=4) for sx in (-1, 1) for sy in (-1, 1)]; hose([(-1.0, .7, .8), (-.6, .4, 1.4), (-.3, .2, 2.2), (0, .15, 2.6)], .04); plate(.5, .5, (0, -.40, 1.35), 'aeon', (84, 0, 0), .03, lo=False)


def pump(at, rot, m, top, k=1):
    """An old petrol pump with a globe on top."""
    p = pivot(at, (0, 0, rot)); box((.62, .46, .16), (0, 0, .08), 'dark', parent=p); box((.52, .38, 1.15), (0, 0, .72), m, parent=p, bevel=.04); box((.42, .03, .40), (0, -.20, 1.02), 'bone', parent=p, lo=False); gauge(.15, (0, -.23, 1.02), a=40, parent=p); box((.44, .03, .08), (0, -.20, .62), 'zinc', parent=p, lo=False); lathe([(.26, 0), (.20, .10), (.09, .16), (.09, .24)], (0, 0, 1.29), 'zinc', parent=p); sph(.23, (0, 0, 1.70), top, (1, .55, 1), parent=p, lo=True); ring(.24, .04, .10, (0, 0, 1.70), 'steel', (90, 0, 0), parent=p); return p


def pitstop():
    """Air staging: a petrol station with four garage lifts for landing pads."""
    kit.coarse(.30, .09); q = pivot((0, 0, .06)); deck(9.0, 9.0, 0, 7, 7, ('steel', 'dark', 'rustd', 'dark', 'zinc'), .12, .04, q)
    # four lifts at four heights
    for k, (x, y, z, r, m) in enumerate(((-2.65, -2.55, 1.35, 1.72, 'steel'), (2.70, -2.40, 1.75, 1.72, 'zinc'), (-2.55, 2.65, 1.95, 1.72, 'rust'), (2.60, 2.70, 1.50, 1.72, 'steel'))):
        cyl(.62, .30, (x, y, .25), 'dark', n=24); cyl(.36, z - .3, (x, y, .2 + (z - .3) / 2), 'rustd' if k % 2 else 'uef', n=24); hose([(x * .16, y * .16, 1.0), (x * .30, y * .30, .45), (x * .42, y * .42, .24), (x * .60, y * .60, .20), (x * .78, y * .78, .24)], .055); bone(f'Lift_{k + 1}', None, (x, y, z)); bone(f'Attachpoint_{k + 1}', f'Lift_{k + 1}', (x, y, z + .10), use=False); cyl(.24, .5, (x, y, z - .25), 'zinc', lo=True); [beam((x + cos(a) * 1.3, y + sin(a) * 1.3, z - .12), (x - cos(a) * 1.3, y - sin(a) * 1.3, z - .12), .16, .18, 'rust') for a in (45, 135)]
        cyl(r, .12, (x, y, z), m, n=40, bevel=.02); ring(r + .03, .14, .16, (x, y, z), ('yellow', 'team', 'yellow', 'bone')[k], n=44)
        if hi(): g = random.Random(k); [box((.78, .55, .03), (x + cos(b) * 1.28, y + sin(b) * 1.28, z + .065), g.choice(('rust', 'zinc', 'dark', 'rustd')), (0, 0, b + 90 + g.uniform(-9, 9)), .005) for b in (20 + 71 * k, 110 + 64 * k, 235 + 50 * k)]
        [box((1.15, .16, .02), (x, y, z + .085), 'yellow' if k % 2 == 0 else 'bone', (0, 0, 45 + 90 * i + 8 * k), 0, lo=False) for i in range(2)]; ring(.95, .07, .02, (x, y, z + .083), 'yellow' if k % 2 == 0 else 'bone', n=40)
    root()
    # the island: three pumps from three stations, under a little roof
    box((1.9, 2.4, .20), (0, 0, .20), 'bone', bevel=.05); pump((-.42, -.62, .28), 0, 'red', 'bone'); pump((.45, -.25, .28), 20, 'team', 'sera'); pump((-.35, .55, .28), -12, 'yellow', 'aeon'); [strut((x, y, .3), (x, y, 2.95), .07, 'steel') for x, y in ((-.85, -1.05), (.85, -1.05), (-.85, 1.05), (.85, 1.05))]; corrugated(2.5, 3.0, (0, 0, 3.02), 'team', (0, 5, 2), 13, .05); [box((2.5, .06, .24), (0, y, 3.0), 'bone', (0, 5, 0), parent=None) for y in (-1.5, 1.5)]
    # the sign, with the eye in it
    cyl(.13, 6.2, (.0, 1.75, 3.1), 'steel'); bone('Sign', None, (0, 1.75, 5.55)); s = pivot((0, 1.75, 5.55), (0, 0, 8)); panel([(-1.15, -.42), (.55, -.42), (.55, -.70), (1.35, 0), (.55, .70), (.55, .42), (-1.15, .42)], .20, (0, 0, 0), 'yellow', (90, 0, 0), .03, s); panel([(-1.02, -.30), (.62, -.30), (.62, -.42), (1.15, 0), (.62, .42), (.62, .30), (-1.02, .30)], .03, (0, -.11, 0), 'red', (90, 0, 0), .004, s, lo=False); eye(.30, (-.55, -.16, 0), (90, 0, 0), s); [sph(.055, (x, -.14, 0), 'bone', parent=s) for x in (-.02, .22, .46, .70)]; root(); ring(.24, .05, .2, (0, 1.75, 6.2), 'rust')
    # kiosk and clutter
    c = pivot((0, 3.55, .1)); box((1.7, 1.3, 1.5), (0, 0, .78), 'zinc', parent=c, bevel=.03); corrugated(2.0, 1.7, (0, 0, 1.62), 'rust', (7, 0, 0), 10, .04, c); box((.9, .04, .5), (.15, -.66, .95), 'dark', parent=c, lo=False); plate(.6, .5, (.86, 0, .8), 'cybran', (90, 0, 90), .03, c, lo=False)
    [tyre(.42, .24, (-.1 + (i % 2) * .05, -3.7, .22 + i * .23), (0, 0, 30 * i)) for i in range(4)]; drum(.30, .85, (.75, -3.75, .55), 'yellow'); drum(.30, .85, (.45, -3.1, .55), 'rust'); drum(.30, .85, (3.95, .2, .55), 'team'); drum(.30, .85, (-3.9, .25, .55), 'uef'); box((.95, .55, .70), (3.6, -.45, .48), 'red', (0, 0, 75), .03); [box((.03, .5, .16), (3.33, -.38, .28 + i * .2), 'steel', (0, 0, -15), lo=False) for i in range(3)]


# ---------- on the water ----------
def heron():
    """T2 torpedo launcher: a dockside crane that stands in the water and waits. It floats, so 0 is the water."""
    [drum(.48, 1.6, (x, y, .02), m, (90, 0, 0)) for x, y, m in ((-2.0, -1.75, 'rust'), (-2.0, 0, 'team'), (-2.0, 1.75, 'yellow'), (2.0, -1.75, 'yellow'), (2.0, 0, 'rust'), (2.0, 1.75, 'team'))]; q = pivot((0, .95, .58)); planks(4.9, 3.4, 0, 9, 'x', parent=q); [box((1.35, 1.7, .10), (s * 1.78, -1.62, .58), 'steel' if s < 0 else 'rustd', bevel=.02) for s in (-1, 1)]; [beam((x, -2.45, .46), (x, 2.6, .46), .20, .18) for x in (-2.2, -1.3, 1.3, 2.2)]; [tyre(.36, .20, (s * 2.55, y, .42), (0, 90, 0)) for s in (-1, 1) for y in (-1.5, .3, 1.9)]
    # legs
    for sx in (-1, 1):
        for y0, y1 in ((-1.35, -.62), (1.9, 1.0)): beam((sx * 1.75, y0, .6), (sx * .92, y1, 3.0), .20, .22, 'rust'); box((.50, .50, .12), (sx * 1.75, y0, .66), 'steel', lo=False)
        strut((sx * 1.42, -.98, 1.7), (sx * 1.42, 1.48, 1.7), .06, 'rustd'); strut((sx * 1.70, -1.20, .8), (sx * 1.05, 1.08, 2.7), .035, 'steel')
    beam((-1.0, -.62, 2.95), (1.0, -.62, 2.95), .18, .2, 'rust'); beam((-1.0, 1.0, 2.95), (1.0, 1.0, 2.95), .18, .2, 'rust'); ladder((-1.5, 2.15, .65), (-.6, 1.25, 3.1), .36, 9, 'zinc', None, (1, .6, 0))
    bone('Turret', None, (0, .2, 3.08)); t = pivot((0, .2, 3.08)); cyl(1.02, .16, (0, 0, .06), 'dark', parent=t, n=28); disc_teeth(1.08, .08, (0, 0, .02), 'steel', teeth=34, depth=.08, parent=t, lo=False)
    # body: the crane's house
    box((1.7, 2.3, 1.05), (0, .35, .70), 'rust', parent=t, bevel=.05); wedge([(-.95, 1.2), (1.6, 1.2), (1.35, 1.75), (-.70, 1.75)], 1.8, (0, .1, .0), 'team', bevel=.03, parent=t); [box((.05, .5, .42), (s * .87, -.35, .85), 'dark', parent=t, lo=False) for s in (-1, 1)]; plate(.8, .6, (.87, .75, .65), 'uef', (90, 0, 90), .04, t, lo=False); plate(.7, .5, (-.87, .7, .65), 'cybran', (90, 0, -90), .04, t, lo=False); cube_scrap(.85, (0, 1.85, .60), t); pipe(.12, .9, (.55, 1.0, 2.05), 'dark', (-6, 0, 0), t)
    # neck and head
    n0, n1, n2 = Vector((0, -.70, 1.45)), Vector((0, -.05, 3.35)), Vector((0, -1.75, 4.25)); jib(n0 + Vector((0, .1, 0)), n1, .46, 'yellow', 'rust', 5, .055, t); jib(n1, n2, .40, 'yellow', 'rust', 5, .05, t); cyl(.20, .66, n1, 'dark', (0, 90, 0), parent=t); cyl(.24, .62, n0, 'dark', (0, 90, 0), parent=t); [strut(n1 + Vector((s * .12, .1, .1)), (s * .3, 1.2, 1.75), .028, 'dark', parent=t, lo=True, n=4) for s in (-1, 1)]
    h = pivot(n2, (24, 0, 0), t); box((.50, .72, .44), (0, -.10, .05), 'steel', parent=h, bevel=.05); [eye(.15, (.27, -.10, .10), (90, 0, 90), h)]; plate(.4, .30, (-.27, -.1, .08), 'team', (90, 0, -90), .03, h, lo=False); [wedge([(-1.75, a), (-.42, b), (-.42, c)], .22, (0, 0, 0), 'yellow', bevel=.015, parent=h) for a, b, c in ((-.10, .02, .24), (-.16, -.22, -.02))]; panel([(-.10, .25), (.10, .25), (.02, .95), (-.06, .98)], .03, (0, .0, .24), 'team', (12, 0, 0), .004, h, lo=True)
    tip = Vector((0, .2, 3.08)) + n2 + Vector((0, -1.25, -.72)); strut(tip + Vector((0, 0, .1)), tip + Vector((0, 0, -2.35)), .024, 'dark', lo=True, n=4); hook(tip + Vector((0, 0, -2.4)), .16); torpedo(tip + Vector((0, 0, -2.98)), (90, 0, 0), 'team', None, 1.5, .21); [hose([tip + Vector((0, 0, -2.62)), tip + Vector((0, s * .25, -2.80)), tip + Vector((0, s * .42, -3.0))], .022, 'rope') for s in (-1, 1)]
    # four tubes under it, over the bow
    f = pivot((0, .15, 1.75), (108, 0, 0)); box((1.95, .14, 1.4), (0, .26, .1), 'rustd', parent=f, bevel=.02)
    aim = Euler((R(18), 0, 0)).to_matrix()
    for i, m in enumerate(('bone', 'yellow', 'zinc', 'rust')): x = -.72 + i * .48; bone('Turret'); pipe(.225, 2.0, (x, 0, .30), ('steel', 'dark', 'rustd', 'uef')[i], parent=f); ring(.26, .05, .10, (x, 0, 1.24), 'rust', parent=f); at = Vector((0, .15, 1.75)) + aim @ Vector((x, -1.25, 0)); bone(f'Turret_Muzzle_{i + 1}', 'Turret', at + aim @ Vector((0, -.2, 0)), (18, 0, 0), use=False); bone(f'Torpedo_{i + 1}', 'Turret', at); sph(.17, (x, 0, 1.25), m, (1, 1, .9), parent=f); cyl(.045, .10, (x, 0, 1.44), 'dark', parent=f)
    bone('Turret'); [strut((s * .9, .15, 1.85), (s * .95, .2, 2.95), .06, 'steel') for s in (-1, 1)]; root(); [torpedo((-.62 + .5 * i, 1.75, .86), (90, 0, 90 + 4 * i), m, None, 1.2, .19) for i, m in ((0, 'bone'),)]; drum(.26, .74, (1.0, 2.05, 1.0), 'rust'); strut((2.2, 2.35, .6), (2.2, 2.35, 3.0), .04, 'wood', lo=True); rag((2.2, 2.35, 2.75), .6, rot=(90, 0, 30))


def harbourmaster():
    """T2 sonar: a diver's helmet the size of a van, and the Diving Bell beside it. It floats, so 0 is the water."""
    bone('Raft', None, (0, 0, 0)); [drum(.38, 1.15, (cos(a) * 1.42, sin(a) * 1.42, .04), m, (90, 0, a)) for a, m in ((22, 'rust'), (67, 'yellow'), (112, 'team'), (157, 'rustd'), (202, 'rust'), (247, 'team'), (292, 'zinc'), (337, 'yellow'))]; ring(1.80, 1.0, .10, (0, 0, .48), 'wood', n=16, lo=hi()); None if hi() else cyl(1.80, .10, (0, 0, .48), 'wood', lo=True, lon=16); ring(1.83, .10, .18, (0, 0, .48), 'rustd', n=16)
    # shoulders, neck and helmet
    bone('Helmet', None, (0, 0, .52)); h = pivot((0, 0, .52)); lathe([(1.36, 0), (1.34, .14), (1.12, .34), (.86, .50), (.80, .62)], (0, 0, 0), 'copper', parent=h, n=40); ring(1.40, .12, .12, (0, 0, .06), 'steel', parent=h, n=40, lo=True); bolts(1.33, 18, (0, 0, .15), .05, parent=h); ring(.92, .14, .16, (0, 0, .64), 'zinc', parent=h, n=36, lo=True); bolts(.86, 14, (0, 0, .74), .035, parent=h)
    lathe([(.80, 0), (.98, .22), (1.05, .55), (1.0, .88), (.82, 1.18), (.50, 1.40), (0, 1.50)], (0, 0, .72), 'copper', parent=h, n=40, lon=14)
    for a, r in ((0, .40), (88, .30), (-88, .30)):
        q = pivot((0, 0, 1.28), (0, 0, a), h); ring(r * 1.34, r * .34, .20, (0, -1.02, 0), 'zinc', (90, 0, 0), parent=q, n=32, lo=True); bolts(r * 1.20, 10, (0, -1.13, 0), .035, (90, 0, 0), q)
        if a == 0: eye(.30, (0, -1.04, 0), (90, 0, 0), q); [strut((x, -1.22, -.40), (x, -1.22, .40), .028, 'steel', parent=q) for x in (-.17, .17)]
        else: cyl(r, .06, (0, -1.03, 0), 'hole', (90, 0, 0), parent=q, bevel=0); [strut((x, -1.13, -r), (x, -1.13, r), .024, 'steel', parent=q) for x in (-.14, 0, .14)]; [strut((-r, -1.13, z), (r, -1.13, z), .024, 'steel', parent=q) for z in (-.13, .13)]
    q = pivot((0, 0, 1.98), (-38, 0, 0), h); ring(.30, .08, .12, (0, -.40, .16), 'zinc', (56, 0, 0), parent=q); cyl(.22, .05, (0, -.40, .16), 'hole', (56, 0, 0), parent=q, bevel=0, lo=False); hose([(.30, .85, 1.7), (.45, 1.35, 1.9), (.8, 1.65, 1.2), (1.1, 1.5, .1)], .10, 'rubber', h); cyl(.17, .3, (.28, .84, 1.70), 'zinc', (70, 0, -18), parent=h); q = pivot((-.62, -.62, 1.65), (52, 0, -45), h); plate(.5, .42, (0, 0, .10), 'team', (0, 0, 0), .04, q, lo=False); q = pivot((.52, .62, 1.75), (50, 0, 140), h); plate(.5, .40, (0, 0, .08), 'uef', (0, 0, 10), .04, q, lo=False)
    # a mast off the top of it, and lamps' worth of aerials
    cyl(.28, .10, (0, .15, 2.66), 'dark'); bone('Mast', 'Helmet', (0, .15, 2.62)); lattice((0, .15, 2.62), 1.9, .36, .18, 'yellow', 'rust', 4 if hi() else 2, .03); d = pivot((0, .15, 4.55)); strut((0, 0, 0), (0, 0, .7), .03, 'steel', parent=d, lo=True); [strut((-.45 + .1 * i, 0, .15 + .17 * i), (.45 - .1 * i, 0, .15 + .17 * i), .018, 'zinc', parent=d, lo=True, n=4) for i in range(3)]; rag((0, .15, 5.15), .5, rot=(90, 0, 20))
    # the bell, over the side on a davit
    bone('Raft'); c = pivot((1.55, -.75, .5)); strut((0, .45, 0), (.15, .35, 2.35), .08, 'rust', parent=c); hose([(.15, .35, 2.3), (.25, .20, 2.75), (.55, -.05, 2.85), (.85, -.25, 2.62)], .075, 'rust', c, lo=True); chain((.85, -.25, 2.60), (.85, -.25, 2.0), .05, parent=c); bone('Bell', 'Raft', (2.40, -1.0, 1.22)); chain((.85, -.25, 2.30), (.85, -.25, 1.55), .05, parent=c); b = pivot((.85, -.25, .72), parent=c); lathe([(.50, 0), (.46, .10), (.42, .42), (.34, .66), (.16, .80), (0, .84)], (0, 0, 0), 'copper', parent=b, n=28); ring(.53, .08, .12, (0, 0, .02), 'steel', parent=b, lo=True); ring(.17, .05, .08, (0, -.42, .38), 'steel', (84, 0, 0), parent=b); cyl(.13, .04, (0, -.42, .38), 'hole', (84, 0, 0), parent=b, bevel=0, lo=False)
    # a winch with hydrophones on it
    bone('Raft'); bone('Light', None, (0, 0, 0), use=False); w = pivot((-1.45, .75, .55), (0, 0, 35)); [wedge([(-.30, 0), (.30, 0), (.08, .55), (-.08, .55)], .07, (s * .42, 0, 0), 'yellow', parent=w) for s in (-1, 1)]; cyl(.26, .74, (0, 0, .48), 'rope', (0, 90, 0), parent=w); [cyl(.36, .05, (s * .36, 0, .48), 'rust', (0, 90, 0), parent=w) for s in (-1, 1)]; [sph(.13, (-1.86 - .06 * i, -.15 - .34 * i, .66), 'red' if i % 2 else 'bone') for i in range(3)]; [tyre(.32, .17, (cos(a) * 1.92, sin(a) * 1.92, .36), (90, 0, a + 90)) for a in (60, 125, 200, 262)]


def handarm(n, at, yaw, L1, L2, z, m1, m2, tool):
    """A long arm: shoulder, elbow, wrist, and something in its hand. Its bones face the way it reaches."""
    q = pivot(at, (0, 0, yaw)); there = Matrix.Translation(at) @ Matrix.Rotation(R(yaw), 4, 'Z'); e, w = Vector((0, -L1 * .62, L1 * .78)), Vector((0, -L1 * .62 - L2 * .86, L1 * .78 + z)); face = (0, 0, yaw)
    bone(f'Arm_{n}', None, at, face); cyl(.17, .34, (0, 0, 0), 'dark', (0, 90, 0), parent=q); [beam((s * .10, 0, 0), e + Vector((s * .10, 0, 0)), .06, .16, m1, q) for s in (-1, 1)]; hose([(0, .1, .1), e * .5 + Vector((0, .22, .12)), e + Vector((.0, .12, .12))], .028, 'rubber', q)
    bone(f'Arm_{n}_Elbow', f'Arm_{n}', there @ e, face); cyl(.15, .32, e, 'dark', (0, 90, 0), parent=q); beam(e, w, .11, .14, m2, q); hose([e + Vector((0, .12, .12)), e.lerp(w, .5) + Vector((.08, 0, .2)), w], .028, 'rubber', q); cyl(.10, .24, w, 'steel', (0, 90, 0), parent=q)
    if tool == 'claw': claw(w + Vector((0, -.04, -.08)), 1.15, 4, (0, 0, 20), 1, q); tip = w + Vector((0, -.04, -.6))
    elif tool == 'torch': g = pivot(w, (30, 0, 0), q); cyl(.07, .55, (0, 0, -.25), 'copper', parent=g); cyl(.045, .20, (0, 0, -.60), 'steel', r2=.02, rot=(180, 0, 0), parent=g); sph(.05, (0, 0, -.72), 'torch', parent=g); tip = w + Euler((R(30), 0, 0)).to_matrix() @ Vector((0, 0, -.74))
    elif tool == 'saw': wedge([(-.40, .02), (.40, .02), (.28, .34), (-.28, .34)], .10, w + Vector((0, -.06, -.16)), 'yellow', parent=q, bevel=.02); tip = w + Vector((0, -.06, -.66)); bone('Saw', f'Arm_{n}_Elbow', there @ (w + Vector((0, -.06, -.22))), face); g = pivot(w + Vector((0, -.06, -.22)), (0, 90, 0), q); disc_teeth(.46, .05, (0, 0, .0), 'steel', teeth=22, depth=.12, parent=g, lot=14); cyl(.12, .2, (0, 0, .06), 'red', parent=g)
    bone(f'Arm_{n}_Tip', f'Arm_{n}_Elbow', there @ tip, use=False)


def oldhand():
    """Engineering station: a tool chest with three arms. It builds, mends and salvages whatever's in reach."""
    cyl(1.62, .14, (0, 0, .07), 'dark', n=8, lon=8); [box((.8, .7, .06), (cos(a) * 1.0, sin(a) * 1.0, .16), m, (0, 0, a), lo=False) for a, m in ((20, 'steel'), (95, 'rust'), (170, 'zinc'), (250, 'rustd'), (320, 'steel'))]
    # the chest
    b = pivot((0, .10, .16)); box((1.50, 1.10, 1.16), (0, 0, .62), 'red', parent=b, bevel=.04); [box((1.34, .05, h - .04), (0, -.56, z), 'red' if i != 1 else 'team', parent=b, bevel=.015, lo=False) for i, (z, h) in enumerate(((.24, .34), (.55, .26), (.80, .22), (1.02, .20)))]; [box((.60, .05, .04), (0, -.61, z), 'zinc', parent=b, lo=False) for z in (.32, .60, .84, 1.05)]; d = pivot((0, -.74, .24), parent=b); box((1.30, .40, .26), (0, 0, 0), 'red', parent=d, bevel=.015); [cyl(.045, 1.0, (-.05 + .1 * i, -.02 + .06 * i, .16), m, (0, 90, 6 * i), parent=d) for i, m in enumerate(('zinc', 'steel', 'yellow'))]; box((1.62, 1.22, .08), (0, 0, 1.24), 'steel', parent=b, bevel=.02); plate(.5, .6, (-.77, 0, .6), 'uef', (90, 0, -90), .03, b, lo=False); plate(.5, .6, (.77, .05, .62), 'cybran', (90, 0, 90), .03, b, lo=False)
    # column: an old pillar drill, still with its drill
    t = pivot((0, .22, 1.44)); cyl(.40, .20, (0, 0, .08), 'dark', parent=t); disc_teeth(.48, .07, (0, 0, .05), 'steel', teeth=24, depth=.1, parent=t, lo=False); cyl(.17, 2.1, (0, 0, 1.1), 'zinc', parent=t); box((.50, .72, .58), (0, -.10, 2.05), 'team', parent=t, bevel=.06); cyl(.26, .30, (0, .12, 2.48), 'rust', parent=t); eye(.18, (0, -.48, 2.08), (90, 0, 0), t); box((.44, .20, .05), (0, -.50, 2.32), 'dark', (12, 0, 0), parent=t, lo=False); w = pivot((.32, -.05, 1.98), (0, 90, 0), t); ring(.26, .04, .05, (0, 0, .04), 'yellow', parent=w, lo=True); [box((.46, .03, .03), (0, 0, .04), 'yellow', (0, 0, 60 * i), parent=w) for i in range(3)]; cyl(.27, .22, (0, 0, .62), 'yellow', parent=t); cyl(.25, .20, (0, 0, 1.18), 'rust', parent=t); cyl(.24, .18, (0, 0, .92), 'dark', parent=t)
    # a vice, tyres and what it's working on
    q = pivot((.48, -.30, 1.48)); box((.30, .16, .22), (0, 0, .06), 'uef', parent=q, bevel=.02); box((.30, .10, .22), (0, -.20, .06), 'uef', parent=q, bevel=.02); strut((0, -.42, .02), (0, .1, .02), .03, 'zinc', parent=q); strut((-.12, -.40, .02), (.12, -.40, .02), .018, 'zinc', parent=q); drum(.22, .62, (1.12, .82, .45), 'yellow'); [tyre(.34, .19, (-1.10, .82, .24 + i * .18), (0, 0, 30 * i)) for i in range(3)]; heap((.55, .5), .36, (1.10, -.95, .12), 10, .2, 1)
    for n, (x, y, z, *how) in enumerate(((.10, -.28, .66, 34, 1.75, 1.45, -.62, 'yellow', 'rust', 'claw'), (-.24, -.12, 1.18, -62, 1.55, 1.40, -.95, 'team', 'steel', 'saw'), (.08, .28, .92, 158, 1.60, 1.35, -.70, 'rust', 'yellow', 'torch'))): handarm(n + 1, Vector((x, y + .22, z + 1.44)), *how)


def pigeon():
    """What the Pigeon Loft fires, lying along its flight."""
    missile((0, .40, 0), (90, 0, 0))


S = 1 / 2.1
# as buildings.py's BUILDINGS
BUILDINGS = {
    'RCB1104': (crucible, S, 0, 1024, dict(far=320)),
    'RCB1201': (stoker, S, 0, 2048, dict(far=1100, reach=1.6)),
    'RCB1202': (wildcat, S, 0, 1024, dict(far=520)),
    'RCB2108': (pigeonloft, S, 0, 1024, dict(far=420, without=['Pigeon_6'])),
    'RCB2204': (belfry, S, 0, 1024, dict(far=460, pose={'Turret_Barrel': (-52, 0, 0)})),
    'RCB2205': (heron, S, 0, 1024, dict(far=560)),
    'RCB2301': (yarddog, S, 0, 1024, dict(far=420)),
    'RCB2303': (steeplejack, S, 0, 1024, dict(far=480, pose={'Turret_Barrel': (-38, 0, 0)})),
    'RCB3201': (bothears, S, 0, 1024, dict(far=420)),
    'RCB3202': (harbourmaster, S, 0, 1024, dict(far=520)),
    'RCB4201': (barber, S, 0, 1024, dict(far=380, pose={'Turret_Barrel': (-26, 0, 0)})),
    'RCB4202': (brolly, S, 0, 1024, dict(far=700)),
    'RCB4203': (racket, S, 0, 1024, dict(far=560)),
    'RCB5202': (pitstop, S, 0, 2048, dict(far=900, reach=1.4)),
    'RCB0104': (oldhand, S, 0, 1024, dict(far=420)),
}
PROJECTILES = {'RCPigeon01': (pigeon, S, 0, 256)}
ALL = {f.__name__: f for f, *_ in [*BUILDINGS.values(), *PROJECTILES.values()]}
