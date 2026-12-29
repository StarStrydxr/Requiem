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
    def __init__(self):
        self.image = Image.new("L", (SIZE * FINE, SIZE * FINE), 0)
        self.draw = ImageDraw.Draw(self.image)

    def shape(self, *points, ink=255):
        self.draw.polygon([(x * FINE, y * FINE) for x, y in points], fill=ink)

    def line(self, *points, width=4, ink=255):
        points = [(x * FINE, y * FINE) for x, y in points]
        self.draw.line(points, fill=ink, width=int(width * FINE), joint="curve")
        for x, y in (points[0], points[-1]):
            r = width * FINE / 2
            self.draw.ellipse([x - r, y - r, x + r, y + r], fill=ink)

    def disc(self, x, y, r, ink=255):
        self.draw.ellipse([(x - r) * FINE, (y - r) * FINE, (x + r) * FINE, (y + r) * FINE], fill=ink)

    def ring(self, x, y, r, width=4, ink=255):
        self.disc(x, y, r, ink)
        self.disc(x, y, r - width, 0)

    def box(self, x0, y0, x1, y1, round=0, ink=255):
        self.draw.rounded_rectangle([x0 * FINE, y0 * FINE, x1 * FINE, y1 * FINE], round * FINE, fill=ink)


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
        p.draw.arc([(32 - r) * FINE, (46 - r) * FINE, (32 + r) * FINE, (46 + r) * FINE], 218, 322, fill=255, width=5 * FINE)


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
        p.draw.ellipse([5 * FINE, (y - 7) * FINE, 37 * FINE, (y + 7) * FINE], fill=0)
        p.draw.ellipse([6 * FINE, (y - 6) * FINE, 36 * FINE, (y + 6) * FINE], fill=255)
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


ICONS = [fight, elite, boss, event, merchant, workshop, coins, tech, relic, module, blueprint, commander, burden, home]


def draw(icon):
    pen = Pen()
    icon(pen)
    return pen.image.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--look", type=Path, help="write one picture of all of them here, and nothing else")
    look = parser.parse_args().look
    if look:
        sheet = Image.new("L", (len(ICONS) * (SIZE + 8), SIZE + 8), 20)
        for i, icon in enumerate(ICONS):
            alpha = draw(icon)
            sheet.paste(Image.new("L", alpha.size, 255), (i * (SIZE + 8) + 4, 4), alpha)
        sheet.save(look)
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for icon in ICONS:
        pixels = np.full((SIZE, SIZE, 4), 255, np.uint8)
        pixels[..., 3] = np.asarray(draw(icon))
        (OUT / f"{icon.__name__}.dds").write_bytes(scmap.dds(SIZE, SIZE, pixels.tobytes()))
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
