"""The Reclaimed's commander and buildings, bone by bone, from kit.py's parts.

They're all built to one scale: 2.1 kit units are one of the game's. BUILDINGS says the rest.

The Chop Shop and the Roost carry their T2 parts folded up: under the ground, or inside a container. grow.py
says where each goes in an upgrade, and the T2 factories are the same model with its parts there.
"""
from kit import *
import grow
import kit

BACK, UP, DOWN = (0, 0, 180), (-90, 0, 0), (90, 0, 0)


def hi():
    return kit.MODE == 'hi'


def folded(name, parent, at, move, draw, turn=(0, 0, 0)):
    """A bone whose parts are drawn where an upgrade takes them, and rest `move` away from there, turned."""
    rests = Vector(at) + Vector(move); bone(name, parent, rests)
    before = set(kit.CUR.objects); draw()
    away = pivot(-Vector(at), parent=pivot(rests, turn))
    for o in [o for o in kit.CUR.objects if o not in before and o.parent is None and o is not away.parent]:
        o.parent = away


# ---------- the commander ----------
def foreman():
    """ACU: the body the AI built itself, around the frame of a UEF commander."""
    bone('Pelvis', None, (0, .04, 2.05))
    box((.96, .56, .36), (0, .04, 2.08), 'dark', bevel=.05); box((.50, .12, .42), (0, -.28, 2.02), 'rust', (-6, 0, 0), .03); stripes(.44, .16, (0, -.35, 2.04), (84, 0, 0), 4, lo=False)
    cyl(.34, .22, (0, .04, 2.32), 'steel'); [hose([(x, .30, 2.16), (x * 1.5, .46, 2.36), (x * 1.2, .34, 2.60)], .045, lo=False) for x in (-.24, .24)]
    for s, side in ((-1, 'Right'), (1, 'Left')):
        hip = (s * .46, .05, 2.02); knee = (s * .60, -.18, 1.18); ank = (s * .64, .08, .34)
        bone(f'Leg_{side}_B01', 'Pelvis', hip)
        cyl(.24, .34, hip, 'dark', (0, 90, 0)); strut(hip, knee, .19, 'rust'); strut((hip[0] + s * .20, hip[1] + .12, hip[2] - .05), (knee[0] + s * .14, knee[1] + .20, knee[2] + .08), .06, 'zinc'); strut((hip[0] + s * .20, hip[1] + .12, hip[2] - .05), (hip[0] + s * .17, hip[1] + .13, hip[2] - .42), .085, 'dark', lo=False)
        q = pivot(((hip[0] + knee[0]) / 2 + s * .02, (hip[1] + knee[1]) / 2 - .17, 1.66), (-14, 0, s * 4)); box((.44, .09, .60), (0, 0, 0), 'team' if s > 0 else 'uef', parent=q, bevel=.03); [sph(.026, (x, -.05, z), 'steel', parent=q, lo=False) for x in (-.16, .16) for z in (-.24, .24)]
        bone(f'Leg_{side}_B02', f'Leg_{side}_B01', knee)
        cyl(.23, .46, knee, 'dark', (0, 90, 0)); cyl(.13, .52, knee, 'zinc', (0, 90, 0), lo=False); box((.30, .10, .30), (knee[0], knee[1] - .22, knee[2] + .02), 'yellow' if s < 0 else 'rust', (-8, 0, 0), .03)
        strut(knee, ank, .17, 'steel'); strut((knee[0] - s * .16, knee[1] + .20, knee[2] - .05), (ank[0] - s * .10, ank[1] + .24, ank[2] + .10), .055, 'zinc')
        q = pivot(((knee[0] + ank[0]) / 2, (knee[1] + ank[1]) / 2 - .16, .74), (13, 0, 0)); box((.46, .16, .70), (0, 0, 0), 'uef' if s > 0 else 'rust', parent=q, bevel=.03, taper=(.82, 1)); box((.30, .05, .10), (0, -.10, .16), 'dark', parent=q, lo=False); box((.36, .04, .08), (0, -.09, -.20), 'yellow', parent=q, lo=False)
        bone(f'Leg_{side}_B03', f'Leg_{side}_B02', ank)
        cyl(.18, .50, ank, 'dark', (0, 90, 0)); box((.62, 1.02, .16), (ank[0], ank[1] - .12, .10), 'rustd', bevel=.03); box((.56, .66, .16), (ank[0], ank[1] - .10, .24), 'steel', bevel=.04, taper=(.8, .7))
        for i in range(3): box((.16, .26, .13), (ank[0] - .20 + .20 * i, ank[1] - .72, .09), 'yellow' if s < 0 else 'steel', (8, 0, 0), .02, lo=hi() or None)
        box((.40, .18, .22), (ank[0], ank[1] + .44, .13), 'dark', bevel=.02)
    # the trunk: a locomotive's firebox
    O = Vector((0, 0, 2.42)); bone('Torso', 'Pelvis', O); t = pivot(O)
    box((1.06, .78, .92), (0, .02, .48), 'rust', parent=t, bevel=.05, taper=(1.20, 1.10)); box((1.22, .20, .16), (0, -.38, .92), 'steel', parent=t, bevel=.03)
    for x in (-.52, .52): box((.10, .82, .90), (x * 1.04, .0, .46), 'rustd', (0, 6 if x > 0 else -6, 0), .02, t)
    for x in (-.44, .44): [sph(.028, (x * (1 + i * .03), -.41, .10 + i * .15), 'steel', parent=t, lo=False) for i in range(6)]
    ring(.30, .07, .12, (.02, -.43, .44), 'steel', (90, 0, 0), parent=t); cyl(.24, .04, (.02, -.41, .44), 'ember', (90, 0, 0), parent=t, bevel=0, lo=False); [box((.035, .05, .50), (.02 - .15 + i * .10, -.47, .44), 'dark', parent=t, bevel=0, lo=False) for i in range(4)]; bolts(.27, 10, (.02, -.49, .44), .02, (90, 0, 0), t)
    if not hi(): cyl(.30, .10, (.02, -.44, .44), 'steel', (90, 0, 0), parent=t, lo=True, lon=12)
    plate(.34, .30, (-.42, -.44, .74), 'team', (90, 0, 0), .04, parent=t, lo=False); plate(.26, .40, (.45, -.43, .50), 'bone', (90, 0, 3), .03, parent=t, lo=False); gauge(.10, (.40, -.47, .80), a=-40, parent=t)
    if hi(): chain((-.50, -.46, .62), (-.20, -.52, .14), .045, 'dark', t)
    cyl(.36, .96, (0, .62, .56), 'dark', parent=t, n=24); sph(.36, (0, .62, 1.04), 'dark', (1, 1, .5), parent=t); [ring(.375, .03, .06, (0, .62, z), 'yellow' if z > .7 else 'steel', parent=t) for z in (.18, .52, .86)]
    pipe(.105, 1.10, (-.34, .66, 1.36), 'rust', (-5, -3, 0), t); pipe(.085, .84, (-.10, .80, 1.42), 'steel', (-7, 2, 0), t); ring(.13, .04, .07, (-.36, .71, 1.86), 'dark', (-5, -3, 0), parent=t)
    drum(.17, .56, (.42, .56, .46), 'team', parent=t); cyl(.13, .22, (.36, .44, 1.04), 'steel', parent=t)
    jib((.36, .50, 1.05), (1.22, .06, 2.02), .17, 'yellow', 'rust', 7, .028, t); strut((.10, .62, 1.62), (1.18, .08, 2.06), .014, 'dark', parent=t, lo=True, n=4); chain((1.22, .06, 2.0), (1.22, .06, 1.62), .034, parent=t); hook((1.22, .06, 1.58), .12, t)
    # shoulders: an excavator's bucket, and what's left of the UEF's
    a = pivot((-.94, .02, .82), (0, 0, 0), t); cyl(.22, .40, (.12, 0, -.06), 'dark', (0, 90, 0), parent=a)
    wedge([(-.40, -.20), (.34, -.24), (.42, .10), (.24, .34), (-.20, .36), (-.44, .10)], .54, (-.14, 0, .06), 'yellow', bevel=.03, parent=a); [box((.09, .16, .06), (-.34 + i * .15, -.46, -.12), 'steel', (18, 0, 0), .01, a, lo=True) for i in range(4)]; [box((.05, .74, .05), (x, -.02, .40 - abs(x + .14) * .1), 'rustd', parent=a, lo=False) for x in (-.30, .02)]
    b = pivot((.96, .02, .84), (0, 0, 0), t); cyl(.22, .40, (-.12, 0, -.08), 'dark', (0, 90, 0), parent=b)
    wedge([(-.42, -.16), (.38, -.16), (.40, .16), (.22, .34), (-.26, .34), (-.42, .14)], .50, (.14, 0, .04), 'uef', bevel=.05, parent=b); plate(.36, .30, (.14, -.02, .40), 'team', (0, 6, 0), .04, parent=b, lo=True); box((.04, .44, .10), (.40, 0, .06), 'bone', parent=b, lo=False); plate(.20, .18, (.405, .10, .10), 'rust', (0, 90, 0), .03, parent=b, lo=False)
    e = (-1.12, -.02, .06); strut((-1.06, .02, .62), e, .13, 'steel', parent=t); strut((-1.22, .12, .60), (-1.24, .10, .10), .045, 'zinc', parent=t)
    L = (1.14, -.02, .10); strut((1.08, .02, .62), L, .13, 'rust', parent=t); strut((1.24, .12, .60), (1.26, .10, .14), .045, 'zinc', parent=t)
    bone('Smoke_1', 'Torso', (-.37, .71, 4.36), UP, use=False); bone('Smoke_2', 'Torso', (-.12, .85, 4.28), UP, use=False)
    # the head: a signal lamp in a cage
    bone('Head', 'Torso', O + Vector((0, -.20, 1.02))); h = pivot((0, -.20, 1.02), (0, 0, 0), t); cyl(.17, .16, (0, .04, .03), 'dark', parent=h); box((.42, .46, .34), (0, 0, .26), 'rustd', parent=h, bevel=.04, taper=(.86, .86)); eye(.135, (.0, -.25, .26), (90, 0, 0), h); box((.48, .24, .05), (0, -.24, .46), 'steel', (12, 0, 0), .01, h, lo=True)
    if hi():
        for x in (-.17, .17): strut((x, -.36, .10), (x, -.36, .42), .016, 'dark', parent=h)
        strut((-.17, -.36, .11), (.17, -.36, .11), .016, 'dark', parent=h)
    box((.06, .30, .20), (-.24, .02, .28), 'uef', parent=h); strut((.17, .16, .40), (.26, .34, 1.02), .012, 'dark', parent=h, lo=True, n=4); rag((.24, .30, .94), .24, rot=(90, 0, 70), parent=h)
    # its right arm: the gun, out of a ship's boiler tube
    bone('Right_Arm_Barrel', 'Torso', O + Vector((-1.12, -.02, 0))); cyl(.20, .44, e, 'dark', (0, 90, 0), parent=t)
    g = pivot((-1.12, -.10, .0), (0, 0, 0), t); drum(.29, .50, (0, -.18, 0), 'rust', (90, 0, 0), g); pipe(.185, 1.16, (0, -.96, 0), 'steel', (90, 0, 0), g); ring(.235, .07, .20, (0, -1.46, 0), 'dark', (90, 0, 0), parent=g); ring(.225, .05, .10, (0, -.62, 0), 'yellow', (90, 0, 0), parent=g); ring(.21, .035, .22, (0, -1.02, 0), 'team', (90, 0, 0), parent=g)
    if not hi(): cyl(.235, .20, (0, -1.46, 0), 'dark', (90, 0, 0), parent=g, lo=True, lon=10)
    pipe(.06, .90, (.19, -.88, .16), 'zinc', (90, 0, 0), g); strut((-.16, -.40, .20), (-.12, -1.18, .19), .03, 'zinc', parent=g); box((.24, .30, .22), (0, -.10, .30), 'dark', parent=g, bevel=.02); drum(.15, .30, (-.34, -.12, .02), 'yellow', (0, 90, 0), g)
    bone('Right_Arm_Muzzle', 'Right_Arm_Barrel', O + Vector((-1.12, -1.68, 0)), use=False)
    # the longer barrel, hidden until it's built
    bone('Right_Upgrade', 'Right_Arm_Barrel', O + Vector((-1.12, -1.60, 0))); pipe(.155, .86, (0, -1.92, 0), 'dark', (90, 0, 0), g); ring(.25, .10, .30, (0, -2.24, 0), 'rust', (90, 0, 0), parent=g); ring(.215, .05, .08, (0, -1.72, 0), 'yellow', (90, 0, 0), parent=g)
    if not hi(): cyl(.25, .30, (0, -2.24, 0), 'rust', (90, 0, 0), parent=g, lo=True, lon=10)
    # its left: a wrecker's claw, and the torch that builds
    bone('Left_Arm_Barrel', 'Torso', O + Vector((1.14, -.02, .06))); cyl(.20, .42, L, 'dark', (0, 90, 0), parent=t)
    f = pivot((1.14, -.08, .06), (0, 0, 0), t); box((.30, .66, .30), (0, -.34, 0), 'yellow', parent=f, bevel=.03); box((.34, .30, .08), (0, -.26, .18), 'team', parent=f, lo=True); strut((.12, -.1, -.18), (.10, -.66, -.14), .04, 'zinc', parent=f)
    strut((-.20, -.20, .10), (-.22, -.98, .12), .035, 'dark', parent=f); cyl(.045, .16, (-.22, -1.06, .12), 'zinc', (90, 0, 0), parent=f, lo=True, lon=6)
    if hi(): sph(.045, (-.22, -1.16, .12), 'torch', parent=f); hose([(-.20, -.10, .14), (-.28, .22, .30), (-.36, .40, .20)], .03, parent=f)
    bone('Left_Arm_Muzzle', 'Left_Arm_Barrel', O + Vector((.92, -1.28, .18)), use=False)
    bone('Claw', 'Left_Arm_Barrel', O + Vector((1.14, -.80, .06))); cyl(.17, .14, (0, -.72, 0), 'steel', (90, 0, 0), parent=f); claw((0, -.78, 0), 1.25, 4, (90, 45, 0), .95, f)
    bone('AttachPoint', None, (0, .1, 4.1), use=False)


# ---------- factories ----------
STACKS = (3.2, 5.9, .42, 5.8, 'rust'), (4.2, 5.95, .30, 7.2, 'dark'), (2.2, 5.9, .24, 4.6, 'zinc')


def roof_sheet(i):
    corrugated(1.84, 4.5, (-4.45 + i * 1.78, 3.45, 4.62 + (i % 2) * .05), ('rust', 'team', 'zinc', 'rust', 'team', 'zinc')[i], (9, 0, (i % 3 - 1) * .8), 8, .05)


def chopshop_yard():
    """The parts of the land factory that never move."""
    box((11.4, 12.6, .20), (0, -.2, .10), 'dark', bevel=.04); deck(11.0, 12.2, .24, 6, 6)
    wedge([(-7.6, .02), (-6.3, .02), (-6.3, .28)], 6.4, m='steel'); [stripes(3.0, .5, (x, -6.0, .32), (0, 0, 0), 6, lo=False) for x in (-1.6, 1.6)]
    for x in (-1.1, 1.1): box((.16, 11.6, .12), (x, -.6, .33), 'steel', lo=False)
    # the shed
    box((10.2, .16, 4.0), (0, 5.3, 2.2), 'rustd')
    for i, m in enumerate(('zinc', 'rust', 'rust', 'zinc')): corrugated(2.5, 3.8, (-3.8 + i * 2.52, 5.42, 2.2), m, (90, 0, 0), 10, .05, lo=False)
    for s in (-1, 1):
        box((.12, 3.7, 3.7), (s * 5.05, 3.45, 2.05), 'rustd')
        for i in range(2): corrugated(1.86, 3.7, (s * 5.15, 2.52 + i * 1.86, 2.08), ('rust', 'zinc', 'team', 'rust')[i + (s > 0) * 2], (90, 0, 90), 8, .05, lo=False)
    for x in (-5.0, -1.7, 1.7, 5.0): beam((x, 1.55, .2), (x, 1.55, 4.0), .20, .20, 'steel')
    beam((-5.2, 1.5, 4.0), (5.2, 1.5, 4.0), .28, .34, 'yellow'); [stripes(1.5, .30, (x, 1.31, 4.0), (90, 0, 0), 5, lo=False) for x in (-3.4, 0, 3.4)]
    for i in range(2, 6): roof_sheet(i)
    plate(1.0, 1.3, (1.0, 4.2, 4.98), 'aeon', (9, 0, -5), .05, lo=False); tyre(.42, .24, (3.0, 2.6, 4.74), (9, 0, 0)); tyre(.40, .22, (-.6, 3.0, 4.82), (9, 0, 0))
    # a forge at the back
    box((2.6, .8, 2.0), (-2.6, 4.7, 1.3), 'dark', bevel=.05); box((1.5, .06, .9), (-2.6, 4.27, 1.1), 'ember', bevel=0, lo=False); [box((.07, .10, 1.0), (-3.25 + i * .32, 4.22, 1.1), 'dark', bevel=0, lo=False) for i in range(5)]
    box((3.0, .6, 1.0), (2.4, 4.5, .8), 'steel'); junk(26, (2.8, .6), (2.4, 4.5, 1.3), .3, height=.25)
    # chimneys, no two alike
    for k, (x, y, rr, h, m) in enumerate(STACKS):
        pipe(rr, h, (x, y, .2 + h / 2), m); ring(rr * 1.25, rr * .3, .22, (x, y, h * .97), 'dark'); ring(rr * 1.12, rr * .15, .12, (x, y, h * .6), 'yellow')
    # scrap goes in at the side
    heap((1.7, 2.0), 1.7, (-6.6, 1.4, 0), 40, .42, 5)
    v = pivot((-6.0, 1.8, 1.0)); q = (2.6, 1.6, 4.4); beam((0, 0, 0), q, 1.0, .12, 'dark', v); [beam((0, s * .52 - .1, .12), (q[0], q[1] + s * .52 - .1, q[2] + .12), .08, .20, 'yellow', v) for s in (-1, 1)]; [cube_scrap(.42, tuple(Vector(q) * t + Vector((0, 0, .34))), v) for t in (.2, .45, .72)]
    duct(.85, (5.28, 3.6, 2.4), (0, 90, 0), 'rust', .3)
    for x, y, m in ((0, .7, 'team'), (.05, 0, 'rust'), (.5, .4, 'yellow')): drum(.30, .85, (5.7 + x, y, .65), m)
    if hi(): [tyre(.5, .30, (6.0, -1.6 + .05 * i, .16 + .3 * i), (0, 0, 20 * i)) for i in range(4)]
    else: cyl(.51, 1.2, (6.0, -1.52, .6), 'rubber', lo=True, lon=12)
    strut((5.1, 1.5, 4.0), (5.2, 1.4, 6.4), .04, 'dark', lo=True); rag((5.18, 1.4, 6.0), 1.0, rot=(90, 0, -20))


def arm(name, at, s, reach=1.2, up=1.6, tip=None, longer=0):
    """A welding arm: a post that turns, and a boom that dips. `s` is the side it leans to. With `longer` there's
    more of the post inside it, for when the boom goes up."""
    x, y, z = at
    bone(f'{name}_B01', None, (x, y, z + .3)); k = pivot(at); cyl(.42, .36, (0, 0, .15), 'dark', parent=k); beam((0, 0, .3), (s * .3, 0, .3 + up), .22, .26, 'yellow', k)
    bone(f'{name}_B02', f'{name}_B01', (x + s * .3, y, z + .3 + up)); cyl(.20, .36, (s * .3, 0, .3 + up), 'dark', (90, 0, 0), parent=k)
    if longer: beam((s * .3 * (1 - longer / up), 0, .3 + up - longer), (s * .3, 0, .3 + up), .15, .18, 'steel', k)
    beam((s * .3, 0, .3 + up), (s * (.3 + reach), -.1, .15 + up), .16, .20, 'yellow', k)
    cyl(.07, .3, (s * (.42 + reach), -.1, up), 'zinc', (0, -s * 40, 0), parent=k, lo=True, lon=6)
    if hi(): sph(.07, (s * (.54 + reach), -.1, up - .14), 'torch', parent=k)
    bone(f'{name}_Torch', f'{name}_B02', (x + s * (.56 + reach), y - .1, z + up - .16), (0, 0, 90 * s), use=False)


def chopshop():
    """Land factory: an open yard with a crane, in front of a tin shed. The rest of the Foundry is folded up in it."""
    kit.coarse(.34, .10); chopshop_yard()
    bone('Gantry', None, (0, -2.0, 3.95))
    for s in (-1, 1):
        beam((s * 4.7, 1.4, 3.95), (s * 4.7, -5.2, 3.95), .22, .30, 'yellow')
        for y in (-4.9, -1.9): lattice((s * 4.7, y, .2), 3.6, .66, .40, 'rust', 'rustd', 3, .06); lattice((s * 4.7, y, -1.3), 1.5, .80, .70, 'yellow', 'rustd', 2, .07)
    bone('Fan', None, (5.28, 3.6, 2.4)); blades(.80, (5.28, 3.6, 2.4), (0, 90, 0), 6, .3)
    bone('Crane', 'Gantry', (0, -2.4, 4.2))
    for y in (-2.62, -2.18): beam((-4.9, y, 4.28), (4.9, y, 4.28), .14, .30, 'yellow')
    [strut((-4.6 + i * .92, -2.62, 4.42), (-4.14 + i * .92, -2.18, 4.42), .03, 'rust', lo=False) for i in range(10)]
    [cyl(.20, .18, (s * 4.7, y, 4.20), 'dark', (0, 90, 0), lo=False) for s in (-1, 1) for y in (-2.75, -2.05)]
    bone('Trolley', 'Crane', (0, -2.4, 4.5)); c = pivot((0, -2.4, 4.5)); box((1.2, .9, .5), (0, 0, .2), 'team', parent=c, bevel=.04); drum(.24, .8, (0, 0, .62), 'steel', (0, 90, 0), c); eye(.24, (0, -.50, .15), (90, 0, 0), c)
    for x in (-.25, .25): strut((x, -2.4, 4.4), (x, -2.4, 3.05), .03, 'dark', lo=True, n=4)
    bone('Claw', 'Trolley', (0, -2.4, 3.0)); box((.8, .24, .20), (0, -2.4, 3.0), 'yellow', lo=True); claw((0, -2.4, 2.85), 1.5, 4, (0, 0, 20))
    arm('Arm_Right', (-3.5, .4, .28), 1, longer=1.1); arm('Arm_Left', (3.5, -.6, .28), -1, longer=1.1)
    bone('Attachpoint', None, (0, -1.6, .30), use=False)
    # what an upgrade moves
    bone('Sheet_1', None, (-5.40, 3.45, 4.52)); roof_sheet(0)
    bone('Sheet_2', None, (-2.67, 3.45, 4.67)); roof_sheet(1); plate(1.3, 1.1, (-2.8, 2.6, 4.72), 'uef', (9, 0, 7), .05, lo=False)
    bone('Hopper', None, (-2.9, 3.6, 5.5)); box((1.7, 1.5, .9), (-2.9, 3.6, 5.5), 'yellow', bevel=.04, taper=(1.4, 1.4)); [strut((-2.9 + x, 3.6 + y, 4.7), (-2.9 + x * .9, 3.6 + y * .9, 5.1), .07, 'steel', lo=False) for x in (-.7, .7) for y in (-.6, .6)]
    if hi(): box((1.9, 1.7, .06), (-2.9, 3.6, 5.96), 'hole', bevel=0)
    for k, (x, y, rr, h, m) in enumerate(STACKS):
        top = h * .97; bone(f'Stack_{k + 1}', None, (x, y, top)); pipe(rr * .80, 3.3, (x, y, top - 1.5), 'steel' if k else 'rustd'); ring(rr * 1.22, rr * .42, .18, (x, y, top), 'yellow', lo=True); ring(rr * .92, rr * .12, .10, (x, y, top - 1.3), 'dark')
        bone(f'Smoke_{k + 1}', f'Stack_{k + 1}', (x, y, h + .25), UP, use=False)
    folded('Furnace', None, (-2.9, 3.55, 1.3), (0, 0, -12.8), furnace); folded('Platform', None, (-2.9, 3.55, 8.5), (0, 0, -12.8), platform)
    folded('Awning', None, (5.32, 3.4, 3.85), (-2.38, 0, -.12), lambda: [corrugated(1.7, 2.3, (1.15, -.85 + i * 1.72, 0), m, (0, 0, 90), 8, .05, q) for q in [pivot((5.32, 3.4, 3.85), (0, 10, 0))] for i, m in enumerate(('team', 'rust'))], (0, -10, 0))
    folded('Props', None, (6.6, 3.4, 0), (0, 0, -3.7), props)
    folded('Gate', None, (0, -6.35, 0), (0, 0, -7.6), gate); folded('Gate_Lamps', None, (0, -6.35, 5.3), (0, 0, -7.6), gate_lamps); folded('Gate_Lamp', None, (0, -6.35, 5.58), (0, 0, -7.6), lambda: eye(.34, (0, -6.45, 5.58), (78, 0, 0)))


def furnace():
    """The T2 land factories' furnace, standing on the ground at its full height."""
    f = pivot((-2.9, 3.55, 1.3)); cyl(1.75, 1.5, (0, 0, -.75), 'steel', parent=f, n=36)
    cyl(1.62, 2.4, (0, 0, 1.2), 'dark', parent=f, n=36, bevel=.03, lon=18); cyl(1.62, .9, (0, 0, 2.85), 'rustd', r2=1.95, parent=f, n=36, bevel=0, lon=18); cyl(1.95, 1.5, (0, 0, 4.05), 'rust', parent=f, n=36, bevel=.02, r2=1.78, lon=18); cyl(1.78, 2.4, (0, 0, 6.0), 'rust', parent=f, n=36, bevel=.02, r2=1.25, lon=18); cyl(1.30, .12, (0, 0, 7.22), 'steel', parent=f, n=28, lon=18)
    for z, r in ((.5, 1.68), (1.9, 1.68), (3.3, 2.0), (4.8, 1.86), (6.0, 1.58), (7.1, 1.33)): ring(r, .10, .16, (0, 0, z), 'rustd', parent=f, n=40); bolts(r + .01, 26, (0, 0, z), .04, parent=f)
    ring(2.45, .22, .30, (0, 0, 2.75), 'copper', parent=f, n=40, lo=True)
    for i in range(8): a = R(45 * i + 22); hose([(math.cos(a) * 2.3, math.sin(a) * 2.3, 2.7), (math.cos(a) * 2.2, math.sin(a) * 2.2, 2.2), (math.cos(a) * 1.6, math.sin(a) * 1.6, 1.95)], .10, 'copper', f, lo=False)
    for an, m, z in ((-30, 'team', 4.1), (28, 'uef', 4.0), (75, 'team', 5.6), (-80, 'zinc', 5.4)): q = pivot((0, 0, z), (0, 0, an), f); box((1.25, .10, 1.0), (0, -1.80 if z < 5 else -1.52, 0), m, (0 if z < 5 else 12, 0, 0), .02, q)
    eye(.42, (0, -1.86, 5.35), (80, 0, 0), f); gauge(.40, (1.05, -1.62, 5.0), (86, 0, 34), 60, f, lo=True); box((1.0, .10, .8), (0, -1.60, .95), 'ember', bevel=0, parent=f, lo=False); [box((.09, .14, .9), (-.36 + .24 * i, -1.64, .95), 'dark', bevel=0, parent=f, lo=False) for i in range(4)]


def platform():
    """What only the HQ's furnace has: a platform on top for the hopper, and a pipe down the back."""
    f = pivot((-2.9, 3.55, 1.3)); cyl(2.25, .12, (0, 0, 7.2), 'steel', parent=f, n=32, lon=18); ring(2.25, .06, .08, (0, 0, 7.9), 'yellow', parent=f, n=40, lo=True)
    [strut((math.cos(R(a)) * 2.22, math.sin(R(a)) * 2.22, 7.2), (math.cos(R(a)) * 2.22, math.sin(R(a)) * 2.22, 7.92), .035, 'yellow', parent=f, lo=a % 45 == 0) for a in range(0, 360, 15)]
    hose([(.9, .4, 7.2), (1.4, 1.2, 8.6), (2.0, 2.0, 8.4), (2.3, 2.45, 6.6), (2.3, 2.45, 2.0), (2.3, 2.45, -1.2)], .24, 'zinc', f); [ring(.30, .08, .12, (2.3, 2.45, z), 'rustd', parent=f) for z in (6.2, 4.4, 2.6, .8)]
    [strut((s * .9, s * .5, 7.2), (s * .75, s * .45, 8.0), .08, 'steel', parent=f, lo=True) for s in (-1, 1)]
    chain((-1.75, -1.65, 7.3), (-1.75, -1.65, 5.6), .07, 'dark', f); hook((-1.75, -1.65, 5.5), .26, f); strut((1.8, -.9, 7.2), (1.9, -.9, 9.6), .05, 'dark', parent=f, lo=True); rag((1.89, -.9, 9.2), 1.2, rot=(90, 0, -20), parent=f)


def props():
    """The posts of the lean-to, and what's under it."""
    [strut((7.45, y, -.3), (7.50, y, 3.36), .07, 'steel', lo=True) for y in (1.8, 5.0)]
    box((1.3, 1.6, .9), (6.6, 4.2, .6), 'dark', bevel=.05); box((.05, .9, .4), (5.94, 4.0, .7), 'ember', bevel=0, lo=False); cube_scrap(.5, (6.7, 2.7, .4))


def gate():
    [lattice((s * 5.0, -6.35, .1), 4.5, .72, .60, 'yellow', 'rust', 3, .08) for s in (-1, 1)]; box((10.9, .34, .9), (0, -6.35, 4.85), 'rustd', bevel=.04)
    stripes(6.0, .56, (0, -6.56, 4.85), (90, 0, 0), 13, lo=False); [box((2.0, .10, .7), (s * 4.2, -6.55, 4.85), 'team', bevel=.02) for s in (-1, 1)]


def gate_lamps():
    for s in (-1, 1): eye(.34, (s * 3.0, -6.45, 5.58), (78, 0, s * 8)); strut((s * 5.2, -6.35, 5.2), (s * 5.3, -6.35, 7.2), .045, 'dark', lo=True); rag((s * 5.28, -6.35, 6.8), 1.0, rot=(90, 0, -10))


def roost():
    """Air factory: a flight deck on shipping containers, with a ski jump. The rest of the Crow's Nest is folded up in it."""
    kit.coarse(.34, .10)
    box((11.0, 11.6, .16), (0, .2, .08), 'dark', bevel=.04)
    for x, y, m, a in ((-3.6, 1.6, 'rust', 1), (-1.1, 1.8, 'zinc', -1), (3.7, 1.5, 'uef', -1)): container((2.35, 7.6, 2.2), (x, y, .16), m, (0, 0, a))
    container((2.35, 5.0, 2.2), (1.35, 3.0, .16), 'rustd', (0, 0, 1.2)); container((2.35, 4.4, 2.2), (-3.4, -3.9, .16), 'yellow', (0, 0, 3)); container((2.35, 4.2, 2.2), (3.5, -3.8, .16), 'rust', (0, 0, -2))
    box((3.6, .1, 1.9), (.1, -.4, 1.1), 'hole', bevel=0); box((.9, .06, .7), (.9, -.48, 1.0), 'ember', bevel=0, lo=False); junk(22, (3.6, 2.0), (.1, -2.0, .2), .3, height=.2)
    for y in (-5.0, -2.2, .6, 3.4, 5.2): beam((-5.0, y, 2.52), (5.0, y, 2.52), .20, .24, 'steel')
    planks(10.2, 7.0, 2.74, 20, 'x'); q = pivot((0, -3.5, 0)); planks(3.2, 3.6, 2.71, 9, 'y', parent=q)
    for x in (-3.6, 3.6): q = pivot((x, -4.6, 2.74)); planks(3.0, 2.2, 0, 6, 'x', parent=q)
    ring(2.55, .20, .04, (0, .3, 2.80), 'yellow', n=48); ring(1.35, .14, .04, (0, .3, 2.80), 'bone', n=40); plate(1.9, 1.5, (-2.9, 2.4, 2.81), 'steel', (0, 0, 8), .04, lo=False); plate(1.4, 1.9, (2.9, -1.6, 2.81), 'rust', (0, 0, -6), .04, lo=False)
    n = 7 if hi() else 5
    pts = [(-3.6 - 4.4 * t, 2.78 + 2.5 * t * t) for t in [i / n for i in range(n + 1)]]
    for x in (-1.25, 1.25):
        for (a, b), (c, d) in zip(pts, pts[1:]): beam((x, a, b), (x, c, d), .16, .26, 'yellow')
        for t in (.4, .8): strut((x, -3.6 - 4.4 * t, 2.78 + 2.5 * t * t), (x, -3.4 - 4.4 * t, .05), .07, 'rust')
    if hi():
        for i in range(16):
            t = (i + .5) / 16; y = -3.6 - 4.4 * t; box((2.75, .27, .07), (0, y, 2.94 + 2.5 * t * t), 'wood', (-math.degrees(math.atan(2.5 * 2 * t / 4.4)), 0, 0))
    else:
        for (a, b), (c, d) in zip(pts, pts[1:]): beam((0, a, b + .16), (0, c, d + .16), 2.75, .08, 'wood')
    strut((-1.25, -6.6, 3.4), (1.25, -6.6, .4), .05, 'rustd', lo=True); strut((1.25, -6.6, 3.4), (-1.25, -6.6, .4), .05, 'rustd', lo=True); stripes(2.6, .32, (0, -8.06, 5.2), (90, 0, 0), 7, lo=True)
    strut((-4.6, 5.0, 2.7), (-4.6, 5.0, 6.2), .05, 'steel', lo=True); duct(1.0, (-3.4, 4.0, 2.95), (0, 0, 0), 'rust', .34)
    # a ramp, for engineers to drive off
    beam((5.05, .3, 2.60), (8.15, .3, .02), 2.0, .12, 'dark')
    if hi():
        for i in range(12): t = (i + .5) / 12; box((.28, 2.1, .06), (5.05 + 3.1 * t, .3, 2.70 - 2.58 * t), 'wood', (0, 39.8, 0))
    else: beam((5.05, .3, 2.70), (8.15, .3, .12), 2.1, .06, 'wood')
    for x, z in ((6.0, 1.75), (7.0, .95)): beam((x, -.5, .1), (x, -.5, z), .14, .14, 'rust'); beam((x, 1.1, .1), (x, 1.1, z), .14, .14, 'rust')
    if hi(): [box((.7, .06, .06), (5.15, -4.6, .4 + i * .32), 'zinc', (0, 0, 90)) for i in range(8)]
    [strut((5.15, -4.6 + s * .35, .2), (5.15, -4.6 + s * .35, 3.4), .04, 'zinc', lo=True) for s in (-1, 1)]
    [tyre(.42, .22, (-5.15, -1.6 + i * 1.25, 2.3), (0, 90, 0)) for i in range(5)]
    for p, m in (((-4.7, 2.4, 3.2), 'rust'), ((-4.65, 3.0, 3.2), 'yellow'), ((5.3, -2.6, .6), 'team'), ((5.35, -1.9, .6), 'rust')): drum(.30, .85, p, m)
    bone('Sock', None, (-4.6, 5.0, 6.0)); q = pivot((-4.6, 5.0, 6.0), (0, 0, 30)); [cyl(.34 - .05 * i, .46, (.30 + .44 * i, 0, -.05 * i * i), ('team', 'bone')[i % 2], (0, 96 + 5 * i, 0), n=16, r2=.30 - .05 * i, bevel=0, parent=q, lo=True, lon=8) for i in range(4)]
    bone('Fan', None, (-3.4, 4.0, 2.95)); blades(.95, (-3.4, 4.0, 2.95), (0, 0, 0), 6, .3)
    bone('Mast', None, (-4.4, -.8, 5.3)); lattice((-4.4, -.8, 2.8), 2.5, .5, .4, 'yellow', 'rust', 3, .05); lattice((-4.4, -.8, .2), 2.6, .62, .5, 'rust', 'rustd', 3, .055)
    bone('Jib', 'Mast', (-4.4, -.8, 5.3)); jib((-4.4, -.8, 5.3), (-1.2, -.2, 5.9), .34, 'yellow', 'rust', 8, .04); strut((-4.4, -.8, 6.2), (-1.4, -.2, 6.1), .025, 'dark', lo=True, n=4); strut((-4.4, -.8, 5.3), (-4.4, -.8, 6.2), .06, 'steel', lo=True); chain((-1.3, -.2, 5.9), (-1.3, -.2, 4.9), .07); hook((-1.3, -.2, 4.8), .24); box((.5, .7, .5), (-4.7, -.9, 5.3), 'dark', bevel=.04)
    arm('Arm_Left', (4.2, 2.1, 2.8), -1, 1.1, 1.2); arm('Arm_Right', (-4.2, 1.6, 2.8), 1, 1.1, 1.2)
    bone('Attachpoint', None, (0, .3, 2.82), use=False)
    # what an upgrade moves. The control shack climbs a tower that's inside the container under it
    bone('Shack', None, (3.6, 4.3, 2.8)); c = pivot((3.6, 4.3, 2.8), (0, 0, -4)); container((2.3, 2.6, 2.0), (0, 0, 0), 'team', (0, 0, 0), c, door=False); box((2.0, 2.2, 1.1), (0, 0, 2.55), 'rustd', parent=c, bevel=.04)
    for s in (-1, 1): box((.04, 1.8, .55), (s * 1.01, 0, 2.62), 'lit', parent=c, bevel=0, lo=False); [box((.06, .07, .6), (s * 1.03, -.6 + i * .6, 2.62), 'dark', parent=c, bevel=0, lo=False) for i in range(3)]
    box((1.7, .04, .55), (0, -1.11, 2.62), 'lit', parent=c, bevel=0, lo=False); [box((.07, .06, .6), (-.55 + i * .55, -1.13, 2.62), 'dark', parent=c, bevel=0, lo=False) for i in range(3)]
    corrugated(2.5, 2.8, (0, 0, 3.22), 'zinc', (6, 0, 0), 9, .05, c); eye(.26, (-.5, -1.2, 3.5), (90, 0, 0), c); strut((.6, .6, 3.2), (.6, .6, 5.6), .045, 'dark', parent=c, lo=True); [strut((.1, .6, z), (1.1, .6, z), .025, 'zinc', parent=c, lo=True, n=4) for z in (4.4, 4.8, 5.2)]
    folded('Tower', None, (3.6, 4.3, 6.4), (0, 0, -7.0), tower)
    folded('Banner_1', None, (3.6, 2.94, 9.8), (0, 0, -7.4), banner); folded('Banner_2', None, (3.6, 2.94, 7.2), (0, 0, -7.4), lambda: [box((1.1, .05, 1.8), (3.6, 2.94, 6.35), 'team', bevel=0), box((1.2, .08, .10), (3.6, 2.94, 5.45), 'steel', lo=True)])
    for k, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))): folded(f'Gallery_{k + 1}', 'Shack', (3.6, 4.3, 2.8), (-sx * .92, -sy * .76, 0), lambda: gallery(sx, sy))
    folded('Dish_Mast', 'Shack', (3.1, 5.0, 6.2), (0, 0, -2.0), lambda: strut((3.1, 5.0, 5.6), (3.1, 5.0, 6.75), .09, 'steel', lo=True))
    folded('Dish', 'Dish_Mast', (3.1, 5.0, 6.8), (.5, -.7, -2.7), lambda: dish(1.08, (3.1, 5.0, 6.8), 'zinc', grow.DISH, .34), grow.inverse(grow.DISH))
    for k, sx in enumerate((-1, 1)): folded(f'Lamp_{k + 1}', 'Shack', (3.6 + sx * .95, 2.95, 6.0), (-sx * .4, 1.1, -2.0), lambda: eye(.26, (3.6 + sx * .95, 2.95, 6.0), (84, 0, sx * 10)))
    folded('Hangar', None, (-.2, 4.0, 2.8), (0, 0, -3.0), hangar)
    folded('Jump_2', None, (-3.55, -5.72, 2.74), (.15, 3.52, -2.29), jump, (0, 0, -10)); folded('Jump_Legs', None, (-3.4, -8.3, 0), (0, 0, -4), lambda: [strut((x, -8.35, -.3), (x, -8.35, 3.7), .07, 'rust', lo=True) for x in (-3.64, -2.24)])


def tower():
    """What the shack stands on: rust below, yellow above, and a ladder."""
    lattice((3.6, 4.3, 2.7), 3.7, 2.0, 1.7, 'rust', 'rustd', 3, .10); lattice((3.6, 4.3, 6.4), 3.4, 1.7, 1.5, 'yellow', 'rustd', 3, .09)
    [strut((4.35, 3.35 + d, 2.8), (4.35, 3.35 + d, 9.8), .035, 'zinc', lo=False) for d in (-.18, .18)]; [strut((4.35, 3.17, 3.0 + .34 * i), (4.35, 3.53, 3.0 + .34 * i), .025, 'zinc', lo=False) for i in range(20)]


def banner():
    box((1.1, .05, 2.6), (3.6, 2.94, 8.55), 'team', bevel=0); [box((1.2, .08, .10), (3.6, 2.94, z), 'steel', lo=True) for z in (9.85, 7.25)]
    ring(.34, .10, .05, (3.6, 2.90, 8.6), 'bone', (90, 0, 0)); cyl(.12, .05, (3.6, 2.90, 8.6), 'bone', (90, 0, 0), bevel=0, lo=False)


def gallery(sx, sy):
    """A quarter of the walkway round the shack. All four rest inside it."""
    c = pivot((3.6, 4.3, 2.85), (0, 0, -4)); n = 6; arc = [(sx * 2.0 * math.cos(R(90 * i / n)), sy * 2.0 * math.sin(R(90 * i / n))) for i in range(n + 1)]
    panel([(0, 0), *arc], .10, (0, 0, 0), 'steel', parent=c, lo=True)
    for a, b in list(zip(arc, arc[1:])) if hi() else [(arc[0], arc[2]), (arc[2], arc[4]), (arc[4], arc[6])]: strut((*a, .75), (*b, .75), .045, 'yellow', parent=c, lo=True)
    [strut((*arc[i], 0), (*arc[i], .75), .035, 'yellow', parent=c, lo=True) for i in (1, 3, 5)]


def hangar():
    """A round-roofed hangar at the back of the deck."""
    h = pivot((-.2, 4.0, 2.8)); n = 9
    for k, m in enumerate(('rust', 'team', 'zinc')):
        for i in range(n):
            a = R(180 / n * (i + .5)); patch = 'uef' if (k, i) == (0, 6) else 'aeon' if (k, i) == (2, 2) else m
            if hi() or k == 0: box((.09, .98 if hi() else 2.90, 2 * 2.24 * math.sin(R(90 / n)) + .03), (math.cos(a) * 2.16, -.95 + k * .95 if hi() else 0, math.sin(a) * 2.16), patch, (0, -math.degrees(a), 0), .01, h, lo=True)
    for y in (-1.44, 0, 1.44):
        for i in range(n): a, b = R(180 / n * i), R(180 / n * (i + 1)); beam((math.cos(a) * 2.25, y, math.sin(a) * 2.25), (math.cos(b) * 2.25, y, math.sin(b) * 2.25), .12, .12, 'yellow' if y < -1 else 'rustd', h, lo=y != 0)
    wall = [(2.1 * math.cos(R(180 / 8 * i)), 2.1 * math.sin(R(180 / 8 * i))) for i in range(9)]; panel(wall, .08, (0, 1.3, 0), 'dark', (90, 0, 0), 0, h, lo=True)
    box((1.6, .06, .8), (0, 1.22, .8), 'ember', parent=h, bevel=0, lo=True); [box((.5, .06, .16), (x, 1.2, 1.55), 'lit', parent=h, bevel=0, lo=False) for x in (-.8, 0, .8)]
    eye(.26, (0, -1.56, 2.36), (84, 0, 0), h); [strut((x, -1.2, .06), (x, 1.2, .06), .05, 'yellow', parent=h, lo=False) for x in (-1.0, 1.0)]


def jump():
    """The second ski jump."""
    w = pivot((-3.55, -5.72, 2.74), (0, 0, 13)); long = 3.3; high = 1.6; n = 6 if hi() else 4
    if hi():
        for k in range(12): u = (k + .5) / 12; box((2.0, long / 12 + .02, .08), (0, -long * u, .06 + high * u * u), 'wood' if k % 5 else 'zinc', (-math.degrees(math.atan(2 * high * u / long)), 0, 0), .004, w)
    else:
        for i in range(n): u, v = i / n, (i + 1) / n; beam((0, -long * u, .06 + high * u * u), (0, -long * v, .06 + high * v * v), 2.0, .08, 'wood', w)
    for x in (-.92, .92):
        for i in range(n): u, v = i / n, (i + 1) / n; beam((x, -long * u, high * u * u - .10), (x, -long * v, high * v * v - .10), .13, .22, 'yellow', w)
    stripes(1.9, .28, (0, -long - .02, high - .04), (90, 0, 0), 6, w, lo=True)


def slipway():
    """Naval factory: a floating yard that builds hulls over its side. It floats, so 0 is the water."""
    kit.coarse(.5, .13); W = -3.85      # the deck's middle is the unit's
    for x in (1.0, 2.9, 4.8, 6.7):
        for i in range(12): drum(.62, 1.7, (x + W, -10.2 + i * 1.86, .10), ('rust', 'rustd', 'team', 'yellow', 'rust', 'zinc', 'rustd')[(i * 3 + int(x)) % 7], (90, 0, 0)) if hi() or x in (1.0, 6.7) else None
    box((7.6, 22.8, .30), (0, 0, .80), 'dark', bevel=.04); q = pivot((0, 0, 1.0)); planks(7.4, 22.4, 0, 38, 'x', parent=q)
    for y, x, m in ((-6, 5.2, 'steel'), (2.4, 2.0, 'rust'), (7.5, 2.4, 'zinc'), (-9.4, 2.2, 'uef')): plate(2.0, 1.6, (x + W, y, 1.08), m, (0, 0, y), .05, lo=False)
    for x in (-5.6, -1.6): beam((x + W, -9.6, .15), (x + W, 9.6, .15), .40, .40, 'wood')
    for i in range(7): beam((-6.0 + W, -9 + i * 3, -.12), (.2 + W, -9 + i * 3, -.12), .30, .26, 'wood')
    for k, (y, h) in enumerate(((-6.2, 7.0), (5.6, 8.4))): lattice((1.6 + W, y, 1.0), h, 1.5, .9, 'rust', 'rustd', 5, .10)
    eye(.34, (1.6 + W, -6.75, 7.2), (90, 0, 0))
    container((2.5, 6.2, 2.3), (5.9 + W, -1.0, 1.04), 'rust', (0, 0, 1)); container((2.5, 4.8, 2.3), (5.8 + W, 5.6, 1.04), 'team', (0, 0, -2)); container((2.5, 4.6, 2.2), (5.9 + W, -.6, 3.36), 'zinc', (0, 0, 5))
    s = pivot((5.9 + W, -7.6, 1.04)); box((2.6, 3.0, 2.0), (0, 0, 1.0), 'rustd', parent=s, bevel=.04); corrugated(3.0, 3.5, (0, 0, 2.12), 'rust', (0, 7, 0), 9, .05, s); box((1.4, .05, .7), (0, -1.52, 1.25), 'lit', parent=s, bevel=0, lo=False); [box((.08, .08, .8), (-.45 + i * .45, -1.54, 1.25), 'dark', parent=s, bevel=0, lo=False) for i in range(3)]; pipe(.20, 2.4, (.8, .9, 2.9), 'dark', parent=s)
    bone('Smoke_1', None, (6.7 + W, -6.7, 5.3), UP, use=False)
    heap((1.3, 1.5), 1.1, (3.4 + W, 1.6, 1.05), 26, .36, 4); [tyre(.55, .3, (7.72 + W, -9.6 + i * 2.4, .85), (0, 90, 0)) for i in range(9)]; [tyre(.55, .3, (.02 + W, -10.2 + i * 2.55, .85), (0, 90, 0)) for i in range(9)]
    [cyl(.20, .5, (x + W, y, 1.3), 'dark', lo=True, lon=8) for x in (.6, 7.2) for y in (-10.6, 10.6)]; strut((7.0 + W, 10.4, 1.0), (7.0 + W, 10.4, 5.2), .06, 'dark', lo=True); rag((7.0 + W, 10.4, 4.7), 1.2, rot=(90, 0, 160))
    # the hull nobody ordered: it goes away while a real one is built
    bone('Hull', None, (-3.6 + W, 0, .6)); beam((-3.6 + W, -7.6, .60), (-3.6 + W, 7.4, .60), .28, .30, 'rustd')
    for i in range(12):
        y = -6.6 + i * 1.2; w = 1.55 * min(1, (i + 1.3) / 4.4) * (1 if i < 9 else 1 - (i - 8) * .06); h = 1.9 + (.4 if i < 2 else 0)
        for sd in (-1, 1): hose([(-3.6 + W, y, .62), (-3.6 + W + sd * w * .75, y, .80), (-3.6 + W + sd * w, y, 1.5), (-3.6 + W + sd * w * 1.05, y, h + .5)], .065, 'rust', lo=True)
    for z, m in ((.95, 'steel'), (1.45, 'rust'), (1.95, 'team')):
        for i in range(5): box((.05, 1.55, .46), (-3.6 + W - 1.55 * (.82 + .1 * (z > 1)) - .06, -.4 + i * 1.5, z), m if i != 2 else 'zinc', (0, 8, 0), .01, lo=hi())
        if not hi(): box((.05, 7.5, .46), (-3.6 + W - 1.55 * (.82 + .1 * (z > 1)) - .06, 2.6, z), m, (0, 8, 0), lo=True)
    # hammerhead cranes
    for k, (y, h) in enumerate(((-6.2, 7.0), (5.6, 8.4))):
        at = (1.6 + W, y, 1.0 + h); bone(f'Crane_{k + 1}', None, at); c = pivot(at); cyl(.62, .34, (0, 0, .14), 'dark', parent=c); jib((2.9, 0, .5), (-6.6, 0, .5), .7, 'yellow', 'rust', 13, .075, c)
        box((1.3, 1.0, .9), (2.7, 0, .55), 'dark', parent=c, bevel=.05); wedge([(-.55, 0), (.45, 0), (.45, .95), (-.25, .95), (-.55, .45)], 1.0, (-.7, -.75, -.35), 'team', (0, 0, 90), .04, c); strut((0, 0, .8), (0, 0, 2.2), .08, 'steel', parent=c, lo=True); [strut((0, 0, 2.2), (x, 0, 1.0), .035, 'dark', parent=c, lo=True, n=4) for x in (2.8, -3.0, -6.3)]
        x = -5.2; bone(f'Trolley_{k + 1}', f'Crane_{k + 1}', (at[0] + x, y, at[2])); box((.7, .8, .3), (x, 0, .30), 'steel', parent=c, lo=True); [strut((x + sd * .2, 0, .2), (x + sd * .2, 0, -h * .32), .04, 'dark', parent=c, lo=True, n=4) for sd in (-1, 1)]; box((.7, .3, .34), (x, 0, -h * .33), 'yellow', parent=c, lo=True)
        claw((x, 0, -h * .33 - .22), 1.8, 4, (0, 0, 30), 1, c) if y > 0 else hook((x, 0, -h * .33 - .3), .36, c)
    arm('Arm_1', (.9 + W, -3.0, 1.05), -1, 2.1, 1.6); arm('Arm_2', (.9 + W, 9.0, 1.05), -1, 2.1, 1.6)
    bone('Attachpoint', None, (-3.6 + W, 0, 0), use=False)


# ---------- economy ----------
def nodder():
    """Mass extractor: a nodding pump."""
    for x in (-.62, .62): beam((x, -1.75, .12), (x, 1.75, .12), .24, .24)
    for y in (-1.5, -.5, .5, 1.5): beam((-1.0, y, .30), (1.0, y, .30), .22, .14)
    box((1.3, 1.5, .08), (0, .95, .41), 'steel', lo=True)
    for s in (-1, 1): strut((s * .55, -.62, .36), (s * .12, 0, 2.30), .065, 'yellow'); strut((s * .55, .55, .36), (s * .12, 0, 2.30), .065, 'yellow'); strut((s * .40, -.40, .98), (s * .40, .36, .98), .035, 'rust')
    strut((-.42, -.43, .92), (.42, -.43, .92), .035, 'rust'); cyl(.10, .56, (0, 0, 2.34), 'dark', (0, 90, 0))
    cyl(.18, .46, (0, -1.98, .55), 'rust'); ring(.27, .10, .10, (0, -1.98, .80), 'steel'); cyl(.36, .12, (0, -1.98, .30), 'dark'); bolts(.28, 8, (0, -1.98, .38), .035); cyl(.10, .34, (.26, -1.98, .56), 'steel', (0, 90, 0)); ring(.17, .03, .03, (.46, -1.98, .56), 'redline', (0, 90, 0))
    box((.42, .55, .80), (0, 1.18, .80), 'rustd', bevel=.03)
    box((.55, .50, .42), (.66, 1.62, .66), 'uef', bevel=.04); [box((.60, .03, .36), (.66, 1.44 + i * .09, .68), 'dark', bevel=0, lo=False) for i in range(5)]; pipe(.05, .56, (.80, 1.74, 1.10), 'dark'); drum(.18, .5, (-.74, 1.72, .68), 'team')
    hose([(.44, -1.98, .56), (.86, -1.7, .50), (.96, -.6, .50), (.98, .5, .50)], .075, 'zinc'); cyl(.30, .84, (.98, .82, .78), 'rust', n=20); sph(.30, (.98, .82, 1.20), 'rust', (1, 1, .4)); gauge(.13, (.98, .50, .90), a=30); [tyre(.30, .18, (-1.0, -1.35, .10 + i * .18), (0, 0, i * 30)) for i in range(2)]
    bone('Smoke', None, (.80, 1.74, 1.42), UP, use=False)
    # the beam and its horse's head
    bone('Beam', None, (0, 0, 2.40)); b = pivot((0, 0, 2.40), (-13, 0, 0)); box((.20, 3.0, .28), (0, .0, .10), 'rust', parent=b, bevel=.02); [box((.24, 2.9, .05), (0, 0, z), 'rustd', parent=b, lo=False) for z in (-.04, .24)]; plate(.5, .3, (.12, .55, .10), 'team', (0, 90, 0), .03, parent=b, lo=True); plate(.5, .3, (-.12, .55, .10), 'team', (0, 90, 0), .03, parent=b, lo=True)
    prof = [(0, .42)] + [(-.62 * math.cos(R(a)), .10 + .72 * math.sin(R(a))) for a in range(38, -64, -12 if hi() else -25)] + [(0, -.38)]
    wedge(prof, .26, (0, -1.42, 0), 'yellow', bevel=.02, parent=b); eye(.13, (0, -1.92, .34), (62, 0, 0), b); box((.30, .10, .06), (0, -1.60, .50), 'dark', (20, 0, 0), parent=b, lo=False)
    bone('String', None, (0, -1.98, 2.0))
    for x in (-.08, .08): strut((x, -1.98, 2.62), (x * .5, -1.98, 1.32), .022, 'dark', lo=True, n=4)
    cyl(.05, 1.0, (0, -1.98, .95), 'zinc', lo=True)
    # crank, weights and their rods
    bone('Crank', None, (0, 1.18, .98)); cyl(.12, 1.0, (0, 1.18, .98), 'dark', (0, 90, 0)); disc_teeth(.44, .07, (-.62, 1.18, .98), 'rust', (0, 90, 0), 22, .12, lot=11)
    for s in (-1, 1): q = pivot((s * .36, 1.18, .98), (-40, 0, 0)); box((.08, .22, 1.10), (0, 0, 0), 'steel', parent=q); wedge([(-.34, -.62), (.34, -.62), (.26, -.18), (-.26, -.18)], .16, (s * .06, 0, 0), 'yellow', bevel=.02, parent=q)
    bone('Rods', None, (0, 1.53, 1.40))
    for s in (-1, 1): strut((s * .44, 1.53, 1.40), (s * .13, 1.42, 2.18), .045, 'zinc', lo=True); cyl(.07, .10, (s * .44, 1.53, 1.40), 'dark', (0, 90, 0), lo=False)


def flywheel():
    """Power generator: a ship's engine and its flywheel."""
    box((3.0, 3.2, .16), (0, 0, .08), 'dark', bevel=.03); [beam((-1.4, y, .24), (1.4, y, .24), .22, .16) for y in (-1.2, -.4, .4, 1.2)]
    for s in (-1, 1): wedge([(-.5, .3), (.5, .3), (.16, 1.34), (-.16, 1.34)], .10, (-.95 + s * .24, .10, 0), 'rustd', bevel=.02)
    box((1.5, 1.9, .62), (.42, .10, .62), 'dark', bevel=.05)
    for y, rr, h, m in ((-.58, .30, .92, 'rust'), (.08, .25, .74, 'zinc'), (.68, .33, 1.06, 'uef')):
        cyl(rr, h, (.45, y, .92 + h / 2), m); [ring(rr * 1.18, rr * .2, .035, (.45, y, 1.08 + i * .10), 'steel') for i in range(int(h / .13))]; cyl(rr * .55, .12, (.45, y, .98 + h), 'dark', lo=True); hose([(.45 + rr, y, .80 + h * .8), (.95, y, .9 + h * .5), (1.16, y * .4 + .5, 1.0)], .055, 'copper')
    pipe(.12, 1.5, (1.18, .64, 1.70), 'dark', (0, 4, 0)); ring(.16, .05, .08, (1.23, .64, 2.40), 'rust', (0, 4, 0)); bone('Smoke', None, (1.24, .64, 2.50), UP, use=False)
    d = pivot((.55, -1.22, .70)); cyl(.40, .84, (0, 0, 0), 'steel', (0, 90, 0), parent=d); [ring(.43, .05, .09, (-.30 + i * .15, 0, 0), 'copper', (0, 90, 0), parent=d) for i in range(5)]; eye(.17, (-.02, -.40, .10), (90, 0, 0), d); box((.7, .34, .12), (0, 0, -.42), 'rustd', parent=d, lo=False)
    beam((-.95, -.96, 1.30), (.05, -1.24, .92), .10, .03, 'rubber')
    for x, y in ((1.20, -1.2), (1.20, -.7)): strut((x, y, .3), (x, y, 1.4), .05, 'wood'); [cyl(.12 - .015 * i, .06, (x, y, 1.42 + i * .09), 'bone', lo=False) for i in range(3)]; None if hi() else cyl(.11, .24, (x, y, 1.50), 'bone', lo=True, lon=6)
    if hi(): hose([(1.2, -1.2, 1.66), (.9, -1.2, 1.40), (.7, -1.2, 1.10)], .025); hose([(1.2, -.7, 1.66), (1.2, -.95, 1.52), (1.2, -1.2, 1.66)], .02)
    corrugated(1.5, 1.2, (.6, .95, 2.62), 'team', (-10, 6, 4), 7, .04); [strut((x, y, .3), (x, y, 2.55), .04, 'steel') for x, y in ((-.05, 1.45), (1.25, 1.45), (-.05, .55))]; plate(.7, .5, (.45, 1.08, .64), 'aeon', (90, 0, 180), .04, lo=False)
    drum(.24, .7, (-.55, 1.20, .60), 'yellow'); [tyre(.32, .18, (-1.2, -1.25, .26 + i * .17), (0, 0, 40 * i)) for i in range(2)]; gauge(.14, (.05, -.88, .86), a=70)
    bone('Wheel', None, (-.95, .10, 1.32)); w = pivot((-.95, .10, 1.32), (0, 90, 0)); ring(1.18, .22, .24, (0, 0, 0), 'rust', parent=w, n=40, lo=True); ring(1.20, .06, .10, (0, 0, 0), 'steel', parent=w, n=40); cyl(.22, .42, (0, 0, 0), 'dark', parent=w)
    for i in range(6): q = pivot((0, 0, 0), (0, 0, 60 * i + 12), w); box((.86, .12, .10), (.54, 0, 0), 'yellow' if i % 3 else 'team', parent=q, lo=True)
    cyl(.11, .9, (-.55, .10, 1.32), 'steel', (0, 90, 0), lo=True, lon=8)


def kettle():
    """Hydrocarbon plant: a boiler sat on the vent."""
    kit.coarse(.26, .08)
    cyl(3.9, .22, (0, 0, .11), 'dark', n=40); deck(5.4, 5.4, .26, 4, 4); cyl(1.9, .16, (0, 0, .34), 'yellow', n=36); cyl(1.45, .06, (0, 0, .41), 'ember', bevel=0, lo=False)
    for i in range(6): a = R(60 * i + 12); strut((math.cos(a) * 2.2, math.sin(a) * 2.2, .2), (math.cos(a) * 1.7, math.sin(a) * 1.7, 1.5), .14, 'steel', lo=True); box((.5, .5, .12), (math.cos(a) * 2.2, math.sin(a) * 2.2, .28), 'rustd', (0, 0, 60 * i), lo=False)
    cyl(1.35, .5, (0, 0, 1.15), 'dark', r2=1.95, n=32); cyl(1.95, 2.5, (0, 0, 2.62), 'rust', n=36, bevel=.03); sph(1.95, (0, 0, 3.86), 'rust', (1, 1, .52)); cyl(.62, .34, (0, 0, 4.92), 'steel', n=24); bolts(.50, 10, (0, 0, 5.1), .05)
    for z in (1.5, 2.3, 3.1, 3.8): ring(2.02, .08, .16, (0, 0, z), 'rustd', n=40); bolts(2.03, 28, (0, 0, z), .035)
    if hi():
        for a, z, m, w, h in ((-38, 2.7, 'team', 1.3, .62), (152, 2.7, 'team', 1.3, .62), (60, 2.7, 'zinc', 1.0, .6), (96, 1.9, 'uef', .9, .6), (-80, 1.9, 'yellow', .9, .55), (210, 1.9, 'sera', 1.0, .6)):
            q = pivot((0, 0, z), (0, 0, a)); n = 5; [box((w / n + .03, .06, h), (math.sin(R((i - 2) * w / n * 28)) * 2.0, -math.cos(R((i - 2) * w / n * 28)) * 2.0, 0), m, (0, 0, (i - 2) * w / n * 28), .01, q) for i in range(n)]
        for a in (45, 215): q = pivot((0, 0, 3.86), (0, 0, a)); [box((.5, .9, .05), (x, -1.02, .84), 'team', (31, 0, 0), .01, q) for x in (-.27, .27)]
    q = pivot((0, 0, 0), (0, 0, 6)); eye(.40, (0, -2.0, 3.30), (90, 0, 0), q); gauge(.42, (-.95, -1.80, 2.35), (90, 0, -28), 65, q, lo=True); gauge(.26, (-1.05, -1.72, 3.2), (90, 0, -32), -30, q)
    box((1.3, .5, 1.0), (.55, -1.78, 1.55), 'dark', (0, 0, 16), .05); box((.8, .05, .5), (.62, -2.04, 1.52), 'ember', (0, 0, 16), 0, lo=False); [box((.05, .07, .56), (.34 + i * .19, -2.10 + i * .055, 1.52), 'dark', bevel=0, lo=False) for i in range(4)]
    for k, (a, rr, h, m) in enumerate(((118, .34, 6.8, 'dark'), (150, .26, 5.6, 'zinc'), (82, .30, 6.1, 'rust'))):
        x, y = math.cos(R(a)) * 2.4, math.sin(R(a)) * 2.4; pipe(rr, h, (x, y, h / 2 + .2), m); ring(rr * 1.3, rr * .3, .2, (x, y, h + .05), 'dark'); ring(rr * 1.12, .05, .14, (x, y, h * .7), 'yellow'); hose([(x, y, 2.2), (x * .8, y * .8, 2.2)], .2, 'steel', lo=False); bone(f'Smoke_{k + 1}', None, (x, y, h + .3), UP, use=False)
    cyl(2.62, .06, (0, 0, 3.52), 'steel', n=40)
    ring(2.62, .035, .05, (0, 0, 4.10), 'yellow', n=40, lo=True); [strut((math.cos(R(a)) * 2.6, math.sin(R(a)) * 2.6, 3.5), (math.cos(R(a)) * 2.6, math.sin(R(a)) * 2.6, 4.12), .03, 'yellow', lo=a % 48 == 0) for a in range(0, 360, 24)]
    for s in (-1, 1):
        t = pivot((s * 3.0, .2, .3), (0, 0, s * 8)); cyl(.62, 1.9, (0, 0, .62), 'zinc' if s < 0 else 'steel', (90, 0, 0), parent=t, n=28); [ring(.68, .08, .14, (0, y, .62), 'rustd', (90, 0, 0), parent=t) for y in (-.7, 0, .7)]; [ring(.70, .05, .10, (0, -.35 + i * .14, .62), 'copper', (90, 0, 0), parent=t) for i in range(6)]; box((1.0, 1.7, .2), (0, 0, .1), 'dark', parent=t); hose([(0, .8, 1.1), (-s * .2, 1.0, 1.9), (-s * .9, .5, 2.4), (-s * 1.3, .3, 2.5)], .17, 'copper', t, lo=True); ring(.5, .07, .16, (0, -1.02, .62), 'yellow', (90, 0, 0), parent=t, lo=True)
    hose([(0, 0, 5.1), (-.2, -.5, 5.6), (-1.3, -1.4, 5.0), (-1.9, -1.6, 3.6)], .13, 'copper', lo=True); drum(.32, .9, (2.6, -2.3, .7), 'team'); drum(.32, .9, (2.0, -2.7, .7), 'yellow'); heap((.8, .7), .6, (-2.5, -2.4, .25), 14, .26, 2)
    for s, name in ((-1, 'Fan_Right'), (1, 'Fan_Left')):
        c, n = math.cos(R(s * 8)), math.sin(R(s * 8)); at = (s * 3.0 + 1.02 * n, .2 - 1.02 * c, .92); bone(name, None, at, (0, 0, s * 8)); blades(.46, at, (90, 0, s * 8), 6, .12)


def battery():
    """Energy storage: copper-wound drums and a pallet of old batteries."""
    box((3.0, 3.0, .14), (0, 0, .07), 'dark', bevel=.03); [beam((-1.4, y, .22), (1.4, y, .22), .24, .16) for y in (-1.15, -.4, .4, 1.15)]
    for x, y, rr, h, m in ((-.62, .55, .55, 1.70, 'rust'), (.68, .62, .50, 2.05, 'team'), (.05, -.42, .44, 1.40, 'yellow')):
        n = int(h * .62 / .085); top = .54 + n * .085
        if hi():
            cyl(rr, h, (x, y, .32 + h / 2), m, n=28, bevel=.02); [ring(rr * 1.12, rr * .14, .060, (x, y, .52 + i * .085), 'copper', n=28) for i in range(n)]; ring(rr * 1.18, rr * .2, .07, (x, y, .46), 'dark', n=28); ring(rr * 1.18, rr * .2, .07, (x, y, top), 'dark', n=28)
            [cyl(rr * (.46 - .05 * i), .07, (x, y, .38 + h + i * .10), 'bone', n=20) for i in range(5)]; sph(rr * .22, (x, y, .38 + h + .54), 'lit' if m == 'team' else 'copper')
        else:
            cyl(rr * 1.14, top - .40, (x, y, .43 + (top - .40) / 2), 'copper', lo=True, lon=14); cyl(rr * 1.01, .32 + h - top + .1, (x, y, (.32 + h + top) / 2), m, lo=True, lon=14); cyl(rr * .46, .56, (x, y, .34 + h + .26), 'bone', r2=rr * .24, lo=True, lon=8); sph(rr * .22, (x, y, .38 + h + .54), 'copper', lo=True)
    hose([(-.62, .55, 2.55), (-.1, .8, 2.45), (.68, .62, 2.92)], .035); hose([(.05, -.42, 2.26), (.5, .0, 2.3), (.68, .62, 2.92)], .035); hose([(-.62, .55, 2.55), (-.45, -.1, 2.1), (.05, -.42, 2.26)], .03)
    for i in range(4):
        for j in range(2):
            x, z = -1.08 + i * .56, .40 + j * .46; box((.48, .42, .34), (x, -1.18, z), ('dark', 'uef', 'dark', 'rustd', 'team', 'dark', 'cybran', 'zinc')[i + 4 * j], bevel=.03, lo=True); [cyl(.035, .06, (x + s * .14, -1.18, z + .19), 'copper' if s > 0 else 'zinc', bevel=0) for s in (-1, 1)]
    box((2.4, .50, .05), (-.24, -1.18, .60), 'steel', lo=True); [strut((x, -.94, .2), (x, -.94, 1.3), .04, 'steel') for x in (-1.4, .92)]
    if hi(): [hose([(-.94 + i * .56, -1.18, 1.10), (-.80 + i * .56, -1.18, 1.22), (-.66 + i * .56, -1.18, 1.10)], .022, 'redline' if i % 2 else 'rubber') for i in range(3)]
    box((.44, .40, .9), (1.20, -1.05, .60), 'zinc', bevel=.03); eye(.15, (1.20, -1.27, .78), (90, 0, 0)); gauge(.17, (1.44, -1.05, .82), (90, 0, 90), needle=False, lo=True); box((.05, .06, .22), (1.08, -1.28, .42), 'redline', (0, 0, 0), 0); plate(.34, .5, (1.44, -.2, .66), 'sera', (90, 0, 90), .03, lo=True); hose([(1.2, -.9, 1.0), (1.2, -.3, 1.2), (.9, .2, .9)], .04)
    bone('Needle', None, (1.47, -1.05, .82)); box((.02, .035, .15), (1.485, -1.05, .885), 'redline', bevel=0, lo=True)


def skip():
    """Mass storage: a heaped skip and the press that feeds it."""
    [beam((x, -1.5, .10), (x, 1.5, .10), .26, .20) for x in (-1.0, 0, 1.0)]
    s = pivot((0, -.30, .22)); wedge([(-1.10, 0), (.95, 0), (1.30, 1.10), (-1.50, 1.10)], 2.3, (0, 0, 0), 'yellow', bevel=.03, parent=s); box((2.34, 2.7, .10), (0, -.10, 1.10), 'rustd', parent=s, bevel=.02); box((2.14, 2.5, .04), (0, -.10, 1.16), 'hole', parent=s, bevel=0, lo=False)
    for x in (-1, 1): [box((.10, .12, 1.0), (x * 1.18, -.85 + i * .5, .58), 'rustd', parent=s, lo=False) for i in range(4)]; cyl(.10, .24, (x * 1.26, .0, .72), 'dark', (0, 90, 0), parent=s)
    stripes(2.0, .24, (0, -1.34, .72), (110, 0, 0), 7, s, lo=False); plate(.9, .6, (-.45, -1.24, .40), 'team', (110, 0, 0), .04, parent=s, lo=False); eye(.15, (.62, -1.30, .44), (105, 0, 0), s)
    q = pivot((0, 1.22, .2)); [box((.18, .22, 2.8), (x, 0, 1.4), 'rust', parent=q, bevel=.02) for x in (-.72, .72)]; box((1.7, .34, .34), (0, 0, 2.80), 'yellow', parent=q, bevel=.03); cyl(.22, .9, (0, 0, 2.55), 'steel', parent=q); cube_scrap(.74, (0, 0, .74), q); box((1.3, .62, .16), (0, 0, .24), 'dark', parent=q, bevel=.02); hose([(.3, .1, 2.9), (.9, .3, 2.6), (.95, .2, 1.4)], .04, parent=q); drum(.20, .62, (1.12, .1, .36), 'team', parent=q)
    plate(.5, .5, (-1.24, -.5, .84), 'cybran', (90, 0, -90), .03, lo=False)
    bone('Press', None, (0, 1.22, 2.0)); cyl(.12, .7, (0, 0, 1.95), 'zinc', parent=q, lo=True); box((1.1, .56, .18), (0, 0, 1.62), 'dark', parent=q, bevel=.02)
    # what's in it rises with your mass
    bone('Heap', None, (0, -.4, 1.4)); g = random.Random(4)
    for i in range(3):
        for j in range(3): cube_scrap(.62, (-.70 + i * .70, -.95 + j * .74, 1.36 + g.uniform(-.05, .1)), s)
    [cube_scrap(.56, p, s) for p in ((-.36, -.55, 1.92), (.38, -.2, 1.96), (-.10, .25, 1.90), (.05, -.35, 2.45))]
    if hi(): junk(30, (2.0, 2.2), (0, -.1, 1.55), .3, s)


def barricade():
    """Wall section, one unit square. It has three looks, and the script shows one."""
    bone('Turn', None, (0, 0, 0))
    for y in (-.52, .52): beam((-1.04, y, .15), (1.04, y, .15), .34, .28)
    box((2.08, .74, .2), (0, 0, .12), 'dark', lo=True)
    for i in range(5): strut((-.95 + i * .48, .10, .9), (-.95 + i * .48 + (.05, -.04, .03, -.05, .02)[i], -.12, (1.46, 1.38, 1.50, 1.40, 1.45)[i]), .030, 'steel', 6, lo=True)
    hose([(-1.04, -.10, 1.34), (-.5, -.08, 1.27), (0, -.11, 1.38), (.5, -.08, 1.28), (1.04, -.10, 1.34)], .024, 'dark', lo=True)
    bone('Look_1', 'Turn', (0, 0, 0)); g = random.Random(2); [cube_scrap(.78, (-.68 + i * .68, .10, .66 + g.uniform(-.03, .05))) for i in range(3)]; q = pivot((-.34, -.42, .68), (-9, 0, 4)); panel([(-.46, -.40), (.46, -.40), (.46, .16), (.24, .46), (-.32, .46), (-.46, .16)], .06, (0, 0, 0), 'team', (90, 0, 0), .012, q)
    if hi(): box((.60, .02, .20), (-.02, -.04, .27), 'dark', parent=q); box((.16, .04, .035), (-.24, -.05, .06), 'zinc', parent=q)
    q = pivot((.36, .56, .66), (8, 0, 184)); plate(.80, .60, (0, 0, 0), 'zinc', (90, 0, 0), .04, q, lo=True)
    bone('Look_2', 'Turn', (0, 0, 0))
    for i in range(3):
        if hi(): [tyre(.40, .24, (-.66 + i * .68, .06 - (i % 2) * .08, .42 + j * .25), (0, 0, 30 * j)) for j in range(3)]
        else: cyl(.41, .75, (-.66 + i * .68, .06 - (i % 2) * .08, .67), 'rubber', lo=True, lon=12)
    q = pivot((.30, -.50, .66), (-8, 0, -3)); corrugated(1.2, .80, (0, 0, 0), 'rust', (90, 0, 0), 8, .035, parent=q); q = pivot((-.40, .56, .66), (8, 0, 183)); plate(.7, .6, (0, 0, 0), 'team', (90, 0, 0), .04, q, lo=True)
    bone('Look_3', 'Turn', (0, 0, 0)); [beam((-1.0, .02 * i, .42 + i * .24), (1.0, .02 * i, .42 + i * .24), .24, .46) for i in range(3)]; [box((.10, .66, 1.0), (x, .02, .58), 'rustd', lo=True) for x in (-.6, .6)]; plate(.8, .62, (.1, -.31, .68), 'zinc', (82, 0, 3), .04, lo=True); plate(.44, .40, (-.62, -.38, .52), 'uef', (84, 0, -6), .03, lo=True); plate(.7, .5, (.2, .33, .7), 'team', (97, 0, 180), .04, lo=True)


# ---------- defences and sensors ----------
def stovepipe():
    """Point defence: a stove with two barrels on a stack of tyres."""
    cyl(.98, .12, (0, 0, .06), 'dark', n=8, lon=8); [tyre(.80, .34, (.02 * (-1) ** i, .02 * i, .28 + i * .33), (0, 0, 25 * i)) for i in range(2)]; cyl(.56, .30, (0, 0, .84), 'rustd')
    for i in range(7): a = R(51.4 * i + 10); q = pivot((math.cos(a) * 1.02, math.sin(a) * 1.02, .22), (0, -14, math.degrees(a))); box((.10, .56, .52), (0, 0, .12), ('rust', 'zinc', 'yellow', 'rust', 'team', 'steel', 'uef')[i], parent=q, bevel=.02)
    bone('Turret', None, (0, 0, 1.0)); t = pivot((0, 0, 1.0)); cyl(.52, .10, (0, 0, .02), 'steel', parent=t); disc_teeth(.56, .06, (0, 0, .0), 'dark', teeth=26, depth=.1, parent=t, lo=False)
    cyl(.46, .74, (0, .10, .46), 'rust', parent=t, n=24, bevel=.03); ring(.49, .05, .08, (0, .10, .20), 'steel', parent=t); ring(.49, .05, .08, (0, .10, .78), 'steel', parent=t); cyl(.38, .08, (0, .10, .86), 'dark', parent=t); bolts(.44, 12, (0, .10, .84), .028, parent=t); plate(.42, .36, (.02, .20, .905), 'team', (0, 0, 8), .03, t, lo=False)
    box((.80, .34, .56), (0, -.30, .46), 'rustd', parent=t, bevel=.04); eye(.12, (0, -.50, .84), (80, 0, 0), t); box((.36, .16, .05), (0, -.50, 1.0), 'dark', (14, 0, 0), parent=t, lo=False)
    for s, m in ((-1, 'team'), (1, 'bone')): q = pivot((s * .58, -.22, .50), (0, 0, s * 78), t); panel([(-.42, -.40), (.42, -.40), (.42, .14), (.22, .42), (-.28, .42), (-.42, .14)], .06, (0, 0, 0), m, (90, 0, 0), .012, q); box((.54, .08, .20), (-.02, 0, .25), 'dark', parent=q, lo=False)
    pipe(.11, .72, (.16, .30, 1.26), 'dark', (-8, 0, 0), t); q = pivot((.16, .36, 1.70), (-14, 0, 0), t); cyl(.19, .10, (0, 0, 0), 'rust', r2=.03, parent=q, lo=True, lon=8); drum(.18, .5, (-.10, .62, .30), 'yellow', (0, 90, 0), t); hose([(-.30, .60, .40), (-.50, .40, .60), (-.40, -.10, .66)], .04, parent=t)
    bone('Smoke', 'Turret', (.16, .38, 2.76), UP, use=False)
    bone('Turret_Barrel', 'Turret', (0, -.36, 1.50))
    for x, L, m in ((-.22, 1.34, 'steel'), (.22, 1.20, 'dark')):
        pipe(.125, L, (x, -.40 - L / 2, .50), m, (90, 0, 0), t); ring(.17, .06, .16, (x, -.36 - L, .50), 'dark', (90, 0, 0), parent=t); ring(.16, .045, .08, (x, -.70, .50), 'yellow', (90, 0, 0), parent=t)
        if not hi(): cyl(.17, .16, (x, -.36 - L, .50), 'dark', (90, 0, 0), parent=t, lo=True, lon=8)
    strut((-.22, -1.0, .66), (.22, -1.0, .66), .03, 'rust', parent=t)
    bone('Turret_Muzzle_1', 'Turret_Barrel', (-.22, -1.80, 1.50), use=False); bone('Turret_Muzzle_2', 'Turret_Barrel', (.22, -1.66, 1.50), use=False)


def organ():
    """Anti-air turret: a church organ, tuned with a hacksaw. Its case is made lying down, pointing
    forward, because that's how the game aims it. The script stands it up."""
    cyl(.94, .14, (0, 0, .07), 'dark', n=8, lon=8); cyl(.70, .50, (0, 0, .36), 'rustd', r2=.56, n=20); [box((.16, .30, .46), (math.cos(R(a)) * .72, math.sin(R(a)) * .72, .32), ('rust', 'yellow', 'steel')[k % 3], (0, 0, a), .02) for k, a in enumerate(range(20, 380, 60))]
    bone('Turret', None, (0, 0, .64)); t = pivot((0, 0, .64)); disc_teeth(.62, .08, (0, 0, .02), 'steel', teeth=28, depth=.1, parent=t, lo=False); box((1.70, .84, .12), (0, .04, .10), 'dark', parent=t, bevel=.03); [wedge([(-.34, 0), (.40, 0), (.20, .98), (-.10, .98)], .08, (x, 0, .06), 'rust', parent=t) for x in (-.78, .78)]; cyl(.09, 1.74, (0, .04, .92), 'dark', (0, 90, 0), parent=t)
    drum(.15, .62, (.70, .62, .34), 'rust', parent=t); plate(.34, .4, (.83, .04, .52), 'sera', (90, 0, 90), .03, parent=t, lo=True); box((1.1, .40, .10), (-.15, .62, .12), 'dark', parent=t)
    bone('Bellows', 'Turret', (-.15, .62, .82)); q = pivot((-.15, .62, .20), (0, 0, 0), t); [box((.62 - .02 * (i % 2) * 4, .34, .05), (0, 0, .06 + i * .07), 'canvas' if i % 2 else 'rubber', parent=q, bevel=.01, lo=False) for i in range(7)]; box((.68, .40, .05), (0, 0, .56), 'wood', parent=q, lo=True)
    if not hi(): box((.60, .34, .50), (0, 0, .29), 'canvas', parent=q, lo=True)
    at = Vector((0, .04, 1.56)); bone('Turret_Barrel', 'Turret', at); p = pivot((0, .04, .92), (90, 0, 0), t)
    box((1.36, .56, .42), (0, .02, -.02), 'wood', parent=p, bevel=.03); box((1.46, .62, .07), (0, .02, .22), 'yellow', parent=p, lo=True); [box((.08, .60, 1.2), (x, .02, .56), 'wood', parent=p, bevel=.02, lo=True) for x in (-.72, .72)]
    for i, l in enumerate((.98, 1.22, 1.46, 1.72, 1.96, 1.72, 1.50, 1.24, 1.02)):
        x = -.56 + i * .14; m = ('steel', 'zinc', 'copper', 'rust', 'zinc', 'steel', 'copper', 'zinc', 'rust')[i]; pipe(.064, l, (x, -.12, .24 + l / 2), m, parent=p); box((.07, .02, .10), (x, -.186, .50), 'hole', (0, 0, 0), 0, p, lo=False); bone(f'Turret_Muzzle_{i + 1:02}', 'Turret_Barrel', at + Vector((x, -.26 - l, -.12)), use=False)
    for i in range(6): l = (1.0, 1.3, 1.52, 1.44, 1.2, .94)[i]; pipe(.075, l, (-.45 + i * .18, .14, .24 + l / 2), ('rust', 'dark', 'steel', 'dark', 'rust', 'zinc')[i], parent=p)
    box((1.36, .05, .10), (0, -.22, .80), 'team', (0, 0, 0), parent=p, lo=True); box((1.36, .05, .12), (0, .24, .80), 'team', (0, 0, 0), parent=p, lo=True); plate(.5, .34, (.0, -.28, .0), 'team', (90, 0, 0), .03, parent=p, lo=False); eye(.11, (.46, -.30, .0), (90, 0, 0), p); [box((.055, .16, .03), (-.52 + i * .07, -.32, -.20), 'bone' if i % 3 else 'dark', bevel=.003, parent=p) for i in range(8)]


def bottler():
    """Torpedo launcher: gas bottles down a chute, off a raft. It floats, so 0 is the water."""
    [drum(.36, 1.24, (x, y, .06), m, (90, 0, 0)) for x, y, m in ((-.82, -.66, 'rust'), (-.82, .66, 'team'), (.82, -.66, 'yellow'), (.82, .66, 'rust'))]; q = pivot((0, 0, .46)); planks(2.4, 2.7, 0, 9, 'x', parent=q); [beam((x, -1.35, .36), (x, 1.35, .36), .16, .14) for x in (-.9, 0, .9)]
    [cyl(.15, .86, (.96, .70 + i * .32, .98), m, lo=True) for i, m in enumerate(('yellow', 'rust'))]; [sph(.15, (.96, .70 + i * .32, 1.41), m, lo=True) for i, m in enumerate(('yellow', 'rust'))]; strut((-.98, 1.05, .5), (-.98, 1.05, 2.4), .045, 'wood'); eye(.17, (-.98, .92, 2.2), (78, 0, 10)); box((.30, .24, .04), (-.98, .94, 2.46), 'dark', lo=True); rag((-.98, 1.05, 1.76), .5, rot=(90, 0, 40)); [tyre(.30, .16, (x, -.7 + i * .75, .36), (0, 90, 0)) for x in (-1.24, 1.24) for i in range(2)]
    bone('Turret', None, (0, .15, .54)); t = pivot((0, .15, .54)); cyl(.62, .12, (0, 0, .05), 'dark', parent=t); disc_teeth(.66, .06, (0, 0, .04), 'steel', teeth=26, depth=.1, parent=t, lo=False); [wedge([(-.40, 0), (.50, 0), (.42, .92), (.16, .92)], .07, (x, 0, .08), 'rust', parent=t) for x in (-.64, .64)]; plate(.50, .42, (.70, -.24, .38), 'cybran', (90, 0, 90), .03, parent=t, lo=True)
    c = pivot((0, .26, .84), (24, 0, 0), t); strut((-.58, -.90, -.05), (.58, -.90, -.05), .035, 'steel', parent=c); drum(.19, .9, (0, .92, .28), 'rust', (0, 90, 0), t); hose([(0, .92, .46), (0, .80, .80), (0, .5, .86)], .025, 'rope', t)
    for x in (-.31, .31): box((.52, 2.1, .05), (x, -.30, -.20), 'steel', parent=c); [box((.04, 2.1, .22), (x + s * .26, -.30, -.10), 'yellow' if s * x > 0 else 'rustd', parent=c, lo=True) for s in (-1, 1)]
    for k, x in enumerate((-.31, .31)):
        by = -.10 if x < 0 else -.62; at = Vector((x, .41 + by * math.cos(R(24)), 1.38 + by * math.sin(R(24)))); bone(f'Bottle_{k + 1}', 'Turret', at)
        b = pivot((x, by, .02), (90, 0, 0), c); m = 'team' if x < 0 else 'bone'; cyl(.185, 1.10, (0, 0, 0), m, parent=b, n=20); sph(.185, (0, 0, .55), m, (1, 1, .9), parent=b); cyl(.05, .10, (0, 0, .74), 'copper', parent=b); ring(.19, .03, .08, (0, 0, .30), 'redline', parent=b); ring(.20, .03, .05, (0, 0, -.40), 'dark', parent=b)
        for j in range(4): w = pivot((0, 0, -.62), (0, 0, 90 * j), b); panel([(.05, -.12), (.24, -.16), (.24, .06), (.10, .12)], .02, (0, 0, 0), 'zinc', (90, 0, 0), .003, w, lo=True)
        for j in range(3): w = pivot((0, 0, -.76), (0, 0, 120 * j), b); box((.17, .07, .012), (.10, 0, 0), 'copper', (30, 0, 0), .002, w)
        bone(f'Turret_Muzzle_{k + 1}', 'Turret', (x, -1.05, .70), use=False)


def bigear():
    """Radar: a patched dish and every aerial in the street."""
    box((2.0, 2.0, .12), (0, 0, .06), 'dark', bevel=.03); lattice((0, 0, .12), 2.3, 1.10, .46, 'wood', 'rust', 3, .07); [box((.5, .5, .10), (sx * .62, sy * .62, .15), 'rustd', lo=False) for sx in (-1, 1) for sy in (-1, 1)]; box((.8, .8, .10), (0, 0, 2.44), 'steel', lo=True)
    h = pivot((0, 0, .12)); box((.72, .66, .9), (0, -.05, .45), 'team', parent=h, bevel=.03); corrugated(.95, .95, (0, -.05, .95), 'rust', (8, 0, 0), 6, .03, h); eye(.13, (.0, -.42, .62), (90, 0, 0), h); box((.40, .03, .16), (0, -.40, .30), 'dark', parent=h, lo=False); [strut((sx * .95, sy * .95, .12), (sx * .2, sy * .2, 2.4), .014, 'dark', lo=True, n=4) for sx in (-1, 1) for sy in (-1, 1)]; drum(.16, .5, (.80, -.70, .37), 'yellow'); hose([(.80, -.62, .5), (.6, -.3, .7), (.34, -.1, .6)], .03); plate(.32, .32, (-.37, .02, .62), 'aeon', (90, 0, -90), .03, h, lo=False)
    bone('Dish', None, (0, 0, 2.6)); cyl(.26, .26, (0, 0, 2.58), 'dark'); disc_teeth(.36, .06, (0, 0, 2.56), 'rust', teeth=20, depth=.12, lot=10); t = pivot((0, 0, 2.7)); strut((0, 0, 0), (0, .0, .60), .09, 'steel', parent=t); dish(1.05, (0, -.12, .74), 'zinc', (64, 0, 0), .34, t); [strut((0, .0, .55), (x, .0 - .1, .95), .035, 'rust', parent=t) for x in (-.6, .6)]
    for a, m in ((200, 'team'), (325, 'rust'), (80, 'bone')): q = pivot((0, -.12, .74), (64, 0, 0), t); w = pivot((0, 0, 0), (0, 0, a), q); panel([(.42, -.22), (.94, -.36), (1.0, .10), (.86, .40), (.44, .22)], .02, (0, 0, .11), m, (0, -20, 0), .004, w, lo=False)
    box((.50, .60, .36), (0, .55, .42), 'dark', parent=t, bevel=.03); plate(.44, .5, (0, .55, .615), 'team', (0, 0, 4), .03, t, lo=False); dish(.36, (.86, .18, .34), 'yellow', (70, 0, 30), .3, t); strut((0, .1, .3), (.86, .18, .30), .04, 'steel', parent=t); dish(.28, (-.80, .22, .22), 'steel', (75, 0, -40), .3, t); strut((0, .1, .2), (-.80, .22, .2), .035, 'steel', parent=t)
    strut((0, .30, .5), (0, .34, 2.05), .03, 'steel', parent=t); [strut((-.5 + .07 * i, .33, 1.2 + i * .18), (.5 - .07 * i, .33, 1.2 + i * .18), .02, 'zinc', parent=t, lo=True, n=4) for i in range(5)]; rag((0, .34, 1.98), .46, rot=(90, 0, 15), parent=t)
    bone('Light', 'Dish', (0, .34, 4.78), UP, use=False)


def divingbell():
    """Sonar: a bell that listens, hung from a raft. It floats, so 0 is the water."""
    [drum(.34, 1.0, (math.cos(R(a)) * .98, math.sin(R(a)) * .98, .06), m, (90, 0, a)) for a, m in ((0, 'rust'), (60, 'yellow'), (120, 'team'), (180, 'rustd'), (240, 'rust'), (300, 'team'))]; ring(1.28, .52, .10, (0, 0, .46), 'wood', n=12, lo=True); ring(1.30, .08, .16, (0, 0, .46), 'rustd', n=12)
    for a in (90, 210, 330): strut((math.cos(R(a)) * 1.05, math.sin(R(a)) * 1.05, .5), (0, 0, 2.66), .06, 'rust'); box((.24, .24, .08), (math.cos(R(a)) * 1.05, math.sin(R(a)) * 1.05, .53), 'steel', (0, 0, a), lo=False)
    cyl(.19, .54, (0, 0, 2.84), 'dark'); ring(.25, .06, .10, (0, 0, 2.60), 'yellow'); ring(.22, .05, .08, (0, 0, 3.02), 'rust')
    drum(.18, .5, (.86, .62, .74), 'steel', (0, 90, 40)); hose([(.8, .58, .9), (.4, .3, 2.0), (0, 0, 2.6)], .025, 'rope'); box((.36, .40, .5), (-.86, .62, .76), 'team', (0, 0, -35), .03); strut((-.86, .62, 1.0), (-.92, .70, 2.3), .018, 'dark', lo=True, n=4); rag((-.91, .69, 2.12), .4, rot=(90, 0, 140)); [tyre(.28, .15, (math.cos(R(a)) * 1.40, math.sin(R(a)) * 1.40, .36), (90, 0, a + 90)) for a in (30, 150, 270)]; plate(.4, .3, (.42, -.98, .53), 'uef', (0, 0, 20), .03, lo=False); plate(.5, .3, (-.55, -.92, .53), 'team', (0, 0, -30), .03, lo=False)
    bone('Bell', None, (0, 0, 1.0)); chain((0, 0, 3.02), (0, 0, 1.9), .05); b = pivot((0, 0, 1.0)); cyl(.62, .84, (0, 0, .10), 'copper', r2=.50, parent=b, n=28); sph(.50, (0, 0, .52), 'copper', (1, 1, .62), parent=b); cyl(.68, .14, (0, 0, -.30), 'steel', parent=b); ring(.55, .05, .08, (0, 0, .46), 'steel', parent=b); bolts(.57, 14, (0, 0, .46), .028, parent=b); ring(.12, .04, .06, (0, 0, .86), 'steel', (90, 0, 0), parent=b)
    for a in (0, 120, 240):
        q = pivot((0, 0, .14), (0, 0, a), b)
        if a == 0: eye(.18, (0, -.58, 0), (84, 0, 0), q)
        else: ring(.22, .06, .10, (0, -.57, 0), 'steel', (84, 0, 0), parent=q); cyl(.17, .04, (0, -.57, 0), 'hole', (84, 0, 0), parent=q, bevel=0, lo=False); None if hi() else cyl(.22, .10, (0, -.57, 0), 'steel', (84, 0, 0), parent=q, lo=True, lon=8)
    bone('Light', None, (0, 0, 0), use=False)


S = 1 / 2.1
# id: how it's made, its size in the game, how far to lift it, its texture size, and how it differs from
# a unit: `far`, the triangles of the far mesh; `reach`, how deep baking looks; `pose` and `without`, how its icon differs from it
BUILDINGS = {
    'RCL0001': (foreman, S, 0, 1024, dict(far=700, without=['Right_Upgrade'])),
    'RCB0101': (chopshop, S, 0, 2048, dict(far=2000, reach=2.2)),
    'RCB0102': (roost, S, 0, 2048, dict(far=1900, reach=2.2)),
    'RCB0103': (slipway, S, 0, 1024, dict(far=1300, reach=2.4)),
    'RCB1101': (flywheel, S, 0, 512, dict(far=300)),
    'RCB1102': (kettle, S, 0, 1024, dict(far=600, reach=3.2)),
    'RCB1103': (nodder, S, 0, 512, dict(far=320)),
    'RCB1105': (battery, S, 0, 512, dict(far=300)),
    'RCB1106': (skip, S, 0, 512, dict(far=260)),
    'RCB2101': (stovepipe, S, 0, 512, dict(far=300)),
    'RCB2104': (organ, S, 0, 512, dict(far=320, pose={'Turret_Barrel': (-78, 0, 0)})),
    'RCB2109': (bottler, S, 0, 512, dict(far=300)),
    'RCB3101': (bigear, S, 0, 512, dict(far=300)),
    'RCB3102': (divingbell, S, 0, 512, dict(far=300)),
    'RCB5101': (barricade, S, 0, 512, dict(far=260, without=['Look_2', 'Look_3'])),
}
