"""The Reclaimed's T2 units, as units.py has the T1 ones. They're all built to the buildings' scale: 2.1 kit units are one of the
game's, except the transport, which is bigger so that its load fits.
"""
import kit
from kit import *
from units import BACK, UP, kickup


def hi():
    return kit.MODE == 'hi'


def rolling(wheels):
    """Wheels that turn: [(bone, x, y, radius, width, hub)]."""
    for name, x, y, r, w, hub in wheels: bone(name, None, (x, y, r)); wheel(r, w, (x, y, r), hub=hub)


def horn(at, tilt, p, k=1, m='yellow', inside='copper'):
    """A ship's foghorn: a throat, a flare and a lip."""
    q = pivot(at, tilt, p)
    cyl(.115 * k, .50 * k, (0, 0, .25 * k), 'dark', parent=q, lon=8); ring(.15 * k, .04, .08, (0, 0, .30 * k), 'copper', parent=q)
    cyl(.125 * k, .50 * k, (0, 0, .72 * k), m, r2=.20 * k, parent=q, n=28, bevel=0, lon=12, caps=False); cyl(.20 * k, .30 * k, (0, 0, 1.11 * k), m, r2=.42 * k, parent=q, n=32, bevel=0, lon=14)
    ring(.45 * k, .07 * k, .06, (0, 0, 1.27 * k), 'rust', parent=q, n=36); cyl(.38 * k, .012, (0, 0, 1.268 * k), inside, parent=q, n=32, bevel=0, lo=False); cyl(.20 * k, .014, (0, 0, 1.272 * k), 'hole', parent=q, n=28, bevel=0, lo=False)
    return q


def steamroller():
    """Heavy tank: a road roller with a boiler for a turret and two ship's pipes for guns."""
    for s in (-1, 1): track(s * .80, -.42, 1.34, .62, .40, wheels=5, side=0 if s > 0 else 1)
    # hull
    wedge([(-.62, .28), (1.24, .28), (1.36, .62), (1.20, .90), (-.40, .92), (-.72, .60)], 1.24, m='rust', bevel=.04)
    box((1.36, 1.40, .10), (0, .42, .94), 'rustd', bevel=.02)
    for s, m in ((-1, 'team'), (1, 'uef')):
        q = pivot((s * 1.03, .46, .60), (0, s * -8, 0)); box((.07, .78, .46), (0, -.42, .02), m, parent=q, bevel=.02); box((.07, .74, .42), (0, .40, 0), 'zinc' if s < 0 else 'team', (2, 0, 0), .02, q); [sph(.022, (s * .045, y, z), 'steel', parent=q) for y in (-.74, -.12, .12, .70) for z in (-.14, .16)]
    tyre(.24, .15, (-.46, .92, 1.07)); beam((-.62, -.60, .96), (.62, -.60, .96), .14, .12, 'wood'); stripes(1.2, .17, (0, -.80, .80), (52, 0, 0), 7)
    # the roller
    for s in (-1, 1): beam((s * .98, -.46, .72), (s * .98, -1.34, .60), .13, .20, 'yellow'); cyl(.17, .10, (s * 1.02, -1.30, .54), 'dark', (0, 90, 0)); strut((s * .86, -.50, .92), (s * .92, -1.02, .74), .045, 'zinc')
    beam((-1.02, -.74, 1.12), (1.02, -.74, 1.12), .16, .14, 'yellow'); [beam((s * .98, -.74, 1.12), (s * .98, -.80, .70), .10, .12, 'yellow') for s in (-1, 1)]; box((1.66, .06, .16), (0, -.80, .30), 'steel', (-24, 0, 0), .01)
    bone('Roller', None, (0, -1.30, .54)); cyl(.53, 1.72, (0, -1.30, .54), 'steel', (0, 90, 0), n=36, bevel=.02, lon=20); [ring(.565, .06, .09, (x, -1.30, .54), 'rust', (0, 90, 0), n=36) for x in (-.80, -.28, .28, .80)]
    for k in range(4):
        for j in range(12): a = R(30 * j + 15 * (k % 2)); x = (-.54, 0, .54, -.0)[k] if k < 3 else None; None if x is None else None if not hi() else box((.20, .07, .07), (x, -1.30 + math.cos(a) * .55, .54 + math.sin(a) * .55), 'rustd', (math.degrees(a), 0, 0), .01)
    # engine at the back
    box((1.0, .34, .40), (0, 1.22, 1.12), 'dark', bevel=.03); [box((.05, .36, .30), (-.40 + i * .10, 1.24, 1.14), 'steel', bevel=0) for i in range(5)]; drum(.17, .52, (.30, 1.44, 1.18), 'yellow', (0, 90, 0))
    for x, h in ((-.36, .72), (-.14, .52)): pipe(.085, h, (x, 1.28, 1.30 + h / 2), 'dark', (-6, 0, 0)); ring(.105, .03, .06, (x, 1.32, 1.28 + h), 'rust', (-6, 0, 0))
    # the turret
    bone('Turret', None, (0, .30, 1.0)); t = pivot((0, .30, 1.0)); cyl(.66, .12, (0, 0, .04), 'dark', parent=t, n=28); cyl(.60, .46, (0, .04, .32), 'rustd', parent=t, n=28, bevel=.03); [ring(.63, .05, .07, (0, .04, z), 'steel', parent=t, n=32) for z in (.18, .50)]; bolts(.615, 20, (0, .04, .34), .022, parent=t)
    sph(.56, (0, .04, .54), 'rustd', (1, 1, .34), parent=t); cyl(.20, .10, (.16, .16, .76), 'steel', parent=t); plate(.52, .34, (-.16, .10, .735), 'team', (0, -6, 12), .03, t); q = pivot((0, .04, .34), (0, 0, 118), t); box((.62, .06, .30), (0, -.63, 0), 'aeon', parent=q, bevel=.01)
    box((1.0, .26, .40), (0, -.54, .34), 'steel', (-10, 0, 0), .04, t); box((.46, .06, .26), (0, -.70, .36), 'team', (-10, 0, 0), .01, t); eye(.12, (.40, -.62, .66), (84, 0, 0), t); box((.34, .16, .04), (.40, -.60, .81), 'dark', (12, 0, 0), .006, t)
    strut((-.42, .34, .5), (-.52, .52, 1.55), .014, 'dark', parent=t, lo=True); rag((-.51, .50, 1.42), .36, rot=(90, 0, 70), parent=t); chain((.30, -.66, .16), (-.30, -.66, .16), .035, 'dark', t)
    bone('Turret_Barrel', 'Turret', (0, -.34, 1.34))
    for x, L, m in ((-.24, 1.50, 'steel'), (.24, 1.38, 'dark')):
        pipe(.115, L, (x, -.66 - L / 2, .36), m, (90, 0, 0), t); ring(.17, .07, .22, (x, -.60 - L, .36), 'rust', (90, 0, 0), parent=t); ring(.15, .04, .09, (x, -1.10, .36), 'yellow', (90, 0, 0), parent=t); drum(.15, .34, (x, -.86, .36), 'rustd', (90, 0, 0), t)
    strut((-.24, -1.5, .47), (.24, -1.5, .47), .028, 'rust', parent=t)
    bone('Turret_Muzzle_1', 'Turret_Barrel', (-.24, -2.0, 1.36), use=False); bone('Turret_Muzzle_2', 'Turret_Barrel', (.24, -1.88, 1.36), use=False)
    kickup((.80, 1.30, .05), (-.80, 1.30, .05)); bone('AttachPoint', None, (0, 0, 1.90), use=False)


def foghorn():
    """Mobile flak: two ship's foghorns on a half-track. They're loud, and they throw scrap."""
    for s in (-1, 1): track(s * .54, -.05, 1.20, .42, .28, wheels=4, side=0 if s > 0 else 1)
    box((.70, 2.05, .16), (0, .16, .42), 'dark', bevel=.02); box((1.02, 1.46, .09), (0, .48, .55), 'steel', bevel=.01); beam((-.50, 1.20, .52), (.50, 1.20, .52), .12, .16)
    # cab
    wedge([(-.40, 0), (.30, 0), (.30, .56), (-.10, .58), (-.40, .26)], .86, (0, -.66, .46), 'uef', bevel=.04); box((.70, .05, .20), (0, -.90, .84), 'hole', (-52, 0, 0), 0); eye(.13, (.22, -1.07, .60), (90, 0, 0)); cyl(.10, .06, (-.22, -1.07, .60), 'steel', (90, 0, 0)); stripes(.90, .13, (0, -1.12, .40), (84, 0, 0), 6); plate(.50, .34, (0, -.50, 1.05), 'team', (0, 0, 4), .03); box((.05, .46, .34), (-.45, -.55, .70), 'team', bevel=.01); box((.05, .46, .34), (.45, -.55, .70), 'cybran', bevel=.01)
    # compressor and shells
    drum(.18, .70, (0, 1.12, .78), 'yellow', (0, 90, 0)); hose([(.30, 1.10, .84), (.44, .90, 1.02), (.36, .60, 1.00)], .04, 'copper')
    for i in range(3): box((.20, .30, .18), (-.40 if i < 2 else .40, .18 + .34 * i if i < 2 else .30, .69), ('team', 'wood', 'aeon')[i], (0, 0, i * 5), .01)
    [cyl(.045, .16, (.32 + .08 * i, .62 + .04 * (i % 2), .68), 'copper') for i in range(3)]
    rolling((('Wheel_Right', -.56, -.78, .27, .20, 'yellow'), ('Wheel_Left', .56, -.78, .27, .20, 'rust')))
    bone('Turret', None, (0, .42, .60)); t = pivot((0, .42, .60)); cyl(.40, .12, (0, 0, .05), 'dark', parent=t); disc_teeth(.43, .05, (0, 0, .04), 'steel', teeth=26, depth=.08, parent=t)
    for s in (-1, 1): wedge([(-.26, 0), (.30, 0), (.12, .60), (-.08, .60)], .06, (s * .40, 0, .08), 'rustd', bevel=.01, parent=t); plate(.30, .30, (s * .45, .03, .34), 'team' if s > 0 else 'zinc', (90, 0, 90 * s), .03, t)
    strut((.42, .30, .1), (.50, .46, 1.05), .012, 'dark', parent=t, lo=True); rag((.49, .44, .95), .28, rot=(90, 0, 80), parent=t)
    bone('Turret_Barrel', 'Turret', (0, .42, 1.18)); b = pivot((0, 0, .58), (90, 0, 0), t); cyl(.075, .92, (0, 0, 0), 'steel', (0, 90, 0), parent=b); box((.62, .30, .34), (0, 0, -.08), 'dark', parent=b, bevel=.03)
    drum(.12, .46, (0, .24, -.16), 'rust', (0, 90, 0), b); hose([(-.24, .20, -.10), (-.30, .16, .20), (-.27, .10, .34)], .03, 'copper', b)
    bone('Horn_Right', 'Turret_Barrel', (-.27, .40, 1.18)); horn((-.27, 0, .02), (0, -4, 0), b, 1, 'yellow'); bone('Turret_Muzzle_1', 'Horn_Right', (-.36, -.88, 1.18), use=False)
    bone('Horn_Left', 'Turret_Barrel', (.27, .46, 1.18)); horn((.27, 0, -.04), (0, 5, 0), b, .90, 'zinc'); bone('Turret_Muzzle_2', 'Horn_Left', (.37, -.69, 1.18), use=False)
    kickup((.54, 1.20, .05), (-.54, 1.20, .05)); bone('AttachPoint', None, (0, 0, 1.70), use=False)


def bottle(k, L, m):
    """A gas bottle with fins, standing on its nozzle in the frame `k`."""
    cyl(.125, .86, (0, 0, .50 + L), m, parent=k, n=20, lon=8); cyl(.125, .09, (0, 0, .975 + L), m, r2=.05, parent=k, n=20, lo=not hi(), lon=8) if not hi() else sph(.125, (0, 0, .93 + L), m, (1, 1, .95), parent=k)
    cyl(.035, .09, (0, 0, 1.08 + L), 'copper', parent=k, lo=False); ring(.13, .02, .06, (0, 0, .74 + L), 'dark', parent=k); cyl(.09, .16, (0, 0, .0 + L), 'dark', r2=.06, parent=k, lo=False)
    for a in (45, 135, 225, 315): w = pivot((0, 0, 0), (0, 0, a), k); panel([(.10, .30 + L), (.10, .02 + L), (.155, -.06 + L), (.155, .16 + L)], .014, (0, 0, 0), 'zinc', (90, 0, 0), .002, w, lo=False)


def bottlerocket():
    """Mobile missile launcher: six gas bottles with fins, in a rack that tips up off a flatbed lorry."""
    [beam((s * .24, -1.10, .44), (s * .24, 1.36, .44), .12, .14, 'dark') for s in (-1, 1)]; box((1.04, 1.70, .08), (0, .52, .55), 'wood', bevel=.01); [box((1.06, .03, .10), (0, y, .55), 'rustd', bevel=0) for y in (-.32, 1.36)]
    # cab
    wedge([(-.46, 0), (.28, 0), (.28, .74), (-.02, .76), (-.24, .40), (-.46, .34)], .88, (0, -.80, .44), 'bone', bevel=.04); box((.72, .04, .26), (0, -.985, 1.02), 'hole', (-60, 0, 0), 0); box((.80, .06, .26), (0, -1.27, .60), 'dark', bevel=.02); [box((.03, .07, .22), (-.26 + i * .09, -1.29, .60), 'steel', bevel=0) for i in range(4)]; eye(.12, (.28, -1.29, .64), (90, 0, 0)); beam((-.52, -1.34, .42), (.52, -1.34, .42), .10, .14, 'steel')
    box((.05, .48, .40), (-.455, -.74, .78), 'team', bevel=.01); box((.05, .48, .40), (.455, -.74, .78), 'rust', bevel=.01); plate(.60, .34, (0, -.70, 1.215), 'team', (0, 0, -4), .03); pipe(.05, .62, (-.50, -.44, 1.04), 'dark')
    # blast plate, spare bottles and a stool
    q = pivot((0, 1.46, .72), (-18, 0, 0)); corrugated(1.02, .62, (0, 0, .10), 'rust', (90, 0, 0), 9, .04, parent=q); strut((-.4, 1.20, .60), (-.4, 1.52, .98), .03); strut((.4, 1.20, .60), (.4, 1.52, .98), .03)
    drum(.15, .40, (.40, -.18, .78), 'yellow'); [strut((-.46, .0 + .3 * i, .58), (-.46, .0 + .3 * i, .92), .025, 'steel') for i in range(3)]; strut((-.46, 0, .90), (-.46, .6, .90), .02, 'steel')
    rolling([(f'Wheel_{side}_{i + 1}', s * .50, y, .26, .20, h) for s, side in ((-1, 'Right'), (1, 'Left')) for i, (y, h) in enumerate(((-.88, 'rust'), (.50, 'yellow'), (1.06, 'rust')))])
    kit.root(); t = pivot((0, .78, .60)); cyl(.30, .10, (0, 0, .04), 'dark', parent=t); [wedge([(-.20, 0), (.24, 0), (.08, .34), (-.08, .34)], .06, (s * .38, 0, .04), 'yellow', bevel=.01, parent=t) for s in (-1, 1)]
    strut((0, -.62, .02), (0, -.44, .46), .05, 'zinc', parent=t); strut((0, -.62, .02), (0, -.52, .26), .075, 'dark', parent=t)
    bone('Rack', None, (0, .78, .94)); r = pivot((0, 0, .34), (0, 0, 0), t)       # +Z is up out of the rack, -Y along the rockets
    for x in (-.49, -.165, .165, .49):
        for z in (.0, .66): beam((x, .34, z), (x, -.98, z), .035, .035, 'rustd', r)
        for y in (.30, -.34, -.96): beam((x, y, 0), (x, y, .66), .035, .035, 'rustd', r)
    for y in (.30, -.34, -.96): [beam((-.50, y, z), (.50, y, z), .035, .035, 'yellow' if y < -.9 else 'rustd', r) for z in (0, .33, .66)]
    plate(.96, .30, (0, .345, .33), 'team', (90, 0, 180), .04, r)
    for i, m in enumerate(('team', 'bone', 'red', 'yellow', 'team', 'zinc')):
        x, z = -.327 + (i % 3) * .327, .165 + (i // 3) * .33; k = pivot((x, 0, z), (90, 0, 0), r); L = (0, .05, .03, .06, 0, .04)[i]
        bone(f'Bottle_{i + 1}', 'Rack', (x, .30, .94 + z)); bottle(k, L, m)
    kickup((.50, 1.30, .05), (-.50, 1.30, .05)); bone('AttachPoint', None, (0, 0, 1.75), use=False)


def jackdaw():
    """T2 engineer: a crawler crane with a torch on one side, a claw on the other, and a nest of parts."""
    for s in (-1, 1): track(s * .62, -.86, .92, .46, .32, wheels=5, side=0 if s > 0 else 1); drum(.17, 1.10, (s * .92, .06, .50), 'team' if s < 0 else 'rust', (90, 0, 0)); [ring(.19, .03, .06, (s * .92, y, .50), 'yellow', (90, 0, 0)) for y in (-.30, .42)]
    box((.94, 1.70, .22), (0, .02, .48), 'dark', bevel=.03); box((1.30, 1.50, .07), (0, .06, .62), 'steel', bevel=.01); q = pivot((0, -.92, .40), (12, 0, 0)); box((1.20, .07, .34), (0, 0, 0), 'yellow', parent=q, bevel=.02); stripes(1.1, .16, (0, -.045, .02), (90, 0, 0), 7, q)
    # the nest: a hopper of parts
    s = pivot((0, .60, .66)); wedge([(-.34, 0), (.34, 0), (.46, .44), (-.46, .44)], 1.06, m='rust', bevel=.02, parent=s); box((.96, .80, .03), (0, 0, .44), 'hole', parent=s, bevel=0); junk(34, (.84, .68), (0, 0, .42), .17, s, height=.22); cube_scrap(.28, (-.24, .05, .58), s); [cyl(.05, .60, (.10 + .12 * i, .05, .60), ('copper', 'zinc', 'rust')[i], (64, 0, 30 + 20 * i), parent=s) for i in range(3)]; plate(.5, .26, (.1, -.43, .20), 'team', (75, 0, 0), .03, s)
    # the house that turns
    bone('Turret', None, (0, -.24, .66)); t = pivot((0, -.24, .66)); cyl(.40, .10, (0, 0, .04), 'dark', parent=t); disc_teeth(.43, .05, (0, 0, .03), 'steel', teeth=26, depth=.08, parent=t)
    box((.80, .70, .16), (0, .02, .16), 'rustd', parent=t, bevel=.02); wedge([(-.30, 0), (.26, 0), (.26, .56), (-.16, .56), (-.30, .30)], .46, (-.16, -.06, .22), 'uef', bevel=.03, parent=t); box((.36, .04, .22), (-.16, -.325, .62), 'hole', (-26, 0, 0), 0, t); eye(.13, (-.16, -.40, .40), (90, 0, 0), t); plate(.36, .34, (-.16, -.02, .79), 'team', (0, 0, 4), .03, t); pipe(.045, .5, (.26, .28, .50), 'dark', parent=t); drum(.11, .34, (.24, .10, .36), 'yellow', (0, 90, 0), t)
    strut((-.36, .22, .7), (-.42, .34, 1.45), .012, 'dark', parent=t, lo=True); rag((-.41, .32, 1.36), .26, rot=(90, 0, 70), parent=t)
    # the claw's crane
    bone('Crane', 'Turret', (.24, -.40, .98)); cyl(.10, .24, (.22, -.14, .34), 'dark', (0, 90, 0), parent=t); jib((.24, -.12, .34), (.74, -1.02, 1.50), .20, 'yellow', 'rust', 7, .022, t); strut((.20, .24, .92), (.72, -.96, 1.54), .010, 'dark', parent=t); strut((.20, .24, .30), (.20, .24, .92), .03, 'steel', parent=t); chain((.74, -1.04, 1.50), (.74, -1.04, .86), .034, 'dark', t); claw((.74, -1.04, .86), .72, 4, (0, 0, 20), 1.1, t)
    bone('Claw_Tip', 'Crane', (.74, -1.28, 1.10), (90, 0, 0), use=False)
    # the torch's arm
    bone('Torch', 'Turret', (-.46, -.40, 1.0)); cyl(.10, .16, (-.46, -.12, .34), 'dark', (0, 90, 0), parent=t); beam((-.46, -.12, .34), (-.56, -.64, .80), .11, .13, 'rust', t); cyl(.075, .18, (-.56, -.64, .80), 'dark', (0, 90, 0), parent=t); beam((-.56, -.64, .80), (-.52, -1.12, .46), .08, .10, 'yellow', t); cyl(.035, .18, (-.515, -1.18, .40), 'zinc', (50, 0, 0), parent=t); sph(.045, (-.51, -1.27, .33), 'torch', parent=t); hose([(-.40, .10, .40), (-.62, -.10, .66), (-.62, -.62, .96), (-.56, -1.00, .62)], .022, 'rubber', t)
    bone('Torch_Muzzle', 'Torch', (-.51, -1.54, .97), (30, 0, 0), use=False)
    kickup((.62, .92, .05), (-.62, .92, .05)); bone('AttachPoint', None, (0, 0, 1.55), use=False)


def tinker():
    """Field engineer: an armoured bread van that's a workshop, a jammer and a gun."""
    for s in (-1, 1): drum(.14, .70, (s * .66, .02, .42), 'rust' if s > 0 else 'team', (90, 0, 0))
    box((.86, 2.0, .16), (0, .04, .42), 'dark', bevel=.03)
    wedge([(-1.02, .48), (1.04, .48), (1.04, 1.34), (-.36, 1.36), (-.60, .92), (-1.02, .80)], .96, m='rustd', bevel=.05)
    # its plates
    for s, m1, m2 in ((-1, 'team', 'zinc'), (1, 'uef', 'team')): box((.05, .62, .52), (s * .50, .14, .96), m1, (0, 0, 0), .01); box((.05, .52, .46), (s * .50, .76, .92), m2, (2, 0, 0), .01); box((.05, .36, .30), (s * .50, -.62, .72), 'yellow', bevel=.01); [sph(.02, (s * .53, y, z), 'steel') for y in (-.10, .38, .58, .94) for z in (.76, 1.14)]
    box((.78, .04, .34), (0, -.51, 1.12), 'hole', (-62, 0, 0), 0); [box((.05, .05, .40), (x, -.53, 1.13), 'steel', (-62, 0, 0), .005) for x in (-.24, 0, .24)]; eye(.12, (.24, -1.05, .66), (90, 0, 0)); eye(.08, (-.26, -1.05, .66), (90, 0, 0)); q = pivot((0, -1.16, .44), (10, 0, 0)); box((1.06, .07, .26), (0, 0, 0), 'steel', parent=q, bevel=.02); stripes(.98, .13, (0, -.045, 0), (90, 0, 0), 6, q)
    # a hatch with a workbench folded out
    q = pivot((-.52, .16, .74), (0, 0, 0)); box((.40, .60, .04), (-.20, 0, 0), 'wood', parent=q, bevel=.005); [strut((-.36, y, 0), (-.02, y, -.22), .015, 'steel', parent=q) for y in (-.24, .24)]; box((.16, .12, .10), (-.18, -.14, .07), 'red', parent=q, bevel=.01); cyl(.03, .16, (-.24, .12, .05), 'copper', (0, 90, 30), parent=q); box((.10, .16, .06), (-.12, .20, .05), 'steel', (0, 0, 20), parent=q)
    corrugated(1.06, 1.30, (0, .36, 1.39), 'rust', (0, 0, 0), 9, .03); plate(.40, .40, (.22, .76, 1.43), 'team', (0, 0, 5), .03); tyre(.24, .14, (-.24, .82, 1.50))
    drum(.12, .42, (.26, 1.14, .80), 'yellow'); drum(.12, .42, (-.04, 1.14, .80), 'team'); strut((-.38, 1.05, .5), (-.38, 1.05, 1.36), .025, 'zinc'); strut((-.24, 1.05, .5), (-.24, 1.05, 1.36), .025, 'zinc'); [strut((-.38, 1.05, .6 + i * .16), (-.24, 1.05, .6 + i * .16), .018, 'zinc') for i in range(5)]
    rolling([(f'Wheel_{side}_{i + 1}', s * .56, y, .31, .22, h) for s, side in ((-1, 'Right'), (1, 'Left')) for i, (y, h) in enumerate(((-.62, 'yellow'), (.66, 'rust')))])
    # the jammer
    bone('Jammer', None, (.32, .34, 1.42)); j = pivot((.32, .34, 1.42)); cyl(.10, .16, (0, 0, .06), 'dark', parent=j); [ring(.17 - .02 * i, .03, .035, (0, 0, .18 + i * .07), 'copper', parent=j) for i in range(5)]; cyl(.05, .46, (0, 0, .34), 'bone', parent=j); sph(.06, (0, 0, .60), 'copper', parent=j); strut((.14, .16, 0), (.18, .20, .95), .012, 'dark', parent=j, lo=True); strut((-.10, .18, 0), (-.13, .22, .75), .012, 'dark', parent=j); rag((.18, .20, .86), .26, rot=(90, 0, 80), parent=j)
    # the gun
    bone('Turret', None, (-.16, .02, 1.42)); g = pivot((-.16, .02, 1.42)); cyl(.24, .10, (0, 0, .04), 'dark', parent=g); box((.30, .34, .20), (0, 0, .20), 'steel', parent=g, bevel=.03); [box((.05, .30, .30), (s * .19, -.08, .24), 'team' if s < 0 else 'rust', (0, s * 6, s * 8), .01, g) for s in (-1, 1)]; drum(.09, .16, (.0, .06, .36), 'yellow', (0, 90, 0), g)
    bone('Turret_Barrel', 'Turret', (-.16, -.04, 1.64)); [pipe(.032, .62, (x, -.44, .22), 'steel', (90, 0, 0), g) for x in (-.06, .06)]; box((.18, .05, .07), (0, -.62, .22), 'dark', parent=g, bevel=.01, lo=True)
    for i, x in enumerate((-.06, .06)): bone(f'Turret_Muzzle_{i + 1}', 'Turret_Barrel', (-.16 + x, -.74, 1.64), use=False)
    # the torch
    bone('Torch', None, (.34, -.86, .86)); cyl(.075, .10, (.34, -.84, .84), 'dark'); bone('Torch_Arm', 'Torch', (.34, -.84, .88)); beam((.34, -.84, .86), (.42, -1.16, 1.16), .08, .09, 'yellow'); cyl(.06, .14, (.42, -1.16, 1.16), 'dark', (0, 90, 0)); beam((.42, -1.16, 1.16), (.40, -1.52, .92), .06, .07, 'rust'); cyl(.03, .14, (.40, -1.57, .88), 'zinc', (55, 0, 0)); sph(.04, (.40, -1.64, .82), 'torch')
    bone('Torch_Muzzle', 'Torch_Arm', (.40, -1.68, .80), (30, 0, 0), use=False)
    kickup((.56, .96, .05), (-.56, .96, .05)); bone('AttachPoint', None, (0, 0, 1.75), use=False)


def shrike():
    """Fighter bomber: two halves of two jets, back to back, with four barrels of burning tar."""
    for s, m, L in ((-1, 'rust', 2.10), (1, 'zinc', 1.96)):
        x = s * .40; cyl(.22, L, (x, .16, 0), m, (90, 0, 0), n=24); ring(.27, .06, .20, (x, .10 - L / 2, 0), 'steel', (90, 0, 0)); None if hi() else cyl(.27, .20, (x, .10 - L / 2, 0), 'steel', (90, 0, 0), lo=True, lon=12); cyl(.21, .04, (x, .14 - L / 2, 0), 'hole', (90, 0, 0), lo=False)
        [ring(.235, .02, .05, (x, y, 0), 'dark', (90, 0, 0)) for y in (-.50, .06, .62)]; cyl(.20, .30, (x, .30 + L / 2, 0), 'dark', (-90, 0, 0), r2=.15); cyl(.13, .03, (x, .44 + L / 2, 0), 'ember', (90, 0, 0), lo=False); box((.05, .52, .30), (x + s * .20, -.18, .02), 'team' if s < 0 else 'cybran', bevel=.01)
    # what holds them together
    wedge([(-.90, -.06), (-.62, -.12), (.80, -.10), (.90, .04), (.30, .16), (-.50, .20), (-.86, .10)], .36, m='rustd', bevel=.03); wedge([(-.40, 0), (.22, 0), (.14, .20), (-.12, .22)], .28, (0, -.36, .16), 'uef', bevel=.03); box((.22, .03, .16), (0, -.66, .28), 'hole', (-52, 0, 0), 0); eye(.13, (0, -.92, .05), (86, 0, 0)); plate(.32, .50, (0, .34, .165), 'team', (2, 0, 3), .03)
    for y in (-.34, .44): beam((-.62, y, .16), (.62, y, .16), .08, .06, 'steel')
    # swept wings that don't match
    panel([(-.50, -.42), (-1.76, .56), (-1.76, .86), (-.50, .54)], .045, (0, 0, .03), 'team', (0, 5, 0)); panel([(-1.16, .16), (-1.76, .60), (-1.76, .84), (-1.16, .72)], .052, (0, 0, .032), 'rust', (0, 5, 0)); panel([(.50, -.42), (1.20, .10), (1.20, .66), (.50, .52)], .045, (0, 0, .03), 'aeon', (0, -5, 0)); panel([(1.10, .06), (1.86, .62), (1.84, .88), (1.10, .66)], .04, (0, 0, .055), 'team', (0, -5, 0)); panel([(.66, -.18), (1.02, .08), (1.0, .18), (.66, -.06)], .05, (0, 0, .035), 'red', (0, -5, 0), 0)
    for s in (-1, 1): cyl(.07, .56, (s * 1.72, .60, .12), 'yellow' if s < 0 else 'steel', (90, 0, 0)); panel([(0, 0), (.40, .06), (.62, .60), (.34, .62)], .035, (s * .42, .74, .16), 'team' if s > 0 else 'rust', (90, 0, 90)); pipe(.035, .70, (s * .64, -.72, -.08), 'steel', (90, 0, 0)); box((.10, .40, .12), (s * .64, -.28, -.08), 'dark', bevel=.02)
    panel([(-.62, 0), (.62, 0), (.52, .24), (-.52, .24)], .035, (0, 1.02, .02), 'rust', (0, 0, 0)); box((1.1, .06, .05), (0, 1.02, .02), 'steel')
    beam((0, -.70, -.12), (0, .60, -.12), .10, .06, 'steel')
    for s, side, L in ((-1, 'Right', 2.10), (1, 'Left', 1.96)): at = (s * .40, -.02 - L / 2, 0); bone(f'Turbine_{side}', None, at); cyl(.08, .20, (at[0], at[1] - .05, 0), 'dark', (90, 0, 0), r2=.02, lo=True, lon=8); blades(.20, at, (90, 0, 0), 5, .08)
    # four barrels of tar
    for i, (x, y) in enumerate(((-.12, -.42), (.12, -.38), (-.12, .22), (.12, .26))): bone(f'Barrel_{i + 1}', None, (x, y, -.23)); drum(.115, .50, (x, y, -.23), ('yellow', 'red', 'rust', 'yellow')[i], (90, 0, 0)); [ring(.13, .015, .03, (x, y + d, -.23), 'dark', (90, 0, 0)) for d in (-.12, .12)]
    bone('Muzzle', None, (0, -.95, -.08), use=False); bone('Muzzle_Right', None, (-.64, -1.10, -.08), use=False); bone('Muzzle_Left', None, (.64, -1.10, -.08), use=False)
    bone('Contrail_Left', None, (1.84, .90, .16), BACK, use=False); bone('Contrail_Right', None, (-1.76, .88, .13), BACK, use=False)
    bone('Exhaust_Left', None, (.40, 1.60, 0), BACK, use=False); bone('Exhaust_Right', None, (-.40, 1.67, 0), BACK, use=False); bone('AttachPoint', None, (0, 0, .20), use=False)


def sixshooter():
    """Gunship: two lift fans, a hopper of grenades, and a revolver's cylinder underneath."""
    wedge([(-.94, -.04), (-.62, -.22), (.62, -.18), (.90, .08), (.52, .28), (-.46, .30), (-.90, .14)], .54, m='rust', bevel=.04)
    box((.05, .70, .26), (-.285, .02, .06), 'team', bevel=.01); box((.05, .66, .24), (.285, .0, .05), 'uef', (3, 0, 0), .01); eye(.16, (0, -.92, .06), (88, 0, 0)); box((.52, .16, .05), (0, -.84, .25), 'dark', (20, 0, 0), .01); stripes(.44, .10, (0, -.88, -.12), (66, 0, 0), 5)
    # hopper
    h = pivot((0, .02, .28)); wedge([(-.24, 0), (.24, 0), (.42, .32), (-.42, .32)], .60, m='yellow', bevel=.02, parent=h); box((.50, .72, .03), (0, 0, .32), 'hole', parent=h, bevel=0); g = random.Random(5); [cyl(.055, .15, (g.uniform(-.20, .20), g.uniform(-.30, .30), .34 + g.uniform(0, .08)), ('team', 'copper', 'dark', 'rust', 'team')[i % 5], (g.uniform(0, 180), g.uniform(0, 90), 0), parent=h, lo=False) for i in range(26)]
    # arms and fans
    for y in (-.14, .22): beam((-.62, y, .12), (.62, y, .12), .07, .08, 'steel')
    for s, m, rr in ((-1, 'rust', .60), (1, 'team', .54)):
        a = (-8, s * 9, 0); at = (s * 1.02, .04, .16); duct(rr, at, a, m, .26); ring(rr * 1.02, .05, .06, (at[0], at[1], at[2] + .14), 'yellow', a); drum(.10, .30, (s * 1.02, .06, .34), 'dark'); strut((s * .42, -.10, .26), (s * .84, .0, .40), .025, 'rust')
    # tail
    strut((0, .74, .08), (.03, 1.62, .22), .075, 'steel'); strut((0, .70, .22), (.03, 1.54, .30), .035, 'rust'); q = pivot((.05, 1.66, .24), (0, 90, 0)); duct(.24, (0, 0, 0), (0, 0, 0), 'yellow', .10, q); panel([(0, 0), (.24, .02), (.40, .42), (.22, .44)], .03, (0, 1.34, .28), 'team', (90, 0, 90))
    for s in (-1, 1): strut((s * .18, -.36, -.16), (s * .36, -.42, -.66), .026); strut((s * .18, .36, -.14), (s * .36, .40, -.66), .026); strut((s * .36, -.80, -.62), (s * .36, .70, -.66), .032, 'zinc')
    for s, side, rr in ((-1, 'Right', .60), (1, 'Left', .54)): bone(f'Fan_{side}', None, (s * 1.02, .04, .16), (-8, s * 9, 0)); blades(rr, (s * 1.02, .04, .16), (-8, s * 9, 0), 6 if s < 0 else 5, .24)
    bone('Tail_Fan', None, (.05, 1.66, .24)); blades(.22, (.05, 1.66, .24), (0, 90, 0), 5, .08)
    # the cylinder: six tubes round a shaft
    bone('Turret', None, (0, -.10, -.22)); c = pivot((0, -.40, -.42)); box((.30, .26, .24), (0, .30, .10), 'dark', parent=c, bevel=.03, lo=True)
    bone('Turret_Barrel', 'Turret', (0, -.10, -.42)); box((.20, .16, .16), (0, .42, .0), 'steel', parent=c, bevel=.02); cyl(.05, .90, (0, 0, 0), 'steel', (90, 0, 0), parent=c)
    bone('Cylinder', 'Turret_Barrel', (0, -.40, -.42))
    for y, rr, w in ((.20, .27, .10), (-.22, .27, .07)): cyl(rr, w, (0, y, 0), 'rustd' if y > 0 else 'yellow', (90, 0, 0), parent=c, n=28)
    for i in range(6): a = R(60 * i + 30); pipe(.075, .78, (math.cos(a) * .175, -.14, math.sin(a) * .175), ('steel', 'dark', 'copper')[i % 3], (90, 0, 0), c); cyl(.05, .02, (math.cos(a) * .175, -.532, math.sin(a) * .175), 'hole', (90, 0, 0), parent=c, bevel=0, lo=False)
    for i in range(6): a = R(60 * i + 30); bone(f'Turret_Muzzle_{i + 1}', 'Turret_Barrel', (math.cos(a) * .175, -.98, -.42 + math.sin(a) * .175), use=False)
    bone('Contrail_Left', None, (1.54, .10, .10), BACK, use=False); bone('Contrail_Right', None, (-1.60, .10, .10), BACK, use=False); bone('AttachPoint', None, (0, 0, .62), use=False)


def stevedore():
    """T2 transport: a dockside crane that learned to fly. It takes a whole line-up of T1 units."""
    kit.coarse(.30, .10)
    # spine: two lattice girders and a container
    for x in (-.52, .52):
        for z in (.16, .78): box((.13, 6.4, .12), (x, .1, z), 'yellow')
        for i in range(11): y = -3.05 + i * .58; strut((x, y, .18), (x, y + .58, .76), .038, 'rust'); strut((x, y + .58, .76), (x, y + .58, .18), .03, 'rustd', lo=False)
    for i in range(7): y = -2.9 + i * 1.0; box((1.18, .11, .10), (0, y, .84), 'rustd'); box((1.18, .11, .10), (0, y, .12), 'rustd')
    container((1.10, 2.7, .95), (0, .5, .90), 'team', (0, 0, 1)); corrugated(1.1, 1.5, (0, -1.62, .90), 'zinc', (0, 0, -2), 8, .035); plate(.9, .8, (.05, 2.5, .90), 'uef', (0, 0, 5), .05); box((.7, .8, .5), (-.05, 3.0, 1.12), 'rustd', bevel=.04); [box((.05, .84, .4), (-.30 + i * .12, 3.0, 1.12), 'dark', bevel=0) for i in range(5)]
    for x, h in ((-.24, .9), (.12, .7)): pipe(.10, h, (x, 3.3, 1.4 + h / 2), 'dark', (-10, 0, 0))
    # six fans
    fans = ((-1.62, -2.15, .92, 'rust', 6), (1.60, -2.10, .86, 'yellow', 5), (-1.60, .15, .84, 'zinc', 5), (1.64, .10, .92, 'team', 6), (-1.62, 2.45, .92, 'team', 5), (1.60, 2.45, .86, 'rust', 7))
    for x, y, rr, m, n in fans:
        duct(rr, (x, y, .56), (0, 0, 0), m, .40); ring(rr * 1.04, .07, .09, (x, y, .78), 'dark', n=36); drum(.15, .34, (x, y, .84), 'rustd'); s = -1 if x < 0 else 1
        for d in (-.26, .26): beam((s * .55, y + d, .68), (s * .84, y + d, .62), .12, .14, 'steel')
        strut((s * .55, y, .20), (s * .90, y, .42), .05, 'rust')
    # cab
    wedge([(-.96, .10), (.24, 0), (.24, .92), (-.36, .94), (-.96, .48)], 1.02, (0, -3.25, .06), 'bone', bevel=.05); box((.86, .05, .42), (0, -3.86, .82), 'hole', (-50, 0, 0), 0); [box((.05, .06, .46), (x, -3.88, .83), 'steel', (-50, 0, 0), .005) for x in (-.20, .20)]; eye(.20, (0, -4.23, .36), (92, 0, 0)); stripes(1.0, .16, (0, -4.18, .12), (76, 0, 0), 7); box((1.08, .7, .06), (0, -3.24, 1.03), 'team', (0, 0, 0), .01); box((.05, .7, .4), (-.53, -3.2, .5), 'cybran', bevel=.01)
    # tail
    for s, m in ((-1, 'team'), (1, 'rust')): panel([(0, 0), (.70, 0), (.96, .92), (.50, .94)], .06, (s * .50, 2.9, .84), m, (90, 0, 90)); beam((s * .5, 3.2, .4), (s * 1.1, 3.6, .5), .10, .08, 'steel')
    panel([(-1.2, 0), (1.2, 0), (1.05, .34), (-1.05, .34)], .05, (0, 3.5, .52), 'zinc'); rag((.0, 3.7, 1.9), .6, rot=(90, 0, 80)); strut((0, 3.5, .9), (0, 3.7, 2.2), .02, 'dark')
    for x in (-.66, .66):
        for y in (-2.9, 3.05): strut((x * .8, y, .12), (x * 1.5, y, -1.10), .07, 'steel'); box((.34, .50, .08), (x * 1.5, y, -1.12), 'rustd', bevel=.01); strut((x * .8, y + .3, .14), (x * 1.42, y, -.9), .04, 'zinc')
    # two rows of six magnets. Units hang across it, side by side, or T2 ones over two magnets each
    rows = [-2.42 + i * 1.04 for i in range(6)]
    for i, y in enumerate(rows):
        beam((-1.0, y, .06), (1.0, y, .06), .12, .12, 'steel')
        for k, x in enumerate((-.78, .78)):
            chain((x, y, .04), (x, y, -.32), .038); cyl(.22, .10, (x, y, -.38), 'steel', lon=8); ring(.23, .03, .05, (x, y, -.34), 'yellow'); cyl(.18, .02, (x, y, -.44), 'dark', lo=False)
            bone(f'Attachpoint_sml_{i * 2 + k + 1:02}', None, (x, y, -.44), (0, 0, -90 if x < 0 else 90), use=False)
        bone(f'Attachpoint_Med_{i + 1:02}', None, (0, y, -.44), (0, 0, 90 if i % 2 else -90), use=False)
    for i in range(3): bone(f'Attachpoint_Lrg_{i + 1:02}', None, (0, (rows[2 * i] + rows[2 * i + 1]) / 2, -.44), (0, 0, 90 if i % 2 else -90), use=False)
    for (x, y, rr, m, n), name in zip(fans, ('Front_Right', 'Front_Left', 'Middle_Right', 'Middle_Left', 'Back_Right', 'Back_Left')): bone(f'Fan_{name}', None, (x, y, .56)); blades(rr, (x, y, .56), (0, 0, 0), n, .36)
    # a small turret at each end
    for name, y, a in (('Front', -3.05, 0), ('Back', 3.45, 180)):
        d = -1 if a == 0 else 1; q = pivot((0, y, 0), (0, 0, a)); bone(f'{name}_Turret', None, (0, y, .04), (0, 0, a)); cyl(.24, .14, (0, 0, .04), 'dark', parent=q, lon=10); box((.28, .36, .20), (0, -.04, -.10), 'steel', parent=q, bevel=.03, lo=True)
        bone(f'{name}_Barrel', f'{name}_Turret', (0, y + d * .10, -.11), (0, 0, a)); [pipe(.04, .66, (x, -.50, -.11), 'steel', (90, 0, 0), q) for x in (-.07, .07)]; bone(f'{name}_Muzzle', f'{name}_Barrel', (0, y + d * .86, -.11), (0, 0, a), use=False)
    # No AttachPoint like the others have: the game would hang one more unit there.


def gannet():
    """Torpedo bomber: a biplane on oil drums, with two gas bottles for torpedoes."""
    wedge([(-1.10, -.10), (-.70, -.26), (.66, -.16), (1.42, .10), (1.42, .22), (.40, .28), (-.70, .30), (-1.10, .16)], .44, m='rust', bevel=.05); plate(.40, .60, (0, .56, .25), 'team', (6, 0, 2), .03); box((.05, .7, .28), (-.235, -.26, .04), 'team', bevel=.01); box((.05, .6, .26), (.235, -.18, .03), 'sera', (0, 0, 0), .01)
    wedge([(-.30, 0), (.26, 0), (.16, .24), (-.14, .26)], .34, (0, -.30, .28), 'bone', bevel=.03); box((.26, .03, .18), (0, -.545, .42), 'hole', (-50, 0, 0), 0)
    # nose: a radial engine
    cyl(.30, .26, (0, -1.16, .03), 'dark', (90, 0, 0), n=24); [cyl(.075, .20, (math.cos(R(60 * i + 30)) * .26, -1.16, .03 + math.sin(R(60 * i + 30)) * .26), 'copper', (0, 90 - 60 * i - 30, 0)) for i in range(6)]; ring(.40, .05, .18, (0, -1.15, .03), 'yellow', (90, 0, 0), n=32, lo=True); 
    eye(.11, (.22, -1.0, .36), (82, 0, 0))
    # two decks of wings
    panel([(-2.02, -.42), (2.06, -.46), (2.02, .22), (-1.98, .26)], .05, (0, -.30, .74), 'zinc'); panel([(-2.03, -.43), (-1.22, -.44), (-1.22, .28), (-1.99, .28)], .06, (0, -.30, .74), 'team'); panel([(.62, -.46), (1.36, -.47), (1.36, .25), (.62, .26)], .06, (0, -.30, .74), 'uef'); panel([(1.62, -.46), (2.08, -.47), (2.04, .24), (1.62, .25)], .06, (0, -.30, .74), 'team')
    panel([(-1.56, -.36), (1.52, -.36), (1.50, .22), (-1.54, .22)], .05, (0, -.18, -.02), 'rust'); panel([(-1.58, -.37), (-.96, -.37), (-.96, .24), (-1.56, .24)], .06, (0, -.18, -.02), 'aeon'); panel([(.80, -.37), (1.10, -.37), (1.10, .24), (.80, .24)], .06, (0, -.18, -.02), 'red')
    for x in (-1.36, -.56, .56, 1.34): strut((x, -.46, 0), (x, -.60, .74), .026, 'wood'); strut((x, -.02, 0), (x, -.14, .74), .026, 'wood')
    for s in (-1, 1): strut((s * .56, -.46, 0), (s * 1.35, -.6, .74), .010, 'dark'); strut((s * 1.35, -.46, 0), (s * .56, -.6, .74), .010, 'dark'); strut((s * .2, -.4, .3), (s * .56, -.6, .74), .02, 'steel')
    # floats: oil drums
    for s in (-1, 1):
        for i, m in enumerate(('team', 'rust', 'yellow') if s < 0 else ('rust', 'zinc', 'team')): drum(.20, .60, (s * .74, -.78 + i * .63, -.66), m, (90, 0, 0))
        cyl(.20, .30, (s * .74, -1.23, -.63), 'dark', (90, 0, 0), r2=.06); [strut((s * .74, y, -.48), (s * .50, y * .7 - .1, -.04), .035, 'steel') for y in (-.70, .20)]
    # torpedoes
    for s, m, name in ((-1, 'bone', 'Torpedo_1'), (1, 'team', 'Torpedo_2')):
        bone(name, None, (s * .27, -.12, -.36)); q = pivot((s * .27, -.12, -.36), (90, 0, 0)); cyl(.145, 1.10, (0, 0, .05), m, parent=q, n=22); sph(.145, (0, 0, .60), m, (1, 1, .95), parent=q); cyl(.04, .10, (0, 0, .78), 'copper', parent=q); ring(.155, .03, .07, (0, 0, .34), 'red', parent=q)
        for a in range(4): w = pivot((0, 0, -.52), (0, 0, 90 * a + 45), q); panel([(.06, -.08), (.22, -.12), (.22, .10), (.10, .14)], .016, (0, 0, 0), 'zinc', (90, 0, 0), .002, w)
    kit.root()
    # tail
    panel([(-.76, 0), (.80, .0), (.66, .38), (-.62, .38)], .04, (0, 1.10, .20), 'zinc'); panel([(0, 0), (.36, .0), (.56, .62), (.28, .66)], .04, (0, 1.02, .22), 'team', (90, 0, 90)); strut((-.5, 1.2, .2), (0, 1.3, .7), .012, 'dark'); strut((.5, 1.2, .2), (0, 1.3, .7), .012, 'dark')
    bone('Propeller', None, (0, -1.36, .03)); cyl(.09, .20, (0, -1.38, .03), 'steel', (90, 0, 0), r2=.02, lo=True, lon=8)
    for a in (20, 140, 260): q = pivot((0, -1.36, .03), (0, a, 0)); box((.13, .025, .74), (0, 0, .38), 'wood', (0, 0, 24), .005, q, lo=True)
    bone('Contrail_Left', None, (2.04, -.10, .74), BACK, use=False); bone('Contrail_Right', None, (-2.02, -.08, .74), BACK, use=False); bone('AttachPoint', None, (0, 0, .30), use=False)


S = 1 / 2.1
UNITS = {
    'RCL0202': (steamroller, S, 0, 1024, dict(far=420)),
    'RCL0205': (foghorn, S, 0, 1024, dict(far=360, pose={'Turret_Barrel': (-38, 0, 0)})),
    'RCL0111': (bottlerocket, S, 0, 1024, dict(far=420, pose={'Rack': (-34, 0, 0)})),
    'RCL0208': (jackdaw, S, 0, 1024, dict(far=420)),
    'RCL0209': (tinker, S, 0, 1024, dict(far=400)),
    'RCA0202': (shrike, S, .36, 1024, dict(far=400)),
    'RCA0203': (sixshooter, S, .70, 1024, dict(far=400)),
    'RCA0104': (stevedore, .62, 1.17, 1024, dict(far=700)),
    'RCA0204': (gannet, S, .87, 1024, dict(far=420)),
}


def rocket():
    """What the Bottle Rocket fires, lying along its flight."""
    bottle(pivot((0, .50, 0), (90, 0, 0)), 0, 'zinc')
    if not hi(): [panel([(.10, .30), (.10, .02), (.155, -.06), (.155, .16)], .014, (0, 0, 0), 'zinc', (90, 0, 0), .002, pivot((0, 0, 0), (0, 0, a), pivot((0, .50, 0), (90, 0, 0))), lo=True) for a in (45, 135, 225, 315)]


def grenade():
    """What the Six-Shooter fires: a tin can."""
    cyl(.075, .20, (0, 0, 0), 'team', (90, 0, 0), lo=True, lon=8); cyl(.05, .05, (0, -.12, 0), 'copper', (90, 0, 0), lo=True, lon=6); ring(.08, .02, .04, (0, .06, 0), 'dark', (90, 0, 0))


def tar():
    """One of the Shrike's barrels."""
    drum(.115, .50, (0, 0, 0), 'yellow', (90, 0, 0)); [ring(.13, .015, .03, (0, d, 0), 'dark', (90, 0, 0)) for d in (-.12, .12)]


PROJECTILES = {
    'RCBottleRocket01': (rocket, S, 0, 128),
    'RCGrenade01': (grenade, S, 0, 128),
    'RCTarBarrel01': (tar, S, 0, 128),
}
