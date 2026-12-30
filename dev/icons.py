#!/usr/bin/env python3
"""Draws the mod's icons: white on nothing, so that the interface can give them the player's colour.

    pip install numpy pillow
    python dev/icons.py                 # mods/requiem/textures/icons/*.dds
    python dev/icons.py --look all.png  # one picture of all of them
"""
import argparse
import math
import sys
from pathlib import Path

try:
    import numpy as np
    from PIL import Image, ImageDraw
except ImportError:
    sys.exit("This needs numpy and pillow: pip install numpy pillow")

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scmap

OUT = Path(__file__).resolve().parent.parent / "mods/requiem/textures/icons"
SIZE, FINE = 64, 8  # drawn eight times as large, on a grid from 0 to 64


class Pen:
    def __init__(self, image=None, x=0, y=0, scale=1.0):
        self.image = image or Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
        self.draw = ImageDraw.Draw(self.image)
        self.x, self.y, self.scale = x * FINE, y * FINE, scale * FINE

    def smaller(self, x, y, scale):
        """The same picture, for something that's drawn as if it were a whole icon of its own."""
        return Pen(self.image, x, y, scale)

    def at(self, x, y):
        return self.x + x * self.scale, self.y + y * self.scale

    def shape(self, *points, ink=255):
        self.draw.polygon([self.at(x, y) for x, y in points], fill=ink)

    def line(self, *points, width=4, ink=255):
        points = [self.at(x, y) for x, y in points]
        self.draw.line(points, fill=ink, width=int(width * self.scale), joint="curve")
        for x, y in (points[0], points[-1]):
            r = width * self.scale / 2
            self.draw.ellipse([x - r, y - r, x + r, y + r], fill=ink)

    def disc(self, x, y, r, ink=255):
        self.oval(x - r, y - r, x + r, y + r, ink)

    def oval(self, x0, y0, x1, y1, ink=255):
        self.draw.ellipse([*self.at(x0, y0), *self.at(x1, y1)], fill=ink)

    def ring(self, x, y, r, width=4, ink=255):
        self.disc(x, y, r, ink)
        self.disc(x, y, r - width, 0)

    def arc(self, x, y, r, start, end, width=4, ink=255):
        """Part of a ring: angles in degrees, clockwise from the right."""
        self.draw.arc([*self.at(x - r, y - r), *self.at(x + r, y + r)], start, end, fill=ink, width=int(width * self.scale))

    def box(self, x0, y0, x1, y1, round=0, ink=255):
        self.draw.rounded_rectangle([*self.at(x0, y0), *self.at(x1, y1)], round * self.scale, fill=ink)


def around(x, y, r, count, turn=0.0):
    return [(x + r * math.sin(turn + 2 * math.pi * i / count), y - r * math.cos(turn + 2 * math.pi * i / count)) for i in range(count)]


def star(x, y, outer, inner, count, turn=0.0):
    points = []
    for a, b in zip(around(x, y, outer, count, turn), around(x, y, inner, count, turn + math.pi / count)):
        points += [a, b]
    return points


def fight(p):
    """Two shells crossing, over a chevron."""
    for side in (1, -1):
        def at(x, y):
            return 32 + side * (x - 32), y
        p.line(at(14, 50), at(46, 18), width=5)
        p.shape(at(52, 8), at(56, 12), at(50, 24), at(40, 14))
        p.line(at(10, 40), at(24, 54), width=4)


def elite(p):
    """A star in a shield."""
    p.shape((32, 5), (55, 13), (53, 38), (32, 59), (11, 38), (9, 13))
    p.shape(*star(32, 29, 15, 6.5, 5), ink=0)


def boss(p):
    """A commander's head under a crown of spikes."""
    p.shape((12, 26), (8, 6), (21, 17), (32, 3), (43, 17), (56, 6), (52, 26))
    p.shape((14, 30), (50, 30), (50, 44), (42, 58), (22, 58), (14, 44))
    p.shape((19, 37), (30, 41), (30, 46), (19, 44), ink=0)
    p.shape((45, 37), (34, 41), (34, 46), (45, 44), ink=0)


def event(p):
    """A signal nobody expected."""
    p.disc(32, 46, 6)
    for r in (17, 28, 39):
        p.arc(32, 46, r, 218, 322, width=5)


def merchant(p):
    """A crate, open."""
    p.shape((8, 24), (32, 33), (32, 60), (8, 50))
    p.shape((56, 24), (35, 32), (35, 59), (56, 50))
    p.shape((8, 20), (18, 9), (42, 17), (32, 29))
    p.shape((46, 17), (56, 20), (37, 27))
    p.shape((14, 33), (26, 37.5), (26, 42), (14, 37.5), ink=0)


def workshop(p):
    """A spanner across a cog."""
    p.shape(*[q for i in range(8) for q in ((32 + r * math.sin(a), 32 - r * math.cos(a)) for r, a in (
        (20, 2 * math.pi * (i - 0.24) / 8), (28, 2 * math.pi * (i - 0.16) / 8), (28, 2 * math.pi * (i + 0.16) / 8), (20, 2 * math.pi * (i + 0.24) / 8)))])
    p.disc(32, 32, 22)
    p.disc(32, 32, 14, ink=0)
    p.line((24, 40), (40, 24), width=6)
    p.disc(41, 23, 7)
    p.shape((41, 23), (52, 18), (46, 12), ink=0)
    p.disc(23, 41, 4.5)


def coins(p):
    """Coalition Coins: one leans on a stack of others."""
    for y in (50, 42, 34):
        p.oval(5, y - 7, 37, y + 7, ink=0)
        p.oval(6, y - 6, 36, y + 6)
    p.disc(41, 26, 21, ink=0)
    p.disc(41, 26, 19)
    p.ring(41, 26, 14.5, 2, ink=0)
    p.disc(41, 26, 12.5)
    p.shape(*star(41, 26, 9, 3.6, 4), ink=0)


def tech(p):
    """A chip."""
    for i in (20, 32, 44):
        for a, b in (((i, 6), (i, 58)), ((6, i), (58, i))):
            p.line(a, b, width=4)
    p.box(13, 13, 51, 51, 4, ink=0)
    p.box(15, 15, 49, 49, 4)
    p.box(22, 22, 42, 42, 2, ink=0)
    p.shape((32, 25), (39, 32), (32, 39), (25, 32))


def relic(p):
    """A cut stone, held."""
    p.shape((20, 10), (44, 10), (54, 24), (32, 54), (10, 24))
    p.line((10, 24), (54, 24), width=2.5, ink=0)
    p.line((20, 10), (25, 24), (32, 53), width=2, ink=0)
    p.line((44, 10), (39, 24), (32, 53), width=2, ink=0)
    p.line((25, 24), (32, 10), (39, 24), width=2, ink=0)


def module(p):
    """A building with its foundations showing."""
    p.shape((8, 58), (8, 32), (20, 24), (20, 32), (32, 24), (32, 32), (44, 24), (44, 58))
    p.box(47, 10, 56, 58, 1)
    for x in (13, 25):
        p.box(x, 40, x + 7, 47, 1, ink=0)
    p.box(36, 44, 42, 58, 1, ink=0)


def blueprint(p):
    """A drawing, half unrolled."""
    p.box(9, 9, 55, 50, 2)
    p.box(9, 46, 55, 57, 5)
    p.line((13, 51.5), (51, 51.5), width=2, ink=0)
    p.ring(26, 27, 10, 2.5, ink=0)
    p.disc(26, 27, 7.5)
    p.line((26, 14), (26, 40), width=1.6, ink=0)
    p.line((13, 27), (39, 27), width=1.6, ink=0)
    p.line((43, 16), (50, 16), width=2, ink=0)
    p.line((43, 22), (50, 22), width=2, ink=0)
    p.line((43, 28), (48, 28), width=2, ink=0)


def commander(p):
    """Head and shoulders, in a helmet."""
    p.shape((22, 8), (42, 8), (47, 16), (46, 30), (39, 37), (25, 37), (18, 30), (17, 16))
    p.shape((22, 19), (42, 19), (41, 26), (34, 28), (30, 28), (23, 26), ink=0)
    p.shape((5, 58), (8, 43), (24, 38), (32, 46), (40, 38), (56, 43), (59, 58))
    p.line((17, 49), (17, 58), width=2, ink=0)
    p.line((47, 49), (47, 58), width=2, ink=0)


def burden(p):
    """A weight."""
    p.ring(32, 15, 11, 5)
    p.shape((17, 22), (47, 22), (57, 58), (7, 58))
    p.shape((24, 34), (32, 42), (40, 34), (40, 40), (32, 48), (24, 40), ink=0)


def home(p):
    """A gate, with the way home in it."""
    p.disc(32, 34, 27)
    p.disc(32, 34, 20, ink=0)
    p.shape((0, 52), (64, 52), (64, 64), (0, 64), ink=0)
    p.box(6, 53, 58, 58, 1)
    p.shape((32, 20), (45, 33), (38, 33), (38, 47), (26, 47), (26, 33), (19, 33))


def skull(p):
    p.disc(32, 26, 21)
    p.box(21, 36, 43, 57, 3)
    p.disc(23.5, 28, 6, ink=0)
    p.disc(40.5, 28, 6, ink=0)
    p.shape((32, 35), (36, 42), (28, 42), ink=0)
    for x in (28, 36):
        p.line((x, 49), (x, 58), width=2, ink=0)


def hawk(p):
    """From below, with its wings out."""
    p.shape((32, 6), (38, 16), (58, 12), (62, 26), (54, 24), (52, 33), (45, 29), (40, 36), (38, 46), (46, 58), (32, 53),
            (18, 58), (26, 46), (24, 36), (19, 29), (12, 33), (10, 24), (2, 26), (6, 12), (26, 16))


def wolf(p):
    """Its head, seen from the front."""
    p.shape((9, 4), (25, 17), (39, 17), (55, 4), (57, 28), (47, 42), (38, 48), (35, 59), (29, 59), (26, 48), (17, 42), (7, 28))
    p.shape((16, 28), (28, 34), (25, 37), (18, 34), ink=0)
    p.shape((48, 28), (36, 34), (39, 37), (46, 34), ink=0)


def flame(p):
    p.shape((34, 3), (46, 18), (44, 27), (51, 22), (55, 38), (48, 53), (36, 60), (24, 59), (12, 50), (9, 36), (16, 22), (20, 31), (27, 20))
    p.shape((33, 32), (41, 42), (40, 51), (32, 55), (24, 50), (24, 42), (29, 44), ink=0)


def bolt(p):
    p.shape((37, 3), (12, 36), (28, 36), (22, 61), (51, 25), (35, 25), (46, 3))


def moon(p):
    p.disc(30, 32, 27)
    p.disc(42, 26, 22, ink=0)
    p.shape(*star(46, 26, 11, 4.5, 4))


def tower(p):
    """A rook."""
    p.shape((13, 6), (22, 6), (22, 13), (28, 13), (28, 6), (36, 6), (36, 13), (42, 13), (42, 6), (51, 6), (51, 23), (44, 28), (47, 48), (17, 48), (20, 28), (13, 23))
    p.box(10, 51, 54, 59, 2)
    p.box(29, 33, 35, 43, 2, ink=0)


def airlift(p):
    """A transport from above, with an arrow down out of it."""
    p.shape((26, 4), (38, 4), (40, 14), (58, 10), (61, 24), (40, 30), (24, 30), (3, 24), (6, 10), (24, 14))
    p.box(29, 34, 35, 47)
    p.shape((20, 46), (44, 46), (32, 61))


def civilians(p):
    """Three houses."""
    p.shape((14, 22), (25, 32), (25, 56), (3, 56), (3, 32))
    p.shape((50, 22), (61, 32), (61, 56), (39, 56), (39, 32))
    p.shape((32, 6), (46, 19), (46, 60), (18, 60), (18, 19), ink=0)
    p.shape((32, 10), (43, 21), (43, 58), (21, 58), (21, 21))
    p.box(28, 44, 36, 58, ink=0)
    p.box(26, 26, 30, 33, ink=0)
    p.box(34, 26, 38, 33, ink=0)


def trade(p):
    p.shape((4, 20), (40, 20), (40, 8), (60, 25), (40, 42), (40, 30), (4, 30))
    p.shape((60, 44), (24, 44), (24, 32), (4, 47), (24, 62), (24, 54), (60, 54))


# What technologies and relics are drawn with.

def tank(p, barrel=True):
    """From the side, on tracks."""
    p.box(4, 42, 60, 57, 7.5)
    for x in (13, 25.5, 38.5, 51):
        p.disc(x, 49.5, 4, ink=0)
    p.shape((6, 40), (11, 31), (52, 31), (59, 40))
    p.shape((17, 29), (21, 18), (39, 18), (43, 29))
    if barrel:
        p.line((38, 23), (61, 20), width=5)


def carrier(p):
    """The same tracks, with room for something on top."""
    p.box(4, 44, 60, 58, 7)
    for x in (13, 25.5, 38.5, 51):
        p.disc(x, 51, 3.8, ink=0)
    p.shape((6, 42), (10, 34), (54, 34), (59, 42))


def missile(p, x, y, turn, long=30, wide=9):
    """One that points where it's turned to, with the middle of its tail at a point."""
    def at(along, across):
        return x + along * math.sin(turn) + across * math.cos(turn), y - along * math.cos(turn) + across * math.sin(turn)
    half = wide / 2
    p.shape(at(0, -half), at(0, half), at(long * 0.68, half), at(long, 0), at(long * 0.68, -half))
    for side in (-1, 1):
        p.shape(at(-1, side * half), at(-3, side * wide * 1.15), at(long * 0.16, side * wide * 1.1), at(long * 0.32, side * half))


def fighter(p):
    """From above, going up."""
    p.shape((32, 3), (37, 15), (38, 26), (60, 42), (60, 48), (38, 43), (37, 52), (45, 58), (45, 61), (32, 58),
            (19, 61), (19, 58), (27, 52), (26, 43), (4, 48), (4, 42), (26, 26), (27, 15))


def extractor(p):
    """A derrick over what it digs up."""
    p.line((32, 5), (13, 46), width=4.5)
    p.line((32, 5), (51, 46), width=4.5)
    p.line((24.5, 22), (39.5, 22), width=3.5)
    p.line((19, 34), (45, 34), width=3.5)
    p.line((32, 8), (32, 44), width=4)
    p.shape((25, 43), (39, 43), (32, 60))
    p.box(6, 45, 23, 51, 1)
    p.box(41, 45, 58, 51, 1)


def level(p, count):
    """Stripes for a better version of something, at the bottom."""
    for i in range(count):
        x = 32 + (i - (count - 1) / 2) * 11
        p.box(x - 5.5, 52, x + 5.5, 63, 0, ink=0)
        p.box(x - 3.5, 53, x + 3.5, 62, 1.5)


def dome(p, width=4):
    """A shield over whatever is drawn inside."""
    p.arc(32, 47, 28, 180, 360, width=width)
    p.box(2, 47, 62, 52, 2)


def plus(p, x, y, size, ink=255):
    p.box(x - size, y - size / 3, x + size, y + size / 3, 0.6, ink)
    p.box(x - size / 3, y - size, x + size / 3, y + size, 0.6, ink)


def corner(p, r=16):
    """Room for a sign at the bottom right."""
    p.disc(48, 48, r, ink=0)


def burst(p, x, y, r):
    p.shape(*star(x, y, r, r * 0.42, 6))


def shell(p, x, y, long, wide):
    """Upright, with its tip at the top."""
    p.shape((x - wide / 2, y + long), (x - wide / 2, y + long * 0.42), (x - wide * 0.3, y + long * 0.16), (x, y),
            (x + wide * 0.3, y + long * 0.16), (x + wide / 2, y + long * 0.42), (x + wide / 2, y + long))


def cog(p, x, y, r, teeth=8):
    p.shape(*[q for i in range(teeth) for q in ((x + far * math.sin(a), y - far * math.cos(a)) for far, a in (
        (r * 0.74, 2 * math.pi * (i - 0.26) / teeth), (r, 2 * math.pi * (i - 0.16) / teeth),
        (r, 2 * math.pi * (i + 0.16) / teeth), (r * 0.74, 2 * math.pi * (i + 0.26) / teeth)))])


def cannon(p):
    """A long barrel on a round base."""
    p.line((22, 40), (54, 14), width=9)
    p.shape((49, 5), (62, 17), (56, 23), (43, 11))
    p.disc(22, 40, 13)
    p.disc(22, 40, 5, ink=0)
    p.shape((4, 60), (10, 48), (36, 48), (42, 60))


def factory(p):
    p.shape((5, 58), (5, 26), (20, 15), (20, 26), (35, 15), (35, 26), (50, 15), (50, 6), (59, 6), (59, 58))


# Technologies: tech_ and the id of each in data/tech.lua.

def tech_artillery(p):
    """A gun that points up, and where its shell goes."""
    carrier(p)
    p.line((24, 34), (44, 11), width=7)
    p.disc(24, 33, 8)
    p.disc(54, 7, 4.5)


def tech_air(p):
    fighter(p)


def tech_bombers(p):
    """Wide wings, and what falls from under them."""
    p.shape((32, 2), (37, 9), (38, 14), (62, 22), (62, 29), (38, 27), (36, 36), (42, 40), (42, 43), (22, 43), (22, 40), (28, 36), (26, 27), (2, 29), (2, 22), (26, 14), (27, 9))
    for x, y in ((16, 38), (48, 38), (32, 46)):
        p.oval(x - 4, y, x + 4, y + 13)
        p.shape((x - 4.5, y - 3), (x + 4.5, y - 3), (x + 1.5, y + 4), (x - 1.5, y + 4))


def tech_anti_air(p):
    """Two barrels, straight up between their bursts."""
    p.shape((12, 60), (17, 47), (47, 47), (52, 60))
    p.box(21, 36, 43, 49, 3)
    for x in (26, 38):
        p.line((x, 40), (x, 17), width=5)
    burst(p, 11, 15, 10)
    burst(p, 53, 15, 10)
    burst(p, 32, 7, 6)


def tech_logistics(p):
    """Full tanks, and a dish that turns."""
    for x in (4, 24):
        p.box(x, 36, x + 17, 58, 3)
        p.line((x + 1, 43), (x + 16, 43), width=2, ink=0)
        p.line((x + 1, 50), (x + 16, 50), width=2, ink=0)
    p.shape((44, 58), (50, 34), (54, 34), (60, 58))
    p.shape((38, 10), (60, 32), (52, 36), (40, 30), (33, 18))
    p.line((49, 21), (57, 13), width=3)
    p.disc(57, 13, 3.5)


def tech_t2_mex(p):
    extractor(p.smaller(5, -1, 0.84))
    level(p, 2)


def tech_t2_land(p):
    tank(p)


def tech_t2_missiles(p):
    """A launcher with its missile up."""
    carrier(p)
    p.shape((15, 35), (12, 28), (24, 20), (30, 35))
    missile(p, 22, 27, 0.95, long=42, wide=9)


def tech_t2_defence(p):
    """A turret behind a wall."""
    p.line((30, 25), (59, 25), width=7)
    p.shape((13, 37), (17, 16), (33, 13), (40, 20), (40, 37))
    p.shape((5, 60), (9, 40), (55, 40), (59, 60))
    p.line((11, 50), (53, 50), width=2, ink=0)
    for x, y in ((32, 41), (21, 51), (43, 51)):
        p.line((x, y), (x, y + 8), width=2, ink=0)


def tech_shields(p):
    dome(p)
    p.box(22, 32, 42, 46, 1)
    p.box(27, 23, 37, 33, 1)


def tech_t2_power(p):
    """What goes round a bolt."""
    p.ring(32, 32, 29, 4.5)
    for x, y in ((32, 3), (57, 47), (7, 47)):
        p.disc(x, y, 8.5, ink=0)
        p.disc(x, y, 6)
    bolt(p.smaller(14, 14, 0.57))


def tech_gunships(p):
    """Two engines on short wings, and its guns out in front."""
    p.shape((32, 8), (39, 16), (40, 40), (36, 58), (28, 58), (24, 40), (25, 16))
    p.box(13, 25, 51, 33, 1)
    for x in (11, 53):
        p.ring(x, 29, 11, 3.5)
        p.disc(x, 29, 3.5)
    p.line((27, 12), (27, 3), width=3)
    p.line((37, 12), (37, 3), width=3)
    p.box(20, 52, 44, 57, 1)


def tech_t2_batteries(p):
    """A silo that's open, beside a heavy gun."""
    cannon(p.smaller(-1, 9, 0.8))
    missile(p, 52, 50, 0, long=30, wide=8)
    p.box(42, 50, 62, 57, 1)


def tech_t3_mex(p):
    extractor(p.smaller(5, -1, 0.84))
    level(p, 3)


def tech_t3_land(p):
    """A bot, from the front."""
    p.box(23, 5, 41, 17, 3)
    p.box(27, 9, 37, 12.5, 0, ink=0)
    p.shape((12, 19), (52, 19), (46, 38), (18, 38))
    for side in (1, -1):
        def at(x, y):
            return 32 + side * x, y
        p.line(at(24, 22), at(25, 42), width=8)
        p.line(at(9, 38), at(12, 55), width=8)
        p.shape(at(5, 60), at(5, 54), at(20, 54), at(20, 60))


def tech_escort(p):
    """A shield that goes along."""
    p.arc(32, 45, 29, 180, 360, width=4)
    tank(p.smaller(11, 24, 0.66), barrel=False)
    p.line((30, 38), (23, 27), width=3)
    p.line((36, 38), (29, 27), width=3)


def tech_air_assault(p):
    """A tank under a transport."""
    p.shape((22, 4), (42, 4), (47, 11), (62, 11), (62, 20), (47, 22), (17, 22), (2, 20), (2, 11), (17, 11))
    for x in (21, 43):
        p.line((x, 22), (x, 36), width=3)
    tank(p.smaller(12, 26, 0.62))


def tech_strike_wing(p):
    fighter(p.smaller(18, 0, 0.46))
    fighter(p.smaller(1, 29, 0.46))
    fighter(p.smaller(34, 29, 0.46))


def tech_air_supremacy(p):
    """One wing, and the stars it has earned."""
    p.shape((32, 4), (62, 30), (62, 37), (49, 34), (43, 41), (36, 35), (32, 40), (28, 35), (21, 41), (15, 34), (2, 37), (2, 30))
    for x, y in ((14, 53), (32, 54), (50, 53)):
        p.shape(*star(x, y, 9, 3.9, 5))


def tech_bastion(p):
    """Two shields over one reactor."""
    p.arc(32, 50, 30, 180, 360, width=4)
    p.arc(32, 50, 23, 180, 360, width=3)
    p.box(1, 50, 63, 56, 2)
    bolt(p.smaller(18, 27.5, 0.42))


def tech_prototype(p):
    """Something large, on six legs."""
    for side in (1, -1):
        def at(x, y):
            return 32 + side * x, y
        for knee, foot in (((24, 9), (30, 33)), ((27, 22), (29, 52)), ((18, 30), (16, 60))):
            p.line(at(6, 28), at(*knee), at(*foot), width=4.5)
    p.shape((32, 10), (43, 17), (45, 33), (39, 44), (25, 44), (19, 33), (21, 17))
    p.shape((25, 24), (39, 24), (36, 30), (28, 30), ink=0)
    p.line((32, 42), (32, 53), width=4)


# Relics: relic_ and the id of each in data/relics.lua.

def relic_plating(p):
    """A plate with its bolts."""
    p.shape((18, 5), (46, 5), (59, 18), (59, 46), (46, 59), (18, 59), (5, 46), (5, 18))
    p.shape((22, 13), (42, 13), (51, 22), (51, 42), (42, 51), (22, 51), (13, 42), (13, 22), ink=0)
    p.shape((23, 16), (41, 16), (48, 23), (48, 41), (41, 48), (23, 48), (16, 41), (16, 23))
    for x, y in ((24, 24), (40, 24), (24, 40), (40, 40)):
        p.disc(x, y, 3.4, ink=0)


def relic_hot_barrels(p):
    """A barrel that glows, and the heat over it."""
    p.box(4, 40, 48, 56, 2)
    p.box(46, 36, 60, 60, 2)
    for x in (14, 24, 34):
        p.line((x, 44), (x, 52), width=2.5, ink=0)
    for x in (12, 27, 42):
        p.line((x, 32), (x + 5, 25), (x, 17), (x + 5, 9), width=4)


def relic_long_sights(p):
    p.ring(32, 32, 24, 4.5)
    for a, b in (((32, 2), (32, 21)), ((32, 43), (32, 62)), ((2, 32), (21, 32)), ((43, 32), (62, 32))):
        p.line(a, b, width=4)
    p.disc(32, 32, 4)


def relic_field_repairs(p):
    """A cog with a cross in it."""
    cog(p, 32, 32, 30)
    p.disc(32, 32, 18, ink=0)
    plus(p, 32, 32, 13)


def relic_assembly_lines(p):
    """A press over a belt, and what comes off it."""
    p.box(3, 45, 61, 59, 7)
    for x in (12, 25, 39, 52):
        p.disc(x, 52, 4, ink=0)
    p.box(6, 4, 34, 13, 1)
    p.box(15, 12, 25, 20)
    p.shape((9, 19), (31, 19), (27, 26), (13, 26))
    p.box(13, 30, 27, 43, 1)
    p.shape((35, 31), (46, 31), (46, 24), (60, 36), (46, 48), (46, 41), (35, 41))


def relic_deep_drills(p):
    """A bit, on its way down."""
    p.box(24, 2, 40, 13, 2)
    p.shape((14, 14), (50, 14), (32, 62))
    for y, half in ((23, 16), (33, 13), (43, 9)):
        p.line((32 - half, y + 4), (32 + half, y - 4), width=3, ink=0)


def relic_vanguard(p):
    """Everyone goes the same way."""
    for x, y, k in ((32, 3, 1.0), (13, 26, 0.72), (51, 26, 0.72)):
        p.shape((x, y), (x + 17 * k, y + 32 * k), (x, y + 24 * k), (x - 17 * k, y + 32 * k))
    p.shape((32, 37), (43, 59), (32, 53), (21, 59))


def relic_airlift(p):
    airlift(p)


def heart(p):
    p.disc(19, 21, 15.5)
    p.disc(45, 21, 15.5)
    p.shape((5.5, 28), (32, 19), (58.5, 28), (32, 59))


def relic_second_wind(p):
    """It beats again."""
    heart(p)
    p.line((7, 32), (21, 32), (27, 20), (35, 44), (41, 32), (57, 32), width=4, ink=0)


def relic_gun(p):
    cannon(p)


def relic_engineering(p):
    """A hammer and a spanner."""
    p.line((14, 54), (44, 20), width=7)
    p.shape((30, 14), (42, 3), (60, 20), (49, 31))
    p.line((50, 54), (24, 26), width=11, ink=0)
    p.line((50, 54), (22, 22), width=7)
    p.disc(17, 17, 13)
    p.shape((17, 21), (1, 8), (8, 1), (21, 17), ink=0)


def relic_nano_repair(p):
    """Small parts that find their place."""
    for x, y in ((32, 12), (15, 22), (49, 22), (15, 42), (49, 42), (32, 52)):
        p.shape(*around(x, y, 10, 6))
    plus(p, 32, 32, 9)


def relic_rapid_loaders(p):
    """Shells, one behind the other."""
    for x in (14, 32, 50):
        shell(p, x, 6, 38, 13)
        p.box(x - 6.5, 47, x + 6.5, 53, 1)
    p.line((8, 60), (56, 60), width=4)


def relic_light_frames(p):
    """Faster than its own tracks."""
    for x in (18, 38):
        p.shape((x - 6, 8), (x + 5, 8), (x + 23, 32), (x + 5, 56), (x - 6, 56), (x + 11, 32))
    for y, start in ((20, 5), (32, 2), (44, 5)):
        p.line((start, y), (start + 11, y), width=4)


def helmet(p):
    p.disc(32, 30, 22)
    p.box(5, 30, 59, 60, 0, ink=0)
    p.box(4, 30, 60, 37, 3)
    p.box(27, 4, 37, 27, 3)
    p.line((22.5, 14), (22.5, 27), width=2.5, ink=0)
    p.line((41.5, 14), (41.5, 27), width=2.5, ink=0)
    p.shape((14, 40), (50, 40), (46, 52), (38, 60), (26, 60), (18, 52))


def relic_engineer_corps(p):
    helmet(p.smaller(17, -1, 0.47))
    helmet(p.smaller(0, 31, 0.47))
    helmet(p.smaller(34, 31, 0.47))


def relic_quartermaster(p):
    """A bag that's full."""
    p.shape((22, 4), (30, 8), (34, 4), (43, 6), (39, 18), (26, 18))
    p.box(23, 19, 42, 24, 2)
    p.shape((25, 26), (40, 26), (55, 42), (56, 53), (48, 60), (16, 60), (8, 53), (9, 42))
    p.disc(32, 44, 10, ink=0)
    p.shape(*star(32, 44, 8, 3.2, 4))


def relic_drill(p):
    """A sergeant's stripes."""
    for y in (24, 37, 50):
        p.shape((6, y), (32, y - 13), (58, y), (58, y + 9), (32, y - 4), (6, y + 9))
    p.shape(*star(32, 9, 8, 3.4, 5))


def relic_marked_targets(p):
    """A pin in a map."""
    p.oval(6, 42, 58, 62)
    p.oval(11, 45, 53, 58, ink=0)
    p.shape((32, 55), (11, 23), (53, 23), ink=0)
    p.shape((32, 52), (15, 26), (49, 26))
    p.disc(32, 20, 18.5)
    p.disc(32, 20, 9, ink=0)
    p.disc(32, 20, 4)


def relic_scavenger(p):
    """A magnet, and what it finds."""
    p.arc(32, 28, 26, 0, 180, width=13)
    p.box(6, 14, 19, 29)
    p.box(45, 14, 58, 29)
    p.box(5, 14, 59, 17, 0, ink=0)
    p.box(6, 4, 19, 14)
    p.box(45, 4, 58, 14)
    p.shape((27, 4), (35, 2), (37, 10), (29, 13))
    p.shape((24, 20), (31, 17), (33, 25), (26, 26))
    p.shape((35, 18), (41, 21), (37, 27))


def relic_saboteurs(p):
    """It's about to go off."""
    p.disc(27, 39, 21)
    p.shape((34, 14), (47, 25), (42, 31), (29, 20))
    p.arc(47, 20, 11, 190, 300, width=4)
    burst(p, 55, 10, 9)
    p.arc(27, 39, 14, 180, 250, width=4, ink=0)


def relic_rear_guard(p):
    """They turn round."""
    p.arc(30, 30, 25, 180, 360, width=9)
    p.box(46, 29, 55, 42)
    p.shape((38, 40), (63, 40), (50.5, 58))
    p.box(5, 29, 14, 58)
    p.shape((22, 26), (38, 26), (38, 40), (30, 48), (22, 40))


def relic_capacitors(p):
    """Full of what a commander fires."""
    p.box(23, 2, 41, 9, 2)
    p.box(11, 8, 53, 61, 5)
    p.box(16, 13, 48, 56, 2, ink=0)
    bolt(p.smaller(13.5, 15.5, 0.6))


def relic_siege_doctrine(p):
    """A long way, over everything between."""
    p.shape((2, 60), (6, 50), (18, 50), (22, 60))
    p.line((12, 50), (20, 38), width=6)
    for i in range(6):
        turn = math.radians(214 + i * 21)
        p.disc(37 + 21 * math.cos(turn), 38 + 28 * math.sin(turn), 2.6 + i * 0.25)
    burst(p, 53, 50, 13)


def relic_glass_cannon(p):
    """It won't stand much."""
    cannon(p)
    p.line((36, 12), (43, 23), (39, 27), (47, 36), width=2.6, ink=0)
    p.line((8, 34), (18, 37), (16, 44), (27, 48), (25, 60), width=2.6, ink=0)


def relic_bulwark(p):
    """A wall."""
    for row, y in enumerate((9, 21, 33, 45)):
        edges = (4, 23, 42, 61) if row % 2 == 0 else (4, 13, 32, 51, 61)
        for a, b in zip(edges, edges[1:]):
            p.box(a, y, b - 2, y + 10, 0.8)


def relic_armoured_escort(p):
    tank(p.smaller(18, -7, 0.7))
    tank(p.smaller(1, 20, 0.7))


def relic_harmonic_reactors(p):
    """One note, further and further out."""
    p.ring(32, 32, 30, 3)
    p.ring(32, 32, 22, 3.5)
    p.disc(32, 32, 14)
    p.shape(*star(32, 32, 10, 3.5, 4), ink=0)


def relic_long_reach(p):
    """A lance."""
    p.line((6, 58), (40, 24), width=5)
    p.shape((61, 3), (52, 32), (43, 21), (32, 12))
    p.line((9, 43), (21, 55), width=4)
    p.line((57, 7), (45, 19), width=2.4, ink=0)


def relic_living_walls(p):
    """Bricks that grow back."""
    relic_bulwark(p)
    corner(p, 17)
    plus(p, 48, 48, 13)


def relic_parallel_minds(p):
    """Everyone thinks of the same thing."""
    around_it = around(32, 32, 23, 5)
    for x, y in around_it:
        p.line((32, 32), (x, y), width=3)
    p.line(*around_it, around_it[0], width=3)
    p.disc(32, 32, 9)
    for x, y in around_it:
        p.disc(x, y, 7)


def relic_unbroken(p):
    """A commander that mends."""
    commander(p)
    corner(p, 17)
    plus(p, 48, 48, 13)


def relic_tribute(p):
    """Mass, handed over."""
    def cube(x, y, r):
        p.shape((x, y - r), (x + r * 0.87, y - r / 2), (x, y), (x - r * 0.87, y - r / 2))
        p.shape((x - r * 0.87, y - r / 2 + 1.8), (x - 1, y + 1.4), (x - 1, y + r), (x - r * 0.87, y + r / 2))
        p.shape((x + r * 0.87, y - r / 2 + 1.8), (x + 1, y + 1.4), (x + 1, y + r), (x + r * 0.87, y + r / 2))
    cube(32, 14, 12)
    cube(20, 34, 12)
    cube(44, 34, 12)
    p.arc(32, 26, 34, 40, 140, width=5)


ICONS = [fight, elite, boss, event, merchant, workshop, coins, tech, relic, module, blueprint, commander, burden, home,
         skull, hawk, wolf, flame, bolt, moon, tower, airlift, civilians, trade]
ICONS += [draws for name, draws in list(globals().items()) if name.startswith(("tech_", "relic_"))]


def draw(icon):
    pen = Pen()
    icon(pen)
    return pen.image.resize((SIZE, SIZE), Image.LANCZOS)


def look(path):
    """All of them on one picture, as large as they're drawn and as small as they're ever shown."""
    across, cell = 14, SIZE + 40
    sheet = Image.new("RGB", (across * cell, -(-len(ICONS) // across) * (SIZE + 30)), (20, 24, 30))
    write = ImageDraw.Draw(sheet)
    for i, icon in enumerate(ICONS):
        x, y = i % across * cell + 4, i // across * (SIZE + 30) + 4
        alpha = draw(icon)
        sheet.paste(Image.new("RGB", alpha.size, (120, 210, 255)), (x, y), alpha)
        small = alpha.resize((18, 18), Image.LANCZOS)
        sheet.paste(Image.new("RGB", small.size, (255, 255, 255)), (x + SIZE + 6, y + 40), small)
        write.text((x, y + SIZE + 4), icon.__name__.replace("relic_", "r ").replace("tech_", "t "), fill=(150, 150, 150))
    sheet.save(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--look", type=Path, help="write one picture of all of them here, and nothing else")
    picture = parser.parse_args().look
    if picture:
        return look(picture)
    OUT.mkdir(parents=True, exist_ok=True)
    for icon in ICONS:
        pixels = np.full((SIZE, SIZE, 4), 255, np.uint8)
        pixels[..., 3] = np.asarray(draw(icon))
        (OUT / f"{icon.__name__}.dds").write_bytes(scmap.dds(SIZE, SIZE, pixels.tobytes()))
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
