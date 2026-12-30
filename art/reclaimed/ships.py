"""The Reclaimed's ships, from kit.py's parts. 2.1 kit units are one of the game's. Forward is -Y, up is +Z, +X is the
ship's left, and the water is at 0.
"""
from kit import *
import kit
from tier2_buildings import UP, cos, hi, ladder, lathe, sin

BACK = (0, 0, 180)      # a marker that points backwards


def hull(rows, m, deck='wood', n=None):
    """Sections [(y, half width at the deck, at the water, at the keel, height of the deck, depth)], bow to stern."""
    bm = bmesh.new(); dk = bmesh.new(); g = []; d = []
    for y, a, b, c, z, k in rows:
        half = [(a, z), (a * .99, z * .55), (b, 0), ((b + c) / 2 * 1.06, k * .6), (c, k)]
        g.append([bm.verts.new((x, y, h)) for x, h in half] + [bm.verts.new((-x, y, h)) for x, h in reversed(half)])
        d.append([dk.verts.new((s * a * .96, y, z - .015)) for s in (1, -1)])
    w = len(g[0])
    for p, q in zip(g, g[1:]):
        for i in range(w - 1): bm.faces.new((p[i], p[i + 1], q[i + 1], q[i]))
    for r in (g[0], g[-1]): bm.faces.new(r)
    for p, q in zip(d, d[1:]): dk.faces.new((p[0], p[1], q[1], q[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(dk, faces=dk.faces)
    for f in dk.faces:
        if f.normal.z < 0: f.normal_flip()
    kit._add(bm, m); return kit._add(dk, deck)


def flank(rows, y, up):
    """Where the hull's side is, `up` of the way from the water to the deck."""
    for p, q in zip(rows, rows[1:]):
        if p[0] <= y <= q[0]:
            t = (y - p[0]) / (q[0] - p[0]); a, b, z = (p[k] + (q[k] - p[k]) * t for k in (1, 2, 4)); return b + (a - b) * min(1, up * 1.6), z * up


def patch(rows, y, up, w, h, m, s=1, tilt=0, t=.045):
    """A plate riveted to the side of the hull, round its curve."""
    x0, z0 = flank(rows, y - w / 2, up); x1, z1 = flank(rows, y + w / 2, up); a = math.degrees(math.atan2(x1 - x0, w))
    q = pivot((s * (x0 + x1) / 2, y, (z0 + z1) / 2), (0, 0, -s * a)); return plate(w, h, (s * .015, 0, 0), m, (90 + tilt, 0, 90) if s > 0 else (90 + tilt, 0, -90), t, q)


def bent(r, at, y0, y1, a0, a1, m, t=.035, skew=.03):
    """A plate that lies round a tank lying along Y. Angles from the top, towards +X."""
    n = 10 if hi() else 3; bm = bmesh.new(); rows = []
    for i in range(n + 1):
        a = R(a0 + (a1 - a0) * i / n); s = skew * (i / n - .5); rows.append([bm.verts.new((math.sin(a) * k, y + s, math.cos(a) * k)) for k in (r, r + t) for y in (y0, y1)])
    for p, q in zip(rows, rows[1:]):
        for a, b in ((2, 3), (0, 2), (3, 1)): bm.faces.new((p[a], p[b], q[b], q[a]))
    for e in (rows[0], rows[-1]): bm.faces.new((e[0], e[1], e[3], e[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); kit._add(bm, m, at, smooth=True)
    for a in (a0 + (4 if a1 > a0 else -4), a1 - (4 if a1 > a0 else -4)):
        for i in range(4): y = y0 + (y1 - y0) * (.1 + .8 * i / 3); sph(.022, Vector(at) + Vector((math.sin(R(a)) * (r + t), y, math.cos(R(a)) * (r + t))), 'steel', lo=False)


FRIGATE = [(-5.0, .10, .04, .02, 1.22, -.10), (-4.5, .46, .22, .06, 1.13, -.34), (-3.7, .86, .60, .20, 1.02, -.50), (-2.6, 1.10, .94, .55, .92, -.55), (-1.0, 1.18, 1.08, .75, .84, -.55), (1.2, 1.18, 1.08, .75, .82, -.55), (2.6, 1.12, 1.00, .65, .86, -.50), (3.35, 1.02, .88, .45, .92, -.30)]


GUN = 1.14                          # how high the Mudlark's turret stands
SHAFT, WHEEL = (4.28, .62), 1.02    # its paddle wheel: where the shaft is (y, z), and how big it is
CRANK, ROD, CROSS = .40, 3.0, 1.02  # its cranks and rods, and how high the cylinders are


def crank(s, turn=0):
    """Where the crank of one side is, from the shaft. The two are a quarter turn apart."""
    a = (35 if s > 0 else 125) + turn; return Vector((0, sin(a) * CRANK, cos(a) * CRANK))


def rod_reach(p):
    """How far in front of the crank its rod goes into the cylinder."""
    return math.sqrt(ROD ** 2 - (SHAFT[1] + p.z - CROSS) ** 2)


def mudlark():
    """T1 frigate: a river steamer with a wheel at the back, a tank's turret on the front and the top deck of a bus for a bridge."""
    H = FRIGATE; hull(H, 'rustd', 'wood')
    for s in (-1, 1):       # rubbing strake, rail and what's been riveted on since
        pts = [(s * (flank(H, y, 1)[0] + .02), y, flank(H, y, 1)[1] + .02) for y in (-4.95, -4.4, -3.7, -2.6, -1, 1.2, 2.6, 3.3)]; hose(pts, .055, 'steel', lo=True)
        hose([(s * (flank(H, y, .42)[0] + .02), y, flank(H, y, .42)[1]) for y in (-4.3, -3.6, -2.6, -1, 1.2, 2.6, 3.3)], .04, 'rust')
    for y, up, w, h, m, s, tl in ((-3.35, .62, 1.25, .56, 'uef', 1, 3), (-1.75, .60, 1.5, .52, 'team', 1, 0), (.1, .58, 1.3, .46, 'zinc', 1, -2), (1.9, .60, 1.4, .50, 'yellow', 1, 2), (-3.2, .62, 1.0, .50, 'yellow', -1, -3), (-1.9, .60, 1.3, .54, 'dark', -1, 2), (-.3, .60, 1.4, .48, 'team', -1, 0), (1.35, .58, 1.2, .50, 'rust', -1, 3), (2.6, .62, .8, .46, 'bone', -1, -2)): patch(H, y, up, w, h, m, s, tl)
    # a snow plough for a bow
    for s, m in ((1, 'yellow'), (-1, 'red')):
        q = pivot((0, -5.12, .62), (0, 0, s * 33)); panel([(0, -.62), (s * 1.10, -.36), (s * 1.16, .38), (0, .52)], .07, (s * .02, .02, 0), m, (90, 0, 0), .01, q); [box((.10, .03, .62), (s * (.28 + .30 * i), -.03, -.05), 'dark', (0, s * 24, 0), .004, q, lo=False) for i in range(3)]
        strut((s * .70, .02, .20), (s * .30, .62, .30), .05, 'steel', parent=q)
    cyl(.055, 1.28, (0, -5.16, .54), 'steel')
    # the gun: somebody's tank, with the hull left behind
    t = pivot((0, -3.0, .98)); cyl(.66, .22, (0, 0, .06), 'dark', parent=t, n=36); [box((.32, .20, .15), (cos(a) * .92, sin(a) * .92 + .02, .06), 'canvas', (0, 0, a + 90), .06, t) for a in (205, 232, 259, 286, 313, 340)]
    bone('Turret', None, (0, -3.0, GUN)); t = pivot((0, -3.0, GUN)); ring(.70, .10, .10, (0, 0, .05), 'steel', parent=t, n=36, lo=True)
    wedge([(-.62, .10), (.60, .10), (.66, .32), (.40, .56), (-.34, .56), (-.70, .30)], .98, (0, 0, 0), 'uef', parent=t, bevel=.04); [wedge([(-.52, .12), (.52, .12), (.40, .46), (-.30, .46)], .12, (s * .55, 0, 0), m, parent=t, bevel=.02) for s, m in ((1, 'zinc'), (-1, 'rust'))]
    kept = [(.22, .10, (.20, .16, .60), 'team'), (.10, .06, (-.24, .06, .58), 'dark')]; [cyl(*k, parent=t) for k in kept]; strut((-.34, .46, .5), (-.34, .54, 1.35), .014, 'dark', parent=t); box((.52, .28, .22), (0, .74, .34), 'wood', (0, 0, 3), .02, t); [strut((x, .60, .22), (x, .88, .50), .018, 'steel', parent=t) for x in (-.2, .2)]
    bone('Turret_Barrel', 'Turret', (0, -3.62, GUN + .33)); cyl(.17, .44, (0, -.70, .33), 'dark', (90, 0, 0), parent=t); pipe(.105, 1.55, (0, -1.50, .33), 'steel', (90, 0, 0), t); ring(.15, .05, .26, (0, -2.16, .33), 'rust', (90, 0, 0), parent=t); ring(.13, .03, .10, (0, -1.24, .33), 'yellow', (90, 0, 0), parent=t)
    bone('Turret_Muzzle', 'Turret_Barrel', (0, -5.30, GUN + .33), use=False); kit.root()
    # deckhouse: sheds, one after another
    c = pivot((0, .15, .84)); box((1.72, 3.5, .92), (0, .1, .46), 'bone', parent=c, bevel=.03); [box((.03, .44, .30), (s * .87, y, .56), 'lit', parent=c, bevel=0) for s in (-1, 1) for y in (-1.25, -.55, .15, 1.55)]; [box((.05, .52, .05), (s * .875, y, z), 'dark', parent=c, bevel=0, lo=False) for s in (-1, 1) for y in (-1.25, -.55, .15, 1.55) for z in (.40, .72)]; [box((.05, .035, .30), (s * .88, y, .56), 'dark', parent=c, bevel=0, lo=False) for s in (-1, 1) for y in (-1.25, -.55, .15, 1.55)]
    [box((.05, .50, .74), (s * .87, .90, .40), m, parent=c) for s, m in ((1, 'red'), (-1, 'wood'))]; corrugated(2.06, 3.8, (0, .1, .97), 'zinc', (0, 2, 0), 10, .03, c); plate(.9, .7, (.35, 1.45, 1.02), 'rust', (0, 2, 8), .03, c); plate(.7, .6, (-.5, -.1, 1.01), 'team', (0, 2, -5), .03, c)
    # the bridge: the front of a bus's top deck
    b = pivot((.28, -1.05, 1.86), (0, 0, 4)); box((1.22, 1.55, .20), (0, 0, .10), 'red', parent=b, bevel=.04); box((1.16, 1.48, .44), (0, .02, .40), 'hole', parent=b, bevel=.05); [box((.07, .07, .46), (x, y, .40), 'red', parent=b) for x in (-.56, .56) for y in (-.70, -.22, .26, .72)]; box((.05, .06, .46), (0, -.72, .40), 'red', parent=b); box((1.26, 1.60, .10), (0, .02, .66), 'red', parent=b, bevel=.045); box((1.05, 1.3, .06), (0, .04, .73), 'team', parent=b, bevel=.03)
    box((.70, .05, .17), (0, -.80, .66), 'dark', parent=b, bevel=.01); box((.60, .02, .11), (0, -.83, .66), 'lit', parent=b, bevel=0, lo=False); eye(.20, (-.30, -.78, .38), (90, 0, 0), b); [strut((s * .70, -.62, .36), (s * .70, -.62, .62), .02, 'dark', parent=b) for s in (-1, 1)]; [box((.04, .12, .18), (s * .73, -.62, .50), 'zinc', parent=b) for s in (-1, 1)]
    # the funnel, a bit bent, and its wires
    f = pivot((-.42, .10, 1.82), (0, -4, 0)); cyl(.30, .24, (0, 0, .06), 'dark', parent=f); cyl(.205, 2.0, (0, 0, 1.05), 'rust', parent=f, n=26); ring(.225, .04, .34, (0, 0, 1.40), 'team', parent=f, n=28, lo=True); ring(.222, .03, .10, (0, 0, 1.64), 'yellow', parent=f, n=28); lathe([(.21, 2.0), (.33, 2.20), (.35, 2.34), (.27, 2.36), (.17, 2.1)], (0, 0, 0), 'rustd', parent=f, n=24); [strut((0, 0, 1.75), p, .012, 'dark', parent=f) for p in ((-.45, -1.0, 0), (-.45, 1.2, 0), (.9, .8, -.05))]; pipe(.05, 1.1, (.27, .08, .75), 'copper', parent=f); sph(.075, (.27, .08, 1.34), 'copper', parent=f)
    # radar on a pole
    m = pivot((.38, .62, 1.82)); lattice((0, 0, 0), 1.75, .36, .20, 'yellow', 'rust', 4, .028, m); bone('Dish', None, (.38, .62, 3.62)); r = pivot((0, 0, 1.80), (0, 0, 38), m); cyl(.07, .3, (0, 0, .08), 'dark', parent=r); dish(.42, (0, -.08, .34), 'zinc', (64, 0, 0), .32, r); strut((0, .1, .25), (0, .1, 1.0), .014, 'steel', parent=r); [strut((-.20 + .05 * i, .1, .62 + .12 * i), (.20 - .05 * i, .1, .62 + .12 * i), .012, 'zinc', parent=r) for i in range(3)]
    # two downpipes that shoot at aircraft
    bone('AA_Turret', None, (-.02, 1.55, 1.84)); a = pivot((-.02, 1.55, 1.84)); cyl(.34, .14, (0, 0, .07), 'dark', parent=a); box((.44, .42, .30), (0, 0, .28), 'yellow', parent=a, bevel=.03); bone('AA_Barrel', 'AA_Turret', (-.02, 1.55, 2.26)); g = pivot((0, 0, .42), (0, 0, 0), a); cyl(.12, .62, (0, 0, 0), 'steel', (0, 90, 0), parent=g)
    for x, k in ((-.20, 1.10), (.20, 1.28)): pipe(.062, k, (x, -k / 2 - .02, .02), 'copper' if x < 0 else 'zinc', (90, 0, 0), g); ring(.085, .02, .06, (x, -k * .62, .02), 'dark', (90, 0, 0), parent=g); box((.13, .30, .16), (x, .14, .02), 'rust', parent=g)
    cyl(.17, .15, (.38, .12, .02), 'dark', (0, 90, 0), parent=g)
    for i, (x, k) in enumerate(((-.20, 1.10), (.20, 1.28))): bone(f'AA_Muzzle_{i + 1}', 'AA_Barrel', (x - .02, 1.53 - k, 2.28), use=False)
    kit.root()
    # the wheel, and the rods that turn it. walk.py goes by the same numbers
    y, z = SHAFT; bone('Wheel', None, (0, y, z)); w = pivot((0, y, z))
    for s in (-.72, 0, .72):
        ring(WHEEL * .90, .06, .06, (s, 0, 0), 'rust', (0, 90, 0), parent=w, n=36, lo=s != 0); [strut((s, 0, 0), (s, sin(a) * WHEEL * .92, cos(a) * WHEEL * .92), .032, 'rust' if s else 'steel', parent=w, lo=s != 0) for a in range(0, 360, 36)]
    for i, a in enumerate(range(0, 360, 36)): box((1.72, .07, .34), (0, sin(a) * WHEEL * .90, cos(a) * WHEEL * .90), ('wood', 'wood', 'team', 'wood', 'zinc', 'wood', 'wood', 'red', 'wood', 'wood')[i], (-a, 0, 0), .01, w)
    cyl(.10, 2.2, (0, 0, 0), 'steel', (0, 90, 0), parent=w)
    for s, side in ((-1, 'Right'), (1, 'Left')):
        p = crank(s); bone('Wheel'); strut((s * 1.13, y, z), (s * 1.13, y + p.y, z + p.z), .055, 'steel')
        kit.root(); beam((s * .98, 2.9, .78), (s * .98, 4.5, .62), .16, .22, 'rustd'); box((.22, .40, .30), (s * .98, y, z), 'dark', bevel=.02)
        cyl(.17, 1.14, (s * 1.18, 1.42, CROSS), 'copper' if s > 0 else 'rust', (90, 0, 0)); [ring(.19, .04, .07, (s * 1.18, yy, CROSS), 'steel', (90, 0, 0), lo=False) for yy in (.94, 1.94)]
        a = Vector((s * 1.22, y + p.y, z + p.z)); bone(f'Rod_{side}', None, a); beam(a, (s * 1.22, y + p.y - rod_reach(p), CROSS), .07, .11, 'zinc'); cyl(.10, .10, a, 'dark', (0, 90, 0))
    kit.root()
    q = pivot((0, 3.55, 1.60), (-14, 0, 0)); corrugated(1.96, 1.0, (0, .3, .10), 'rust', (0, 0, 90), 6, .03, q); [strut((s * .85, 3.2, .92), (s * .85, 3.35, 1.60), .035, 'steel') for s in (-1, 1)]
    # odds and ends
    [tyre(.27, .15, (s * (flank(H, yy, .62)[0] + .10), yy, flank(H, yy, .5)[1]), (90, 0, 90)) for s, yy in ((1, -2.55), (1, -.75), (1, 1.05), (-1, -2.55), (-1, .55), (-1, 2.0))]; [strut((s * (flank(H, yy, .62)[0] + .08), yy, flank(H, yy, .5)[1] + .2), (s * flank(H, yy, 1)[0], yy, flank(H, yy, 1)[1]), .014, 'rope') for s, yy in ((1, -2.55), (1, -.75), (1, 1.05), (-1, -2.55), (-1, .55), (-1, 2.0))]
    q = pivot((-1.02, -3.95, .78), (0, 0, -30)); strut((0, 0, -.1), (0, 0, .48), .035, 'dark', parent=q); hose([(-.24, 0, .10), (-.14, 0, -.10), (0, 0, -.14), (.14, 0, -.10), (.24, 0, .10)], .04, 'dark', q); drum(.17, .42, (.80, 2.35, 1.08), 'yellow'); drum(.17, .42, (.45, 2.55, 1.09), 'team', (0, 0, 40)); junk(9, (.7, .5), (-.62, 2.55, .90), .10)
    strut((.0, 3.12, .9), (.0, 3.3, 2.6), .025, 'dark', lo=True); rag((0, 3.29, 2.45), .55, rot=(90, 0, 70)); strut((0, -4.55, 1.1), (0, -4.62, 1.75), .02, 'steel', lo=False); sph(.06, (0, -4.62, 1.78), 'red', lo=False)
    bone('Smoke', None, (-.58, .10, 4.15), UP, use=False); bone('Wake_Front_Left', None, (.55, -4.3, 0), use=False); bone('Wake_Front_Right', None, (-.55, -4.3, 0), use=False); bone('Wake_Back', None, (0, 5.0, 0), use=False); bone('AttachPoint', None, (0, 0, 1.0), use=False)


def gudgeon():
    """T1 submarine: a railway tank wagon that's left the rails. It has kept its buffers."""
    r, z = .60, .02
    b = pivot((0, 0, z), (90, 0, 0)); cyl(r, 3.1, (0, 0, .05), 'rust', parent=b, n=40, bevel=.01); lathe([(r, 0), (r * .97, .16), (r * .84, .36), (r * .58, .53), (r * .26, .62), (0, .64)], (0, 0, 1.60), 'yellow', parent=b, n=40)
    lathe([(r, 0), (r * .96, .22), (r * .80, .55), (r * .56, .90), (r * .30, 1.16), (r * .20, 1.24), (0, 1.25)], (0, 0, -1.50), 'rustd', (180, 0, 0), parent=b, n=40)
    [ring(r + .025, .05, .09, (0, 0, y), m, parent=b, n=44, lo=True) for y, m in ((1.56, 'steel'), (.95, 'zinc'), (.15, 'steel'), (-.62, 'zinc'), (-1.46, 'steel'))]; bolts(r + .02, 22, (0, 0, 1.63), .022, parent=b)
    for a0, a1, y0, y1, m in ((12, 62, -.98, -.36, 'team'), (-14, -66, .30, .92, 'team'), (-8, -50, -1.42, -.98, 'zinc'), (20, 74, .95, 1.44, 'dark'), (28, 80, -.02, .44, 'zinc'), (-20, -70, -.52, -.08, 'bone')): bent(r, (0, 0, z), y0, y1, a0, a1, m)
    # what it was: buffers, a filler dome and a warning nobody reads
    q = pivot((0, -2.28, .12)); beam((-.56, .10, .10), (.56, .10, .10), .20, .13, 'red', q); [strut((s * .30, .1, .1), (s * .42, .62, .05), .04, 'dark', parent=q) for s in (-1, 1)]
    for s in (-1, 1): cyl(.075, .26, (s * .40, -.10, .10), 'dark', (90, 0, 0), parent=q); cyl(.165, .06, (s * .40, -.25, .10), 'steel' if s > 0 else 'rust', (90, 0, 0), parent=q)
    hook((0, -.10, .16), .13, q); lathe([(.24, 0), (.24, .12), (.20, .17), (0, .20)], (0, .98, z + r - .03), 'zinc', n=26); ring(.27, .05, .04, (0, .98, z + r + .01), 'steel', lo=False); d = pivot((0, 1.25, z), (0, -58, 0)); box((.34, .34, .03), (0, 0, r + .04), 'yellow', (0, 0, 45), .01, d); box((.24, .24, .03), (0, 0, r + .048), 'red', (0, 0, 45), .01, d, lo=False)
    # the tower: a drum, with its way in on top and somewhere to look out
    t = pivot((0, .02, z + r - .06)); cyl(.40, .20, (0, .02, .06), 'rustd', parent=t, n=28); drum(.33, .78, (0, 0, .50), 'team', parent=t); ring(.40, .05, .05, (0, 0, .90), 'zinc', parent=t, n=28, lo=True); cyl(.19, .06, (.05, -.05, .93), 'dark', parent=t); ring(.13, .025, .025, (.05, -.05, 1.0), 'red', parent=t); [strut((.05, -.05, .95), (.05 + cos(a) * .12, -.05 + sin(a) * .12, 1.0), .012, 'red', parent=t) for a in (30, 150, 270)]
    bone('Periscope', None, (-.14, .22, 1.46)); p = pivot((-.14, .20, .9), parent=t); cyl(.055, 1.0, (0, 0, .45), 'steel', parent=p); q = pivot((0, 0, .98), (0, 0, 8), p); cyl(.10, .30, (0, -.05, .04), 'dark', (90, 0, 0), parent=q); eye(.115, (0, -.21, .04), (90, 0, 0), q); kit.root(); hose([(.17, .22, .85), (.17, .22, 1.45), (.17, .16, 1.62), (.17, .02, 1.62), (.17, -.02, 1.52)], .05, 'zinc', t, lo=True)
    ladder((.36, .0, .05), (.36, .0, .85), .18, 6, 'zinc', t, (0, 1, 0)); strut((.10, .30, .85), (.10, .42, 1.75), .014, 'dark', parent=t, lo=True); rag((.10, .41, 1.62), .34, rot=(90, 0, 75), parent=t)
    # a gun for when it's up
    bone('Turret', None, (0, -.66, z + r)); g = pivot((0, -.66, z + r)); cyl(.17, .10, (0, 0, .03), 'dark', parent=g); box((.20, .26, .18), (0, 0, .16), 'steel', parent=g, bevel=.02); cyl(.09, .10, (.15, .02, .20), 'copper', (0, 90, 0), parent=g)
    bone('Turret_Barrel', 'Turret', (0, -.68, z + r + .19)); pipe(.045, .72, (0, -.44, .19), 'zinc', (90, 0, 0), g); panel([(-.24, -.10), (.24, -.10), (.20, .20), (-.16, .22)], .03, (0, -.16, .18), 'bone', (78, 0, 0), .006, g)
    bone('Turret_Muzzle', 'Turret_Barrel', (0, -1.48, z + r + .19), use=False); kit.root()
    # two torpedoes in drainpipes, one to a side
    for s, m, l in ((1, 'zinc', 1.75), (-1, 'rust', 1.55)):
        q = pivot((s * .64, -.72, .06)); pipe(.20, l, (0, 0, 0), m, (90, 0, 0), q); [ring(.225, .03, .07, (0, y, 0), 'steel', (90, 0, 0), parent=q, lo=False) for y in (-l * .38, l * .30)]; lathe([(.155, 0), (.15, .08), (.09, .19), (0, .23)], (0, -l / 2 + .02, 0), 'copper' if s > 0 else 'yellow', (90, 0, 0), parent=q, n=20); [box((.16, .07, .10), (-s * .16, y, 0), 'dark', parent=q) for y in (-l * .3, l * .28)]
    # planes, rudder and screw
    panel([(0, -.32), (.80, -.10), (.86, .22), (0, .34)], .05, (.42, 1.92, .06), 'aeon', (0, 0, 0), .01); box((.86, .42, .05), (-.86, 1.95, .06), 'yellow', (0, 0, 4), .012); [box((.09, .42, .012), (-1.14 + .24 * i, 1.95, .09), 'dark', (0, 0, 32), .0, lo=False) for i in range(3)]
    panel([(-.42, 0), (.20, 0), (.34, .62), (-.02, .66)], .05, (0, 2.10, .18), 'rust', (90, 0, 90), .01); q = pivot((0, 2.86, z), (90, 0, 0)); ring(.42, .05, .26, (0, 0, 0), 'steel', parent=q, n=30, lo=True); [strut((0, 0, .1), (cos(a) * .40, sin(a) * .40, .1), .022, 'steel', parent=q) for a in (45, 135, 225, 315)]; bone('Screw', None, (0, 2.90, z)); cyl(.09, .3, (0, 0, .06), 'copper', parent=q, lo=True, lon=8); blades(.35, (0, 0, -.04), (0, 0, 20), 4, .16, q)
    hose([(.0, -1.9, .45), (0, -1.2, 1.35), (-.14, .2, 2.52)], .012, 'dark'); hose([(-.14, .2, 2.52), (0, 1.4, 1.5), (0, 2.2, .82)], .012, 'dark')
    for s, i, l in ((1, 1, 1.75), (-1, 2, 1.55)): bone(f'Torpedo_{i}', None, (s * .64, -.72 - l / 2 - .22, .06), use=False)
    bone('Wake_Front_Left', None, (.4, -1.8, 0), use=False); bone('Wake_Front_Right', None, (-.4, -1.8, 0), use=False); bone('Wake_Back', None, (0, 3.0, 0), use=False); bone('AttachPoint', None, (0, 0, .6), use=False)


S = 1 / 2.1
SHIPS = {
    'RCS0103': (mudlark, S, 0, 1024, dict(far=900, pose={'AA_Barrel': (-42, 0, 0)})),
    'RCS0203': (gudgeon, S, 0, 1024, dict(far=420)),
}
