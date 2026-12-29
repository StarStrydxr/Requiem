"""How things move by themselves: two walks, worked out from where the feet should be, the Nodder's pump, and the
Bottle Rocket's rack."""
import math

import kit

FRAMES = 25


def motions(name, bones):
    """{animation: (seconds, frames)} for a model."""
    if name == 'RCL0106':
        return {'Awalk': (.36, stride(bones, .27, .17, .05, 1))}
    if name == 'RCL0001':
        return {'Awalk': (.65, stride(bones, .58, .30, .07, -1, sway=4, lean=3, feet=.08))}
    if name == 'RCB1103':
        return {'Apump': (3, pump(bones))}
    if name == 'RCL0111':
        return {'Aopen': (1.5, tip('Rack', -42))}
    return {}


def tip(part, turn, frames=16):
    """A part that tips up, gently at both ends."""
    return [{part: ((0, 0, 0), (turn * (.5 - .5 * math.cos(math.pi * i / (frames - 1))), 0, 0))} for i in range(frames)]


def stride(bones, REACH, LIFT, DIP, way, sway=9, lean=5, feet=.04):
    """One cycle of two steps, as export.write_sca wants it. How far a foot goes each way, how high, how
    much the body bobs, and the way the knees point: 1 for back, as a bird's, or -1 for forward. All the
    bending is about X, in the plane of the leg."""
    at = {b['name']: b['at'] for b in bones}
    legs = {}
    for side in ('Left', 'Right'):
        hip, knee, ankle = (at[f'Leg_{side}_B0{i}'] for i in (1, 2, 3))
        legs[side] = dict(hip=hip, ankle=ankle, a=math.hypot(knee.y - hip.y, knee.z - hip.z), b=math.hypot(ankle.y - knee.y, ankle.z - knee.z),
                          thigh=math.atan2(knee.z - hip.z, knee.y - hip.y), shin=math.atan2(ankle.z - knee.z, ankle.y - knee.y))
    frames = []
    for i in range(FRAMES):
        t = i / (FRAMES - 1); frame = {}
        bob = -DIP * (.6 + .4 * math.cos(4 * math.pi * t))
        frame['Pelvis'] = ((0, 0, bob), (0, 0, 5 * math.sin(2 * math.pi * t)))
        frame['Torso'] = ((0, 0, 0), (lean, 0, -sway * math.sin(2 * math.pi * t)))
        for side, phase in (('Left', 0), ('Right', .5)):
            leg = legs[side]; p = (t + phase) % 1
            if p < .5:          # on the ground, going back
                y, z, foot = -REACH + 4 * REACH * p, 0, 0
            else:               # through the air, coming forward
                k = (p - .5) * 2; y, z = REACH - 2 * REACH * (.5 - .5 * math.cos(math.pi * k)), LIFT * math.sin(math.pi * k)
                foot = 28 * math.sin(math.pi * k) * (1 - k) * 2 - 10 * k * math.sin(math.pi * k)
            dy = (feet + y) - 0; dz = (leg['ankle'].z + z) - (leg['hip'].z + bob)
            a, b = leg['a'], leg['b']; d = min(math.hypot(dy, dz), (a + b) * .999)
            to = math.atan2(dz, dy); bend = math.acos(max(-1, min(1, (a * a + d * d - b * b) / (2 * a * d))))
            thigh = to + bend * way
            ky, kz = a * math.cos(thigh), a * math.sin(thigh)
            shin = math.atan2(d * math.sin(to) - kz, d * math.cos(to) - ky)
            one = math.degrees(thigh - leg['thigh']); two = math.degrees(shin - leg['shin'])
            one, two = [(v + 180) % 360 - 180 for v in (one, two)]
            frame[f'Leg_{side}_B01'] = ((0, 0, 0), (one, 0, 0))
            frame[f'Leg_{side}_B02'] = ((0, 0, 0), (two - one, 0, 0))
            frame[f'Leg_{side}_B03'] = ((0, 0, 0), (foot - two, 0, 0))
        frames.append(frame)
    return frames


def pump(bones):
    """One turn of the Nodder's crank: the beam rocks, the rods follow, and the string goes up and down."""
    at = {b['name']: b['at'] for b in bones}
    crank, beam = at['Crank'], at['Beam']; pin = at['Rods'] - crank; r = math.hypot(pin.y, pin.z); start = math.atan2(pin.z, pin.y)
    tail = (1.42, 2.18 - beam.z); b = math.hypot(*tail); rest = math.atan2(tail[1], tail[0]); rod = math.hypot(1.42 - at['Rods'].y, 2.18 - at['Rods'].z); up = math.atan2(2.18 - at['Rods'].z, 1.42 - at['Rods'].y)
    frames = []; n = 41
    for i in range(n):
        a = start + 2 * math.pi * i / (n - 1); py, pz = crank.y + r * math.cos(a), crank.z + r * math.sin(a)
        dy, dz = py - beam.y, pz - beam.z; d = math.hypot(dy, dz)
        # Where the rod's top can be: on the beam's circle, a rod's length from the pin.
        to = math.atan2(dz, dy); angle = to + math.acos(max(-1, min(1, (b * b + d * d - rod * rod) / (2 * b * d))))
        ty, tz = beam.y + b * math.cos(angle), beam.z + b * math.sin(angle); rock = angle - rest; lean = math.atan2(tz - pz, ty - py) - up
        rock = (rock + math.pi) % (2 * math.pi) - math.pi; lean = (lean + math.pi) % (2 * math.pi) - math.pi
        front = 1.92 * (math.sin(math.radians(13) - rock) - math.sin(math.radians(13)))
        frames.append({'Crank': ((0, 0, 0), (math.degrees(a - start), 0, 0)), 'Beam': ((0, 0, 0), (math.degrees(rock), 0, 0)),
                       'Rods': ((0, py - at['Rods'].y, pz - at['Rods'].z), (math.degrees(lean), 0, 0)), 'String': ((0, 0, front), (0, 0, 0))})
    return frames
