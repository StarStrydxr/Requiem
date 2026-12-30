"""How a building turns into its T2 one: where each part goes, and when. Factories do it one way and the rest another.

GROW is, for a T1 factory, what it can become: the new model's id, the name of its animation, the parts that
stay folded (the new model does without them), and a way for each part that moves. A way is made with go(), and
several add up. It's against the part's parent, in the units and axes of kit.py.

The game plays the animation by how far the upgrade is. The T2 model is the T1 model with every part at the end of
its way, so nothing jumps when one takes the other's place.

RISE is for the others. Their T2 model comes up round the T1 one out of the ground or the water, and puts itself
together. It has a way for each part too, made with come(), from where it hides to where it rests.
"""
import math

from mathutils import Euler, Matrix, Vector

FRAMES = 101
SECONDS = 10        # any length does
DISH = (60, 0, 26)      # how the Crow's Nest's dish looks up


def inverse(turn):
    """The turn that undoes one."""
    return tuple(math.degrees(a) for a in matrix(turn).inverted().to_euler())


def matrix(turn):
    return Euler([math.radians(a) for a in turn]).to_matrix()


def ease(t, a, b):
    x = max(0, min(1, (t - a) / (b - a))); return x * x * (3 - 2 * x)


def go(a, b, move=(0, 0, 0), turn=(0, 0, 0)):
    """From time a to b (the whole upgrade is 0 to 1)."""
    return lambda t: (Vector(move) * ease(t, a, b), Vector(turn) * ease(t, a, b))


def come(a, b, move=(0, 0, 0), turn=(0, 0, 0)):
    """The same, but it starts there and ends where it rests."""
    return lambda t: (Vector(move) * (1 - ease(t, a, b)), Vector(turn) * (1 - ease(t, a, b)))


def way(*parts):
    return lambda t: tuple(sum((p(t)[k] for p in parts), Vector((0, 0, 0))) for k in (0, 1))


def pushed(by, gap):
    """What stands in the way of a rising part, and goes up with it once it's met."""
    return lambda t: (Vector((0, 0, max(0, by(t)[0].z - gap))), Vector((0, 0, 0)))


def unturned(a, b, move, turn):
    """A part that rests turned by inverse(turn), and is straightened out."""
    return lambda t: (Vector(move) * ease(t, a, b), Vector([math.degrees(x) for x in Matrix.Identity(3).to_quaternion().slerp(matrix(turn).to_quaternion(), ease(t, a, b)).to_euler()]))


def land(rise, gap, lift, stacks, boom, lamps):
    up = go(.20, .85, (0, 0, rise))
    return {
        'Sheet_1': go(.36, .54, turn=(0, -166, 0)), 'Sheet_2': way(go(.36, .54, (2.4, .05, .16)), go(.74, .86, (-.68, 0, 0))),
        'Furnace': up, 'Hopper': pushed(up, gap), 'Gantry': go(.30, .70, (0, 0, lift)), 'Crane': go(.60, .95, (0, 1.6, 0)),
        **{f'Stack_{k + 1}': go(.15 + .1 * k, .55 + .1 * k, (0, 0, d)) for k, d in enumerate(stacks)},
        'Arm_Left_B02': go(.40, .75, (-.19 * boom, 0, boom)), 'Arm_Right_B02': go(.40, .75, (.19 * boom, 0, boom)),
        'Awning': go(.45, .80, (2.38, 0, .12), (0, 10, 0)), 'Props': go(.50, .85, (0, 0, 3.7)), 'Gate': go(.50, 1, (0, 0, 7.6)), lamps: go(.50, 1, (0, 0, 7.6))}


def air(climb, tower, banner, hangar, mast):
    ways = {
        'Shack': go(.12, .72, (0, 0, climb)), 'Tower': go(.12, .72, (0, 0, tower)), 'Banner_1': go(.12, .80, (0, 0, banner)),
        **{f'Gallery_{k + 1}': go(.70, .86, (x * .92, y * .76, 0)) for k, (x, y) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1)))},
        'Lamp_2': go(.82, .94, (.4, -1.1, 2.0)), 'Hangar': go(.25, .75, (0, 0, hangar)), 'Mast': go(.30, .70, (0, 0, mast)), 'Jib': go(.50, .95, turn=(0, 0, -38))}
    return ways


HQ_AIR = {**air(7.0, 7.0, 7.4, 3.0, 2.6), 'Banner_2': go(.12, .80, (0, 0, 7.4)), 'Lamp_1': go(.82, .94, (-.4, -1.1, 2.0)),
          'Dish_Mast': go(.74, .86, (0, 0, 2.0)), 'Dish': way(go(.74, .88, (0, 0, .7)), unturned(.86, 1, (-.5, .7, 0), DISH)),
          'Jump_2': way(go(.28, .58, (-.15, -4.4, 0)), go(.58, .84, (0, 0, 2.29), (0, 0, 10)), go(.82, .94, (0, .88, 0))), 'Jump_Legs': go(.80, 1, (0, 0, 4))}
GROW = {
    'RCB0101': [('RCB0201', 'Aupgrade', ['Gate_Lamp'], {**land(12.8, 8.2, 1.5, (2.6, 2.0, 2.4), .9, 'Gate_Lamps'), 'Platform': go(.20, .85, (0, 0, 12.8))}),
                ('ZCB9501', 'Aupgrade2', ['Platform', 'Gate_Lamps'], land(11.5, 9.0, 1.0, (1.3, .9, 1.1), .5, 'Gate_Lamp'))],
    'RCB0102': [('RCB0202', 'Aupgrade', [], HQ_AIR),
                ('ZCB9502', 'Aupgrade2', ['Banner_2', 'Dish_Mast', 'Dish', 'Lamp_1', 'Jump_2', 'Jump_Legs'], air(4.2, 4.2, 4.6, 2.2, 1.6))],
}


RISE = {
    # The derrick comes up with the beam in it, and the back head swings over from on top of the beam.
    'RCB1202': {'Frame': come(0, .22, (0, 0, -1.1)), 'Works': come(.06, .34, (0, 0, -2.4)), 'Derrick': come(.18, .62, (0, 0, -6.8)), 'Head_Back': come(.68, .92, turn=(150, 0, 0)), 'String_Back': come(.74, .96, (0, 0, -2.7))},
    # The yellow mast starts inside the timber tower, and the big ear behind the head.
    'RCB3201': {'Base': come(0, .20, (0, 0, -1.7)), 'Tower': come(.05, .42, (0, 0, -3.3)), 'Mast': come(.44, .74, (0, 0, -1.66)), 'Ear_Left': come(.74, .96, turn=(0, 0, 105))},
    # The diver surfaces, then puts his aerial up.
    'RCB3202': {'Raft': come(0, .25, (0, 0, -1.4)), 'Helmet': come(.18, .62, (0, 0, -3.6)), 'Mast': come(.68, .92, (0, 0, -2.0))},
}


def rises(name, bones):
    """The animation of a building that comes up round the one it replaces."""
    return motions([(None, 'Agrow', None, RISE[name])], bones) if name in RISE else {}


def motions(grows, bones):
    """The animations of some of GROW's upgrades, as export.write_sca wants them."""
    out = {}
    for _, animation, _, ways in grows:
        assert set(ways) <= {b['name'] for b in bones}, set(ways) - {b['name'] for b in bones}
        out[animation] = (SECONDS, [{b: tuple(map(tuple, w(i / (FRAMES - 1)))) for b, w in ways.items()} for i in range(FRAMES)])
    return out


def places(bones, ways, t=1):
    """Where every bone's parts are at a time: {bone: matrix}, against where they rest."""
    out = {}
    for b in bones:     # parents come first
        move, turn = ways[b['name']](t) if b['name'] in ways else ((0, 0, 0), (0, 0, 0))
        own = Matrix.Translation(b['at'] + Vector(move)) @ matrix(turn).to_4x4() @ Matrix.Translation(-b['at'])
        out[b['name']] = out[b['parent']] @ own if b['parent'] else own
    return out
