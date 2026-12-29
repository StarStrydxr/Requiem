"""The Reclaimed's T1 units. Each function bolts one together from kit.py's parts, bone by bone.

UNITS says what each is called in the game, how big one kit unit is there, and how far to lift it so
that it stands on the ground.
"""
from kit import *

BACK, UP, DOWN = (0, 0, 180), (-90, 0, 0), (90, 0, 0)


def kickup(*at):
    """Markers at ground level behind the wheels, for dust."""
    for name, p in zip(('Exhaust_Left', 'Exhaust_Right'), at):
        bone(name, None, p, BACK, use=False)


def dozer():
    """Tank: a bulldozer with a boiler for a turret and a sawn-off pipe for a gun."""
    track(-.56, -.78, .82, .46, .34, wheels=4, side=1)
    track(.58, -.86, .74, .54, .30, wheels=5, side=0)
    wedge([(-.62, .22), (.70, .20), (.74, .56), (.10, .62), (-.52, .50)], .80, m='rust')
    box((.84, .5, .10), (0, .42, .62), 'rustd')
    plate(.44, .40, (.20, .44, .69), 'team', (0, 0, 3), lo=True)
    corrugated(.34, .44, (-.24, .46, .69), 'zinc', (0, 0, -4), 5)
    box((.36, 1.15, .035), (-.57, .02, .52), 'rust', (2, 0, 0), lo=True)
    box((.32, .62, .035), (.59, -.34, .60), 'team', (-3, 0, 0), lo=True); box((.32, .52, .035), (.59, .30, .59), 'zinc', (2, 0, 0), lo=True)
    pipe(.06, .52, (.30, .66, .82), 'dark'); pipe(.045, .36, (.17, .70, .76), 'rust', (-8, 0, 0))
    beam((-.80, -.42, .47), (-.80, .62, .47), .10, .10); beam((-.80, -.36, .59), (-.80, .54, .60), .09, .09)
    for y in (-.22, .40):
        ring(.14, .015, .04, (-.80, y, .53), 'dark', (90, 0, 0))
    bone('Blade', None, (0, -.52, .32))
    k = 8 if MODE == 'hi' else 4
    prof = [(-1.38 + math.cos(R(-52 + 104 * i / k)) * .40, .40 + math.sin(R(-52 + 104 * i / k)) * .42) for i in range(k + 1)]
    wedge(prof + [(y + .055, z) for y, z in reversed(prof)], 1.72, m='yellow', bevel=.004)
    box((1.76, .10, .07), (0, -1.12, .07), 'steel', (18, 0, 0), lo=True); box((1.70, .05, .09), (0, -1.10, .74), 'rustd', (-24, 0, 0), lo=True)
    for x in (-.62, 0, .62):
        box((.05, .16, .60), (x, -.90, .40), 'rustd', lo=True)
    if MODE == 'hi':
        for x in (-.70, -.42, -.14, .14, .42, .70):
            panel([(-.05, -.24), (.05, -.24), (.13, .24), (.03, .24)], .008, (x, -1.005, .40), 'dark', (90, 0, 0), 0)
    for x in (-.40, .40):
        strut((x, -.86, .30), (x, -.40, .34), .045, 'steel'); strut((x, -.88, .60), (x * .9, -.45, .52), .03, 'zinc')
    bone('Turret', None, (-.10, -.08, .64))
    t = pivot((-.10, -.08, .64))
    cyl(.36, .12, (0, 0, .04), 'dark', parent=t); cyl(.35, .26, (0, 0, .20), 'rust', parent=t, r2=.31, bevel=.02)
    for i in range(12):
        a = 2 * math.pi * i / 12; sph(.024, (math.cos(a) * .345, math.sin(a) * .345, .13), 'steel', parent=t)
    cyl(.27, .04, (0, 0, .35), 'team', parent=t, lo=True); cyl(.12, .06, (.08, .08, .38), 'steel', parent=t, lo=True)
    eye(.085, (.17, -.315, .22), (90, 0, 14), t)
    plate(.36, .26, (.36, .05, .20), 'uef', (90, 0, 82), .04, parent=t, lo=True)
    bone('Turret_Barrel', 'Turret', (-.16, -.36, .84))
    pipe(.115, .78, (-.06, -.60, .20), 'steel', (90, 0, 0), t); ring(.15, .05, .12, (-.06, -.95, .20), 'dark', (90, 0, 0), parent=t)
    ring(.145, .04, .07, (-.06, -.42, .20), 'yellow', (90, 0, 0), parent=t)
    if MODE == 'lo':
        cyl(.15, .12, (-.06, -.95, .20), 'dark', (90, 0, 0), parent=t, lo=True, lon=8)
    bone('Turret_Muzzle', 'Turret_Barrel', (-.16, -1.10, .84), use=False)
    kickup((.58, .72, .04), (-.56, .80, .04))
    bone('Smoke', None, (.30, .66, 1.09), UP, use=False)
    bone('AttachPoint', None, (0, 0, 1.04), use=False)


def rivet():
    """Light assault bot: a rivet gun on legs, sheltering behind a car door."""
    bone('Pelvis', None, (0, .02, .86))
    box((.44, .30, .14), (0, .02, .86), 'dark', bevel=.03)
    for s, side, fy in ((-1, 'Right', -.10), (1, 'Left', .10)):
        hip = (s * .24, .02, .82); knee = (s * .33, fy * .4 + .20, .50); ank = (s * .32, fy + .02, .13)
        bone(f'Leg_{side}_B01', 'Pelvis', hip)
        sph(.10, hip, 'steel', lo=False); strut(hip, knee, .07, 'rust'); strut((hip[0] + s * .07, hip[1] - .05, hip[2]), (knee[0] + s * .05, knee[1] - .06, knee[2]), .025, 'zinc')
        bone(f'Leg_{side}_B02', f'Leg_{side}_B01', knee)
        cyl(.085, .16, knee, 'dark', (0, 90, 0)); strut(knee, ank, .06, 'steel'); strut((knee[0], knee[1] + .08, knee[2]), (ank[0], ank[1] + .10, ank[2] + .04), .022, 'zinc')
        box((.17, .05, .30), (knee[0], knee[1] - .10, knee[2] - .14), 'rust' if s < 0 else 'bone', (-24, 0, 0), lo=True)
        bone(f'Leg_{side}_B03', f'Leg_{side}_B02', ank)
        box((.24, .40, .08), (ank[0], ank[1] - .06, .05), 'rustd', bevel=.02); box((.24, .10, .05), (ank[0], ank[1] - .30, .04), 'yellow' if s > 0 else 'steel', lo=False)
    bone('Torso', 'Pelvis', (0, 0, .94))
    b = pivot((0, 0, 1.18), (4, 0, 0))
    cyl(.27, .44, (0, 0, 0), 'rust', parent=b, n=24); sph(.27, (0, 0, .21), 'rust', (1, 1, .5), parent=b); ring(.285, .03, .05, (0, 0, .20), 'steel', parent=b); ring(.285, .03, .05, (0, 0, -.18), 'steel', parent=b)
    eye(.105, (.04, -.25, .08), (90, 0, 6), b); box((.30, .10, .04), (.04, -.27, .23), 'dark', (18, 0, 0), parent=b, lo=False)
    plate(.24, .13, (.02, -.275, -.10), 'bone', (90, 0, 0), .02, parent=b, lo=False)
    cyl(.055, .12, (-.08, .05, .36), 'steel', parent=b, lo=True); hose([(-.08, .05, .40), (-.24, .26, .44), (-.44, .16, .20), (-.46, -.10, .04)], .028, parent=b)
    cyl(.12, .46, (.13, .30, .02), 'team', parent=b); cyl(.10, .38, (-.13, .29, .0), 'yellow', parent=b)
    strut((.26, 0, 1.26), (.46, -.16, 1.10), .05, 'steel')
    d = pivot((.50, -.30, 1.02), (0, 0, 28))
    panel([(-.27, -.42), (.27, -.42), (.27, .22), (.14, .44), (-.20, .44), (-.27, .20)], .045, (0, 0, 0), 'team', (90, 0, 0), .012, d)
    if MODE == 'hi':
        box((.36, .012, .20), (.0, -.03, .28), 'dark', parent=d); box((.14, .03, .03), (-.12, -.035, .06), 'zinc', parent=d); box((.50, .02, .05), (0, -.03, -.18), 'rust', parent=d)
        plate(.20, .18, (.12, -.035, -.30), 'cybran', (90, 6, 0), .02, parent=d)
    bone('Arm_Right', 'Torso', (-.40, 0, 1.22))
    g = pivot((-.42, -.06, 1.20))
    sph(.11, (.06, .06, .04), 'steel', parent=g, lo=False); box((.17, .50, .22), (-.03, -.12, -.02), 'steel', parent=g, bevel=.02)
    pipe(.055, .52, (-.03, -.60, .03), 'dark', (90, 0, 0), g); pipe(.035, .40, (-.03, -.54, -.08), 'zinc', (90, 0, 0), g)
    cyl(.15, .10, (-.14, -.12, -.10), 'rust', (0, 90, 0), parent=g); box((.02, .30, .16), (-.125, -.02, .05), 'yellow', parent=g, lo=False)
    bone('Arm_Right_Muzzle', 'Arm_Right', (-.45, -.93, 1.23), use=False)
    bone('AttachPoint', None, (0, 0, 1.52), use=False)


def ferret():
    """Land scout: a trike with a hubcap for a radar dish."""
    strut((-.38, -.52, .24), (.40, -.50, .24), .03, 'steel')
    for x in (-.14, .14):
        strut((x, -.60, .30), (x, .30, .42), .032, 'rust'); strut((x, .30, .42), (x, .52, .36), .03, 'steel'); strut((x, -.60, .30), (x, -.10, .62), .026, 'rust'); strut((x, -.10, .62), (x, .34, .60), .026, 'rust'); strut((x, .34, .60), (x, .52, .36), .026, 'rust')
    for y, z in ((-.60, .30), (-.10, .62), (.34, .60)):
        strut((-.14, y, z), (.14, y, z), .026, 'rust', lo=False)
    box((.30, .30, .22), (0, .10, .42), 'dark', bevel=.03)
    for i in range(5):
        box((.34, .02, .16), (0, .0 + i * .05, .44), 'steel', bevel=0, lo=False)
    for s in (-1, 1):
        hose([(s * .16, .06, .46), (s * .27, .20, .42), (s * .28, .62, .50), (s * .28, .86, .56)], .032, 'zinc' if s > 0 else 'rust')
    panel([(-.17, -.24), (.17, -.24), (.12, .24), (-.12, .24)], .03, (0, -.42, .54), 'team', (33, 0, 0), lo=True); box((.36, .30, .025), (.02, .56, .74), 'team', (6, 0, 0), lo=True); strut((0, .40, .60), (0, .52, .74), .02)
    box((.26, .10, .16), (0, -.62, .34), 'rustd', lo=True); eye(.09, (0, -.68, .36), (90, 0, 0))
    strut((0, .24, .60), (0, .24, 1.30), .03, 'steel'); strut((0, .24, 1.10), (.10, .06, .62), .014, 'dark', lo=True); strut((0, .24, 1.10), (-.10, .06, .62), .014, 'dark', lo=True)
    if MODE == 'hi':
        strut((-.13, .36, .60), (-.20, .52, 1.52), .008, 'dark')
    panel([(0, -.07), (.26, -.05), (.20, 0), (.27, .06), (0, .07)], .008, (-.19, .50, 1.20), 'team', (90, 0, 78), 0, lo=True); strut((-.13, .36, .60), (-.19, .50, 1.28), .010, 'dark', lo=True)
    plate(.20, .16, (-.18, .12, .50), 'sera', (90, 0, 90), .02, lo=True)
    bone('Wheel_Back', None, (0, .52, .34)); wheel(.34, .20, (0, .52, .34), hub='yellow')
    bone('Wheel_Right', None, (-.38, -.52, .22)); wheel(.22, .12, (-.38, -.52, .22))
    bone('Wheel_Left', None, (.40, -.50, .22)); wheel(.22, .12, (.40, -.50, .22), hub='zinc')
    bone('Dish', None, (0, .24, 1.30))
    dish(.30, (0, .20, 1.32), 'zinc', (62, 0, 0)); cyl(.05, .10, (0, .24, 1.30), 'dark')
    bone('Turret', None, (.24, -.10, .64)); box((.09, .10, .08), (.24, -.10, .64), 'dark', lo=False); strut((.14, -.10, .62), (.24, -.12, .62), .02, lo=False)
    bone('Turret_Barrel', 'Turret', (.24, -.14, .66))
    box((.07, .24, .08), (.24, -.16, .66), 'dark', lo=True); pipe(.024, .34, (.24, -.42, .67), 'steel', (90, 0, 0))
    bone('Turret_Muzzle', 'Turret_Barrel', (.24, -.60, .67), use=False)
    kickup((.40, -.40, .03), (0, .80, .03))
    bone('AttachPoint', None, (0, .05, 1.10), use=False)


def magpie():
    """Engineer: a wrecker truck that floats on oil drums. The claw reclaims and the torch builds."""
    box((.70, 1.50, .12), (0, .02, .36), 'dark', bevel=.02)
    for y, m in ((-.42, 'team'), (.14, 'rust'), (.60, 'team')): drum(.155, .48 if y else .4, (.60, y, .50), m, (90, 0, 0))
    for y, m in ((-.40, 'rust'), (.20, 'yellow')): drum(.165, .54, (-.60, y, .50), m, (90, 0, 0))
    for y in (-.62, -.18, .36): box((1.44, .045, .03), (0, y, .67), 'steel', lo=False)
    c = pivot((.16, -.50, .42))
    wedge([(-.30, 0), (.20, 0), (.20, .42), (-.12, .42), (-.30, .20)], .36, m='bone', parent=c)
    if MODE == 'hi':
        wedge([(-.305, .21), (-.135, .405), (-.13, .39), (-.28, .20)], .28, m='dark', bevel=0, parent=c)
    eye(.085, (-.06, -.32, .10), (90, 0, 0), c); box((.40, .54, .03), (0, 0, .44), 'team', parent=c, lo=True)
    if MODE == 'hi':
        cyl(.05, .07, (.08, .05, .49), 'eye', parent=c)
    else:
        box((.09, .09, .07), (.08, .05, .49), 'eye', parent=c, lo=True)
    box((.92, .07, .16), (0, -.80, .34), 'rustd', lo=True); stripes(.88, .14, (0, -.84, .34), (90, 0, 0), 7, lo=False)
    for z in (.50, .62):
        beam((-.33, .06, z), (-.33, .76, z), .04, .11, lo=False); beam((.36, .06, z), (.36, .76, z), .04, .11, lo=False)
    beam((-.33, .78, .56), (.36, .78, .56), .04, .22, lo=False)
    if MODE == 'lo':
        box((.05, .72, .24), (-.33, .41, .56), 'wood', lo=True); box((.05, .72, .24), (.36, .41, .56), 'wood', lo=True); box((.74, .05, .24), (.015, .78, .56), 'wood', lo=True)
    junk(34, (.60, .64), (.01, .42, .50), .13, height=.14)
    plate(.26, .22, (-.20, .82, .56), 'aeon', (90, 0, 4), .02, lo=False)
    for i, (x, y) in enumerate(((-.44, -.52), (.44, -.52), (-.44, .10), (.44, .10), (-.44, .56), (.44, .56))):
        name = f"Wheel_{'Right' if x < 0 else 'Left'}_{i // 2 + 1}"
        bone(name, None, (x, y, .21)); wheel(.21, .15, (x, y, .21), hub='rust' if x < 0 else 'zinc')
    k = pivot((-.20, -.36, .42))
    bone('Crane', None, (-.20, -.36, .42)); cyl(.17, .14, (0, 0, .05), 'steel', parent=k); cyl(.12, .30, (0, 0, .24), 'yellow', parent=k)
    bone('Crane_Boom', 'Crane', (-.20, -.36, .80)); beam((0, 0, .36), (0, -.10, 1.10), .11, .13, 'yellow', k)
    strut((0, .10, .42), (0, .03, .92), .03, 'zinc', parent=k)
    bone('Crane_Arm', 'Crane_Boom', (-.20, -.46, 1.52)); cyl(.09, .18, (0, -.10, 1.10), 'dark', (0, 90, 0), parent=k); beam((0, -.10, 1.10), (0, -.74, 1.02), .09, .10, 'yellow', k)
    strut((0, .03, 1.02), (0, -.46, 1.14), .022, 'zinc', parent=k, lo=False)
    bone('Claw', 'Crane_Arm', (-.20, -1.10, 1.40)); cyl(.06, .16, (0, -.74, .95), 'dark', parent=k, lo=True); w = pivot((0, -.74, .86), (0, 0, 20), k)
    for i in range(4):
        q = pivot((0, 0, 0), (0, 0, 90 * i), w)
        if MODE == 'hi':
            strut((.03, 0, 0), (.17, 0, -.08), .024, 'steel', parent=q); strut((.17, 0, -.08), (.15, 0, -.23), .022, 'steel', parent=q); strut((.15, 0, -.23), (.06, 0, -.30), .016, 'steel', parent=q)
        else:
            strut((.03, 0, 0), (.17, 0, -.10), .026, 'steel', parent=q, lo=True, n=4); strut((.17, 0, -.10), (.07, 0, -.30), .022, 'steel', parent=q, lo=True, n=4)
    bone('Claw_Tip', 'Claw', (-.20, -1.10, .98), DOWN, use=False)
    strut((.43, -.18, .42), (.43, -.18, .98), .035, 'steel')
    bone('Torch', None, (.43, -.18, .98)); cyl(.06, .10, (.43, -.18, 1.0), 'dark', lo=True)
    bone('Torch_Arm', 'Torch', (.43, -.18, 1.02)); strut((.43, -.16, 1.02), (.43, -.76, 1.02), .028, 'zinc'); cyl(.042, .18, (.43, -.82, 1.02), 'dark', (90, 0, 0), lo=True)
    if MODE == 'hi':
        sph(.036, (.43, -.92, 1.02), 'torch')
    hose([(.43, -.10, .70), (.52, .02, 1.02), (.50, -.30, 1.14), (.45, -.74, 1.05)], .014)
    bone('Torch_Muzzle', 'Torch_Arm', (.43, -.94, 1.02), use=False)
    kickup((.44, .76, .03), (-.44, .76, .03))
    bone('AttachPoint', None, (0, .1, .95), use=False)


def porcupine():
    """Mobile anti-air: every pipe in the yard, bolted to a half-track and pointed up."""
    track(-.46, -.10, .82, .38, .26, wheels=3, side=1); track(.46, -.10, .82, .38, .26, wheels=3, side=0)
    box((.62, 1.50, .16), (0, .06, .36), 'rustd', bevel=.02)
    wedge([(-.80, .30), (-.32, .30), (-.32, .72), (-.46, .74), (-.80, .54)], .66, m='rust'); box((.70, .30, .03), (0, -.62, .63), 'team', (24, 0, 0), lo=False)
    eye(.08, (.18, -.80, .44), (90, 0, 0)); box((.20, .03, .16), (-.16, -.81, .42), 'dark', lo=False)
    for i in range(5): box((.02, .035, .16), (-.24 + i * .04, -.82, .42), 'steel', bevel=0, lo=False)
    box((.30, .72, .03), (-.48, .36, .44), 'zinc', (0, 3, 0), lo=True); box((.30, .72, .03), (.48, .36, .44), 'team', (0, -4, 0), lo=True)
    pipe(.045, .40, (.24, .84, .60), 'dark', (-10, 0, 0))
    bone('Wheel_Right', None, (-.46, -.52, .25)); wheel(.25, .17, (-.46, -.52, .25), hub='yellow')
    bone('Wheel_Left', None, (.46, -.52, .25)); wheel(.25, .17, (.46, -.52, .25), hub='rust')
    bone('Turret', None, (0, .34, .48))
    t = pivot((0, .34, .46)); cyl(.32, .12, (0, 0, .04), 'dark', parent=t, lo=False); disc_teeth(.36, .08, (0, 0, .05), 'steel', teeth=22, depth=.1, parent=t)
    for x in (-.35, .33): wedge([(-.16, 0), (.20, 0), (.10, .52), (-.06, .52)], .05, (x, 0, .06), 'rust', parent=t)
    drum(.13, .26, (-.48, .12, .24), 'yellow', (0, 90, 0), t)
    hose([(-.46, .14, .34), (-.40, .26, .58), (-.20, .24, .56)], .025, parent=t, lo=False)
    bone('Turret_Barrel', 'Turret', (0, .36, .98))
    p = pivot((0, .02, .52), (90, 0, 0), t)     # local +Z is the way the pipes point, local +Y is up
    box((.62, .30, .30), (0, 0, 0), 'steel', parent=p, bevel=.02)
    at = (0, .36, .98); k = 0
    for row, zc in enumerate((-.13, .0, .13)):
        for col in range(4 - (row == 1)):
            x = -.225 + col * .15 + (.075 if row == 1 else 0); rr = (.062, .048, .070, .054, .064, .044, .058, .068, .050, .06, .046)[k]
            L = (.74, .92, .66, .98, .84, .70, 1.02, .78, .88, .62, .94)[k] * .86; m = ('steel', 'rust', 'zinc', 'dark', 'rust', 'yellow', 'steel', 'rust', 'dark', 'zinc', 'rust')[k]
            pipe(rr, L, (x, zc, .10 + L / 2), m, parent=p); k += 1
            bone(f'Turret_Muzzle_{k:02}', 'Turret_Barrel', (x, at[1] - .12 - L, at[2] + zc), use=False)
    box((.64, .33, .04), (0, 0, .30), 'rustd', parent=p, lo=False); box((.60, .05, .05), (0, .19, .46), 'wood', parent=p, lo=False)
    plate(.34, .34, (.39, .02, .02), 'sera', (0, 90, 0), .03, parent=p, lo=True)
    kickup((.46, .80, .03), (-.46, .80, .03))
    bone('AttachPoint', None, (0, .1, 1.15), use=False)


def slinger():
    """Mobile artillery: a timber catapult that throws crushed bales of scrap."""
    for x in (-.28, .28): beam((x, -.86, .36), (x, .86, .40), .12, .14)
    for y in (-.74, .76): beam((-.40, y, .40), (.40, y, .40), .11, .11)
    box((.50, .40, .05), (0, -.62, .46), 'rust', lo=True); plate(.40, .30, (0, -.64, .50), 'team', (0, 0, -3), lo=False)
    cube_scrap(.27, (-.22, .98, .52)); cube_scrap(.25, (.12, 1.0, .51)); box((.80, .42, .04), (0, .98, .36), 'rustd', lo=True)
    box((.24, .12, .18), (.22, -.86, .52), 'rustd', lo=True); eye(.085, (.22, -.92, .52), (90, 0, 0)); box((.24, .28, .025), (-.51, -.50, .53), 'team', lo=True); box((.24, .28, .025), (.51, -.50, .53), 'zinc', lo=True)
    plate(.26, .22, (.35, -.10, .40), 'uef', (90, 0, 90), .02, lo=False)
    for i, (x, y, rr, h) in enumerate(((-.50, -.50, .24, 'rust'), (.50, -.50, .24, 'yellow'), (-.52, .46, .32, 'zinc'), (.52, .46, .32, 'rust'))):
        bone(f"Wheel_{'Right' if x < 0 else 'Left'}_{i // 2 + 1}", None, (x, y, rr)); wheel(rr, .17, (x, y, rr), hub=h)
    bone('Turret', None, (0, .06, .48))
    cyl(.40, .08, (0, .06, .48), 'steel', lon=12)
    for x in (-.30, .30):
        beam((x, -.34, .50), (x, .06, 1.16), .10, .10); beam((x, .46, .50), (x, .06, 1.16), .10, .10); plate(.20, .20, (x * 1.22, .06, 1.10), 'steel', (0, 90, 0), .02, lo=False)
    cyl(.05, .84, (0, .06, 1.16), 'steel', (0, 90, 0), lo=True); disc_teeth(.20, .05, (-.42, .06, 1.16), 'rust', (0, 90, 0), 14, .16); strut((-.27, -.22, .70), (.27, -.22, .70), .03, lo=True)
    e = pivot((0, -.30, .80)); box((.40, .30, .34), (0, -.02, -.08), 'dark', parent=e, bevel=.03); stripes(.36, .10, (0, -.18, -.08), (90, 0, 0), 4, e, lo=False)
    for i in range(3): cyl(.05, .10, (-.12 + .12 * i, -.02, .12), 'zinc', parent=e, lo=True)
    for x in (-.17, .17):
        if MODE == 'hi':
            for i in range(7): ring(.055, .018, .02, (x, .20 + i * .02, .56 + i * .055), 'zinc')
        else:
            strut((x, .18, .52), (x, .33, .94), .05, 'zinc', lo=True)
    # The arm, wound back. In the game it swings up and over when it throws.
    bone('Arm', 'Turret', (0, .06, 1.16))
    a = pivot((0, .06, 1.16), (-20, 0, 0))
    beam((0, -.44, 0), (0, .92, 0), .13, .13, 'wood', a); beam((0, -.40, .08), (0, .50, .08), .07, .04, 'steel', a, lo=False)
    for y in (-.30, .28, .62): box((.17, .05, .17), (0, y, 0), 'dark', parent=a, lo=True)
    c = pivot((0, 1.02, .02), (0, 0, 0), a); cyl(.27, .16, (0, 0, .0), 'rust', parent=c, r2=.33); ring(.34, .04, .05, (0, 0, .09), 'steel', parent=c)
    u = math.radians(-20); by, bz = 1.02 * math.cos(u) - .26 * math.sin(u), 1.02 * math.sin(u) + .26 * math.cos(u)
    bone('Bale', 'Arm', (0, .06 + by, 1.16 + bz)); cube_scrap(.40, (0, 0, .24), c)
    bone('Turret_Barrel', 'Turret', (0, -.10, 2.05), use=False)
    bone('Turret_Muzzle', 'Turret_Barrel', (0, -.14, 2.05), use=False)
    kickup((.52, .76, .03), (-.52, .76, .03))
    bone('AttachPoint', None, (0, .1, 1.35), use=False)


def kite():
    """Air scout: patched canvas, a scaffold pole and a mower engine."""
    strut((0, -.70, 0), (0, .74, .02), .035, 'steel'); strut((0, -.30, .02), (0, .10, .24), .02, 'rust', lo=True); strut((0, .46, .02), (0, .10, .24), .02, 'rust', lo=True)
    panel([(-.02, -.52), (-.98, .30), (-.94, .42), (-.02, .26)], .022, (0, 0, .06), 'canvas', (0, 5, 0), lo=True); panel([(.02, -.52), (1.08, .34), (1.02, .48), (.02, .26)], .022, (0, 0, .06), 'canvas', (0, -5, 0), lo=True)
    panel([(-.30, -.22), (-.62, .06), (-.60, .32), (-.28, .29)], .026, (0, 0, .066), 'team', (0, 5, 0), lo=False); panel([(.64, .06), (1.05, .36), (1.0, .46), (.62, .37)], .026, (0, 0, .066), 'team', (0, -5, 0), lo=False)
    panel([(.22, -.28), (.46, -.08), (.44, .16), (.20, .20)], .028, (0, 0, .064), 'aeon', (0, -5, 0), .004, lo=False)
    strut((-.02, -.52, .07), (-.98, .30, .15), .018, 'rust', lo=False); strut((.02, -.52, .07), (1.08, .34, .16), .018, 'rust', lo=False)
    strut((-.70, .20, .12), (0, .10, .24), .008, 'dark', lo=True, n=3); strut((.76, .22, .12), (0, .10, .24), .008, 'dark', lo=True, n=3)
    box((.17, .22, .18), (0, .52, .10), 'dark', bevel=.02, lo=True)
    for i in range(4): box((.21, .015, .14), (0, .44 + i * .04, .12), 'zinc', bevel=0, lo=False)
    panel([(0, 0), (.22, .02), (.20, .26), (.07, .28)], .016, (-.10, .56, .10), 'rust', (90, 0, 90), .003, lo=True); panel([(0, 0), (.22, .02), (.20, .26), (.07, .28)], .016, (.10, .56, .10), 'team', (90, 0, 90), .003, lo=True)
    strut((0, -.62, 0), (0, -.66, -.12), .02, lo=True); cyl(.115, .20, (0, -.70, -.14), 'rustd', (78, 0, 0), lon=8); eye(.105, (0, -.82, -.16), (78, 0, 0)); cyl(.05, .30, (-.14, -.10, -.08), 'yellow', (90, 0, 0), lo=True); cyl(.035, .24, (.10, -.12, -.06), 'zinc', (90, 0, 0), lo=True)
    bone('Propeller', None, (0, .72, .10)); cyl(.05, .08, (0, .68, .10), 'steel', (90, 0, 0), lo=True)
    for a in (20, 200): q = pivot((0, .73, .10), (0, a, 0)); box((.06, .018, .34), (0, 0, .18), 'yellow', (0, 0, 24), .003, q, lo=True)
    bone('Contrail_Left', None, (1.05, .42, .16), BACK, use=False); bone('Contrail_Right', None, (-.96, .38, .15), BACK, use=False)
    bone('Exhaust', None, (0, .64, .02), BACK, use=False)


def horsefly():
    """Interceptor: a stolen turbine with two odd wings bolted on."""
    cyl(.24, 1.10, (0, .02, 0), 'rust', (90, 0, 0)); ring(.29, .07, .20, (0, -.60, 0), 'steel', (90, 0, 0), lo=True); cyl(.23, .04, (0, -.53, 0), 'hole', (90, 0, 0), lo=True)
    for y in (-.30, .10, .44): ring(.255, .02, .05, (0, y, 0), 'dark', (90, 0, 0))
    cyl(.22, .26, (0, .68, 0), 'dark', (-90, 0, 0), r2=.15); ring(.17, .03, .10, (0, .82, 0), 'steel', (90, 0, 0))
    if MODE == 'hi':
        cyl(.13, .02, (0, .84, 0), 'eye', (90, 0, 0))
    else:
        cyl(.17, .10, (0, .82, 0), 'steel', (90, 0, 0), lo=True)
    panel([(-.18, -.22), (-.86, .28), (-.86, .52), (-.18, .36)], .035, (0, 0, .02), 'team', (0, 6, 0), lo=True); panel([(-.86, .24), (-.96, .36), (-.96, .60), (-.86, .54)], .04, (0, 0, .025), 'rust', (0, 6, 0), lo=True)
    panel([(.18, -.26), (.66, .02), (.66, .38), (.18, .36)], .035, (0, 0, .02), 'zinc', (0, -4, 0), lo=True); panel([(.60, .0), (1.12, .34), (1.10, .56), (.60, .40)], .03, (0, 0, .045), 'cybran', (0, -4, 0), lo=True)
    panel([(.70, .10), (.98, .28), (.96, .36), (.70, .22)], .034, (0, 0, .048), 'redline', (0, -4, 0), 0, lo=False)
    panel([(0, 0), (.36, .06), (.40, .42), (.16, .44)], .03, (0, .42, .18), 'team', (90, 0, 90), lo=True); panel([(0, 0), (.24, .02), (.30, .16), (.12, .18)], .025, (0, .46, -.18), 'rust', (-90, 0, 90), lo=True)
    for x, L, name in ((-.36, .56, 'Muzzle_Right'), (.38, .70, 'Muzzle_Left')):
        box((.09, .34, .10), (x, -.04, -.07), 'dark', lo=True); pipe(.028, L, (x, -.18 - L / 2, -.06), 'steel', (90, 0, 0)); cyl(.075, .06, (x, .04, -.15), 'yellow', (0, 90, 0), lo=True)
        bone(name, None, (x, -.20 - L, -.06), use=False)
    bone('Muzzle', None, (0, -.80, -.06), use=False)
    wedge([(-.36, 0), (.20, 0), (.14, .13), (-.14, .17)], .20, (0, -.10, .20), 'rustd', bevel=.02); eye(.08, (0, -.38, .28), (68, 0, 0)); hose([(.10, .10, .24), (.24, .20, .22), (.24, .46, .12)], .02)
    bone('Turbine', None, (0, -.60, 0)); cyl(.07, .14, (0, -.66, 0), 'dark', (90, 0, 0), r2=.02, lo=True)
    for i in range(7): q = pivot((0, -.60, 0), (90, 0, 360 / 7 * i)); box((.15, .06, .012), (.12, 0, 0), 'zinc', (35, 0, 0), 0, q, lo=True)
    bone('Contrail_Left', None, (1.10, .52, .13), BACK, use=False); bone('Contrail_Right', None, (-.94, .58, .12), BACK, use=False)
    bone('Exhaust', None, (0, .88, 0), BACK, use=False)


def tipper():
    """Bomber: a flying skip with two engines that never matched."""
    for x, tilt in ((-.33, -12), (.33, 12)):
        box((.045, 1.06, .46), (x, .04, .06), 'yellow', (0, tilt, 0), lo=True)
        for i in range(4): box((.05, .05, .46), (x * 1.09, -.38 + i * .28, .06), 'rustd', (0, tilt, 0), lo=False)
    box((.70, .045, .46), (0, -.49, .06), 'yellow', (14, 0, 0), lo=True); box((.70, .045, .46), (0, .57, .06), 'yellow', (-14, 0, 0), lo=True)
    cube_scrap(.24, (-.10, -.16, .28)); cube_scrap(.22, (.12, .28, .27)); junk(60, (.62, .98), (0, .04, .10), .15, height=.20)
    for y in (-.16, .22): beam((-1.30, y, .20), (1.36, y, .20), .07, .07)
    panel([(-.42, -.26), (-1.34, -.20), (-1.36, .28), (-.42, .36)], .03, (0, 0, .255), 'rust', lo=True); panel([(.42, -.26), (1.40, -.22), (1.42, .24), (.42, .36)], .03, (0, 0, .255), 'zinc', lo=True)
    panel([(-.92, -.26), (-1.30, -.23), (-1.32, .30), (-.94, .33)], .035, (0, 0, .27), 'team', lo=False); panel([(.50, -.28), (.84, -.26), (.86, .32), (.52, .35)], .035, (0, 0, .27), 'team', lo=False); panel([(1.08, -.22), (1.34, -.21), (1.36, .14), (1.09, .18)], .036, (0, 0, .27), 'uef', (0, 0, 3), lo=False)
    drum(.17, .52, (-.72, -.30, .12), 'rust', (90, 0, 0)); cyl(.21, .42, (.98, -.30, .10), 'steel', (90, 0, 0)); ring(.23, .04, .08, (.98, -.52, .10), 'dark', (90, 0, 0))
    wedge([(-.34, 0), (.10, 0), (.10, .30), (-.12, .30), (-.34, .12)], .38, (0, -.60, -.02), 'bone'); eye(.09, (.06, -.93, .06), (90, 0, 0)); box((.30, .03, .10), (-.0, -.80, .22), 'dark', (50, 0, 0), lo=False)
    strut((-.20, .56, .10), (-.12, 1.20, .22), .045, 'rust'); strut((.20, .56, .10), (.12, 1.20, .22), .045, 'steel'); panel([(-.52, -.12), (.46, -.12), (.40, .14), (-.46, .14)], .03, (0, 1.22, .26), 'rust', lo=True); panel([(0, 0), (.28, .02), (.30, .36), (.10, .38)], .03, (-.10, 1.08, .26), 'team', (90, 0, 90), lo=True); panel([(0, 0), (.26, .02), (.26, .28), (.10, .28)], .03, (.16, 1.08, .26), 'zinc', (90, 0, 90), lo=True)
    stripes(.62, .16, (0, .60, .10), (90, 0, 180), 5, lo=False)
    bone('Door_Right', None, (-.27, .04, -.17)); box((.27, .96, .04), (-.135, .04, -.18), 'steel', lo=True)
    bone('Door_Left', None, (.27, .04, -.17)); box((.27, .96, .04), (.135, .04, -.18), 'dark', lo=True)
    for x, y, L, n, name in ((-.72, -.60, .36, 2, 'Propeller_Right'), (.98, -.60, .30, 4, 'Propeller_Left')):
        bone(name, None, (x, y, .11)); cyl(.06, .12, (x, y + .02, .11), 'dark', (90, 0, 0), r2=.02, lo=True)
        for i in range(n): q = pivot((x, y, .11), (0, 360 / n * i + 25, 0)); box((.08, .018, L), (0, 0, L / 2), 'zinc' if n == 2 else 'wood', (0, 0, 24), .003, q, lo=True)
    bone('Bomb', None, (0, .04, -.24), use=False)
    bone('Contrail_Left', None, (1.40, .26, .26), BACK, use=False); bone('Contrail_Right', None, (-1.34, .30, .26), BACK, use=False)
    bone('Exhaust_Right', None, (-.72, .02, .12), BACK, use=False); bone('Exhaust_Left', None, (.98, -.04, .10), BACK, use=False)


def thresher():
    """Light gunship: two borrowed fans, a chain gun and a sawblade."""
    wedge([(-.66, -.06), (-.40, -.16), (.46, -.12), (.62, .06), (.40, .22), (-.30, .24), (-.62, .10)], .34, m='rust', bevel=.03)
    plate(.30, .48, (0, .04, .245), 'team', (0, 0, 2), lo=True); plate(.22, .26, (.185, -.10, .04), 'aeon', (90, 0, 90), .025, lo=False); eye(.11, (0, -.65, .06), (90, 0, 0)); box((.40, .12, .04), (0, -.60, .20), 'dark', (22, 0, 0), lo=True)
    for y in (-.12, .20): beam((-.40, y, .10), (.40, y, .10), .06, .06, 'steel')
    duct(.44, (-.66, .06, .12), (-6, -8, 0), 'rust', .20); duct(.36, (.60, .02, .12), (-6, 8, 0), 'yellow', .16)
    panel([(-.16, 0), (.16, 0), (.12, .20), (-.12, .20)], .03, (-.66, .46, .14), 'team', (-14, 0, 0), lo=True); panel([(-.12, 0), (.12, 0), (.10, .16), (-.10, .16)], .03, (.60, .36, .12), 'team', (-14, 0, 0), lo=True)
    drum(.15, .26, (.0, .10, -.24), 'yellow', (0, 90, 0)); strut((0, .54, .06), (.04, 1.16, .14), .055, 'steel'); strut((0, .50, .16), (.04, 1.12, .20), .03, 'rust')
    panel([(0, 0), (.18, 0), (.26, .28), (.12, .30)], .025, (0, .98, .18), 'rust', (90, 0, 90), lo=True)
    for x in (-.24, .24): strut((x * .6, -.20, -.12), (x, -.24, -.42), .02, lo=True); strut((x * .6, .26, -.10), (x, .26, -.42), .02, lo=True); strut((x, -.46, -.42), (x, .46, -.42), .024, 'zinc', lo=True)
    bone('Fan_Right', None, (-.66, .06, .12), (-6, -8, 0)); blades(.44, (-.66, .06, .12), (-6, -8, 0), 5, .20)
    bone('Fan_Left', None, (.60, .02, .12), (-6, 8, 0)); blades(.36, (.60, .02, .12), (-6, 8, 0), 4, .16)
    bone('Saw', None, (.10, 1.18, .16)); disc_teeth(.21, .03, (.10, 1.18, .16), 'zinc', (0, 90, 0), 18, .16, lo=True, lot=12)
    bone('Turret', None, (0, -.34, -.18)); g = pivot((0, -.40, -.24)); cyl(.12, .16, (0, .06, .04), 'dark', parent=g, lo=True)
    bone('Turret_Barrel', 'Turret', (0, -.34, -.28)); box((.18, .30, .16), (0, .0, -.06), 'steel', parent=g)
    bone('Barrels', 'Turret_Barrel', (0, -.60, -.30))
    for i in range(5): a = 2 * math.pi * i / 5; pipe(.028, .62, (math.cos(a) * .055, -.42, -.06 + math.sin(a) * .055), 'steel', (90, 0, 0), g)
    for y in (-.30, -.64): cyl(.095, .035, (0, y, -.06), 'dark', (90, 0, 0), parent=g, lo=True)
    bone('Turret_Muzzle', 'Turret_Barrel', (0, -1.15, -.30), use=False)
    bone('Contrail_Left', None, (.96, .02, .12), BACK, use=False); bone('Contrail_Right', None, (-1.10, .06, .12), BACK, use=False)


def gantry():
    """Transport: a yard crane on four lift fans. Units hang from its magnets."""
    for x in (-.24, .24):
        for z in (.10, .42): box((.07, 2.50, .06), (x, .05, z), 'yellow', lo=True)
        for i in range(9):
            y = -1.18 + i * .275; strut((x, y, .12), (x, y + .275, .40), .022, 'rust', lo=True, n=4); strut((x, y + .275, .40), (x, y + .275, .12), .016, 'rustd', lo=False)
    for i in range(5): y = -1.1 + i * .575; box((.54, .06, .05), (0, y, .44), 'rustd', lo=False); box((.54, .06, .05), (0, y, .08), 'rustd', lo=True)
    plate(.46, .62, (0, -.30, .48), 'team', (0, 0, 0), .03, lo=True); corrugated(.46, .56, (0, .36, .49), 'zinc', (0, 0, 2), 6); plate(.44, .34, (0, .86, .485), 'sera', (0, 0, -4), .03, lo=True)
    fans = (('Fan_Front_Right', -.80, -.72, .42, 'rust', 5), ('Fan_Front_Left', .78, -.70, .38, 'team', 4), ('Fan_Back_Right', -.78, .82, .38, 'zinc', 6), ('Fan_Back_Left', .82, .84, .44, 'rust', 5))
    for _, x, y, rr, m, _n in fans:
        duct(rr, (x, y, .30), (0, 0, 0), m, .20); beam((x * .28, y, .34), (x * .52, y, .34), .10, .08, 'steel'); strut((x * .28, y, .12), (x * .6, y, .26), .025, 'rust', lo=True)
    for y in (-.72, .82): beam((-.40, y, .22), (.40, y, .22), .09, .07)
    wedge([(-.34, 0), (.14, 0), (.14, .36), (-.12, .36), (-.34, .14)], .40, (.0, -1.30, .06), 'bone'); eye(.10, (0, -1.63, .15), (90, 0, 0)); stripes(.40, .08, (0, -1.60, .03), (72, 0, 0), 4, lo=False); box((.44, .30, .03), (0, -1.28, .43), 'team', lo=True)
    panel([(0, 0), (.26, 0), (.34, .42), (.14, .44)], .035, (-.24, 1.16, .42), 'rust', (90, 0, 90), lo=True); panel([(0, 0), (.26, 0), (.32, .32), (.14, .34)], .035, (.24, 1.16, .42), 'team', (90, 0, 90), lo=True); drum(.13, .40, (0, 1.14, .26), 'rust', (0, 90, 0))
    # legs, so that there's room for a load under it when it lands
    for x in (-.27, .27):
        for y in (-1.02, 1.10): strut((x, y, .10), (x * 1.5, y, -.60), .035, 'steel'); box((.16, .20, .04), (x * 1.5, y, -.61), 'rustd', lo=True)
    slots = ((-.24, -.62), (.24, -.62), (-.24, .10), (.24, .10), (-.24, .80), (.24, .80))
    for i, (x, y) in enumerate(slots):
        if MODE == 'hi':
            for k in range(4): ring(.026, .009, .05, (x, y, .05 - k * .05), 'dark', (90, 0, 90 * (k % 2)), n=10)
        else:
            strut((x, y, .08), (x, y, -.14), .018, 'dark', lo=True, n=4)
        cyl(.15, .07, (x, y, -.16), 'steel', lon=8); cyl(.12, .02, (x, y, -.205), 'dark', lo=False); ring(.155, .02, .03, (x, y, -.13), 'yellow')
        bone(f'Attachpoint_sml_{i + 1:02}', None, (x, y, -.21), use=False)
    bone('Attachpoint_Med_01', None, (.24, .10, -.21), use=False); bone('Attachpoint_Med_02', None, (-.24, .10, -.21), use=False); bone('Attachpoint_Lrg_01', None, (0, .10, -.21), use=False)
    for name, x, y, rr, _, n in fans:
        bone(name, None, (x, y, .30)); blades(rr, (x, y, .30), (0, 0, 0), n, .20)
    # No AttachPoint like the others have: the game would hang one more unit there.


# id in the game: how it's made, its size there (world units for one kit unit), how far to lift it,
# and its texture size
UNITS = {
    'RCL0105': (magpie, .45, 0, 1024),
    'RCL0101': (ferret, .43, 0, 512),
    'RCL0201': (dozer, .475, 0, 1024),
    'RCL0106': (rivet, .33, 0, 512),
    'RCL0104': (porcupine, .43, 0, 1024),
    'RCL0103': (slinger, .45, 0, 1024),
    'RCA0101': (kite, .44, .29, 512),
    'RCA0102': (horsefly, .49, .34, 512),
    'RCA0103': (tipper, .57, .24, 1024),
    'RCA0105': (thresher, .52, .45, 1024),
    'RCA0107': (gantry, 1.32, .63, 1024),
}


def bale():
    """What the Slinger throws."""
    cube_scrap(.40, (0, 0, 0))


def chunk():
    """What falls out of the Tipper."""
    cube_scrap(.24, (0, 0, 0)); beam((-.18, .02, .02), (.17, -.03, -.02), .07, .07, 'rust'); box((.10, .26, .05), (.02, .02, .10), 'yellow', (12, 8, 20), lo=True)


PROJECTILES = {
    'RCScrapBale01': (bale, .45, 0, 128),
    'RCScrapChunk01': (chunk, .57, 0, 128),
}
