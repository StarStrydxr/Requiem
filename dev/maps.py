#!/usr/bin/env python3
"""Makes the maps, a series of five for the acts of a run, out of maps from the Neroxis Map Generator.

    pip install numpy scipy
    python dev/maps.py --neroxis NeroxisGen_1.23.0.jar --java <java 25>    # makes all of them again
    python dev/maps.py --neroxis ... --map red2                            # only this one
    python dev/maps.py --texts                                             # only their names and descriptions
    python dev/maps.py --check                                             # checks the ones that are there

The generator is FAF's own: https://github.com/FAForever/Neroxis-Map-Generator (MIT). It shapes and
paints the land. A map is 1024 by 1024, cut into sectors of different sizes (LAYOUTS). Each is a generated
map of its own, with two halves alike and cut down to its size. This joins them, finds places for the players on one
half and as many opponents opposite them, and puts mass points where they can be built on.

A sector is played on as much of it as the group needs (modules/sim/Places.lua). A big one has eight places:
1 to 4 are near each other, and so are 5 to 8, somewhere else in it, so that a small group can fight in it twice, over
other ground. A small one has four, and only small groups come there. Either side can be the players'. Markers in
the save file say where all is:

    S1_P1 .. S1_P8        where players gate in, in the first sector
    S1_E1 .. S1_E8        where opponents have their bases, each opposite the player of its number
    S1_Zone1, S1_Zone2    what's fought over in the middle, for places 1 to 4 and for 5 to 8
    S1_F1 ..              places on the way that waves can come from
    S1_P1_M1 .. M6, H     the mass points and the hydrocarbon deposit of a base. E1 has them too
    S1_X1 ..              mass points further out
    S1_Y1 ..              hydrocarbon deposits further out
    S1_C1 .. S1_C4        where a settlement can be: the first two near places 1 to 4, the others near 5 to 8

They aren't the game's own kind of marker for deposits: the mod makes the deposits as a run starts, only for as many
as play, so that none show where nobody can build. The scenario file says which sectors there are, how big, and what kind of
ground each is.
"""
import argparse
import math
import re
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    import numpy as np
    from scipy import ndimage
except ImportError:
    sys.exit("This needs numpy and scipy: pip install numpy scipy")

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scmap

MAPS = Path(__file__).resolve().parent.parent / "maps"
SIZE = 1024
PLAYERS, GROUP = 8, 4
STEEPEST = 0.75  # what land units can still climb, in height per unit of ground

# As in modules/sim/Places.lua.
MARGIN, LEAST = 88, 224

BASE = 34  # a base's room is level this far out, and its edge goes over into the land up to BASE_EDGE
BASE_EDGE = 72  # far enough that it's no step: shots don't get over one, and a fight at it never ends
AROUND = 44  # how far out a place has to be about level already
APART = 72  # between two bases of a side
OPPOSED = 116  # between a base and any of the other side
FROM_EDGE = 48  # between a base and the edge of its sector
FURTHER = 64  # as many mass points as this lie outside the bases of a big sector, and half as many of a small one
SETTLEMENT = 13  # how much room a settlement takes, from its middle

# Around a base's middle. The first six mass points are for the mod's own extractors.
BASE_MASS = [(0, -13), (0, 13), (-13, 0), (13, 0), (-14, -14), (14, 14)]
BASE_HYDRO = (-21, 12)

# How a map is cut into sectors: x, z, width and height. The generator's sizes are in steps of 64.
LAYOUTS = {
    "field": [(0, 0, 640, 640), (640, 0, 384, 640), (0, 640, 640, 384), (640, 640, 384, 384)],
    "bricks": [(0, 0, 512, 640), (512, 0, 512, 384), (0, 640, 512, 384), (512, 384, 512, 640)],
    "steps": [(0, 0, 576, 576), (0, 576, 576, 448), (576, 0, 448, 384), (576, 384, 448, 320), (576, 704, 448, 320)],
    "tower": [(384, 448, 640, 576), (0, 384, 384, 640), (384, 0, 640, 448), (0, 0, 384, 384)],
    "lane": [(0, 512, 512, 512), (512, 512, 512, 512), (0, 0, 704, 512), (704, 0, 320, 512)],
}

# The maps come in series: one for each act of a run, in places that belong together. data/maps.lua tells the
# mod about them, and tests/run.py checks that the two agree. For each map: the act it's for, its look (a
# biome of the generator's, but not SUNSET, which paints with files of its own), the colours of its preview (ground, cliff,
# water), its layout, and its sectors in the layout's order: the generator's terrain style, how its halves mirror
# ("X": left and right, "Z": top and bottom, "XZ" and "ZX": across a diagonal, which takes a square one, "POINT2":
# turned around), how far the first two bases are apart, its props, and where to start looking for a seed.
SERIES = {
    "road": "The Long Road",
    "red": "The Red Line",
    "quiet": "The Quiet Land",
}

MAPS_OF = {
    "act1": dict(series="road", act=1, version=3, name="The Verge", biome="WONDER", colours=[(92, 112, 58), (112, 104, 84), (64, 104, 124)],
                 layout="field", sectors=[("BASIC", "POINT2", 220, "BASIC", 1000), ("VALLEY", "Z", 300, "ROCK_FIELD", 1050),
                                          ("CENTER_LAKE", "Z", 160, "BASIC", 1100), ("LITTLE_MOUNTAIN", "ZX", 190, "BOULDER_FIELD", 1150)]),
    "act2": dict(series="road", act=2, version=3, name="The Shelf", biome="DESERT", colours=[(176, 146, 96), (124, 96, 66), (84, 118, 122)],
                 layout="bricks", sectors=[("DROP_PLATEAU", "Z", 230, "BOULDER_FIELD", 1200), ("MOUNTAIN_RANGE", "Z", 150, "BASIC", 1250),
                                           ("BASIC", "X", 280, "ROCK_FIELD", 1300), ("FRACTAL_LAND", "POINT2", 200, "BOULDER_FIELD", 1350)]),
    "act3": dict(series="road", act=3, version=3, name="The Furnace", biome="MOONLIGHT", colours=[(150, 72, 32), (84, 78, 76), (72, 84, 104)],
                 layout="steps", sectors=[("LITTLE_MOUNTAIN", "XZ", 240, "ROCK_FIELD", 1400), ("FRACTAL_LAND", "X", 200, "BASIC", 1450),
                                          ("VALLEY", "X", 180, "BOULDER_FIELD", 1500), ("BASIC", "X", 230, "ROCK_FIELD", 1550),
                                          ("MOUNTAIN_RANGE", "POINT2", 160, "BASIC", 1600)]),
    "act4": dict(series="road", act=4, version=3, name="The Hollow", biome="CRYSTALLINE", colours=[(72, 62, 62), (44, 40, 42), (56, 70, 84)],
                 layout="tower", sectors=[("MOUNTAIN_RANGE", "X", 250, "ROCK_FIELD", 1650), ("BASIC", "Z", 320, "BOULDER_FIELD", 1700),
                                          ("FRACTAL_PLATEAU", "POINT2", 200, "BASIC", 1750), ("VALLEY", "XZ", 170, "BASIC", 1800)]),
    "act5": dict(series="road", act=5, version=3, name="The Crown", biome="FRITHEN", colours=[(196, 206, 214), (120, 128, 138), (90, 128, 156)],
                 layout="lane", sectors=[("CENTER_LAKE", "POINT2", 240, "BASIC", 1850), ("LITTLE_MOUNTAIN", "Z", 180, "ROCK_FIELD", 1900),
                                         ("FRACTAL_LAND", "X", 280, "BASIC", 1950), ("MOUNTAIN_RANGE", "Z", 300, "BOULDER_FIELD", 2000)]),
    "red1": dict(series="red", act=1, version=1, name="The Digs", biome="MARS", colours=[(168, 116, 76), (112, 74, 54), (92, 104, 112)],
                 layout="steps", sectors=[("FRACTAL_LAND", "Z", 200, "ROCK_FIELD", 2050), ("BASIC", "POINT2", 220, "BOULDER_FIELD", 2100),
                                          ("LITTLE_MOUNTAIN", "Z", 150, "BASIC", 2150), ("VALLEY", "X", 260, "ROCK_FIELD", 2200),
                                          ("FRACTAL_PLATEAU", "X", 170, "BASIC", 2250)]),
    "red2": dict(series="red", act=2, version=1, name="The Tailings", biome="DESERT", colours=[(182, 152, 108), (128, 98, 72), (96, 112, 108)],
                 layout="field", sectors=[("FRACTAL_PLATEAU", "ZX", 260, "ROCK_FIELD", 2300), ("LITTLE_MOUNTAIN", "X", 160, "BOULDER_FIELD", 2350),
                                          ("DROP_PLATEAU", "X", 300, "BASIC", 2400), ("BASIC", "POINT2", 180, "BOULDER_FIELD", 2450)]),
    "red3": dict(series="red", act=3, version=1, name="The Basin", biome="SYRTIS", colours=[(146, 78, 52), (92, 56, 46), (82, 90, 104)],
                 layout="lane", sectors=[("CENTER_LAKE", "X", 200, "ROCK_FIELD", 2500), ("FRACTAL_LAND", "XZ", 220, "BOULDER_FIELD", 2550),
                                         ("MOUNTAIN_RANGE", "POINT2", 260, "BASIC", 2600), ("VALLEY", "Z", 320, "ROCK_FIELD", 2650)]),
    "red4": dict(series="red", act=4, version=1, name="The Kiln", biome="BRIMSTONE", colours=[(134, 62, 44), (78, 44, 40), (88, 82, 88)],
                 layout="bricks", sectors=[("BASIC", "POINT2", 240, "BASIC", 2700), ("LITTLE_MOUNTAIN", "X", 200, "BOULDER_FIELD", 2750),
                                           ("VALLEY", "Z", 150, "ROCK_FIELD", 2800), ("FRACTAL_PLATEAU", "Z", 280, "BASIC", 2850)]),
    "red5": dict(series="red", act=5, version=1, name="The Pit", biome="MOONLIGHT", colours=[(126, 58, 34), (70, 64, 66), (60, 74, 98)],
                 layout="tower", sectors=[("MOUNTAIN_RANGE", "Z", 200, "BOULDER_FIELD", 2900), ("DROP_PLATEAU", "POINT2", 300, "BASIC", 2950),
                                          ("FRACTAL_LAND", "X", 240, "ROCK_FIELD", 3000), ("LITTLE_MOUNTAIN", "X", 150, "BASIC", 3050)]),
    "quiet1": dict(series="quiet", act=1, version=1, name="The Ford", biome="WINDINGRIVER", colours=[(84, 108, 52), (108, 100, 76), (66, 108, 132)],
                   layout="tower", sectors=[("CENTER_LAKE", "X", 220, "BASIC", 3100), ("BASIC", "Z", 280, "ROCK_FIELD", 3150),
                                            ("VALLEY", "X", 190, "BASIC", 3200), ("FRACTAL_LAND", "ZX", 170, "BOULDER_FIELD", 3250)]),
    "quiet2": dict(series="quiet", act=2, version=1, name="The Orchard", biome="EARLYAUTUMN", colours=[(118, 116, 56), (118, 98, 68), (72, 104, 118)],
                   layout="lane", sectors=[("LITTLE_MOUNTAIN", "Z", 200, "BASIC", 3300), ("CENTER_LAKE", "ZX", 230, "BOULDER_FIELD", 3350),
                                           ("BASIC", "X", 260, "BASIC", 3400), ("MOUNTAIN_RANGE", "POINT2", 290, "ROCK_FIELD", 3450)]),
    "quiet3": dict(series="quiet", act=3, version=1, name="The Cloister", biome="PRAYER", colours=[(100, 104, 66), (122, 116, 100), (76, 110, 122)],
                   layout="bricks", sectors=[("FRACTAL_PLATEAU", "X", 180, "BASIC", 3500), ("FRACTAL_LAND", "X", 230, "ROCK_FIELD", 3550),
                                             ("LITTLE_MOUNTAIN", "POINT2", 210, "BASIC", 3600), ("VALLEY", "Z", 300, "BOULDER_FIELD", 3650)]),
    "quiet4": dict(series="quiet", act=4, version=1, name="The Quarry", biome="STONES", colours=[(112, 112, 92), (96, 92, 86), (70, 98, 116)],
                   layout="steps", sectors=[("MOUNTAIN_RANGE", "POINT2", 240, "BOULDER_FIELD", 3700), ("VALLEY", "Z", 160, "ROCK_FIELD", 3750),
                                            ("BASIC", "POINT2", 200, "BOULDER_FIELD", 3800), ("DROP_PLATEAU", "X", 250, "ROCK_FIELD", 3850),
                                            ("FRACTAL_LAND", "Z", 130, "BASIC", 3900)]),
    "quiet5": dict(series="quiet", act=5, version=1, name="First Snow", biome="FRITHEN", colours=[(188, 200, 204), (112, 116, 120), (82, 118, 140)],
                   layout="field", sectors=[("FRACTAL_LAND", "X", 260, "BASIC", 3950), ("MOUNTAIN_RANGE", "POINT2", 290, "BASIC", 4000),
                                            ("CENTER_LAKE", "X", 200, "ROCK_FIELD", 4050), ("LITTLE_MOUNTAIN", "XZ", 180, "BOULDER_FIELD", 4100)]),
}

# What the interface calls the land that each of the generator's styles makes.
LANDS = {
    "BASIC": "plains", "VALLEY": "a valley", "CENTER_LAKE": "a lake", "LITTLE_MOUNTAIN": "hills", "MOUNTAIN_RANGE": "mountains",
    "FRACTAL_LAND": "broken land", "FRACTAL_PLATEAU": "high plateaus", "DROP_PLATEAU": "terraces",
}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---- the generator -----------------------------------------------------------------------------

def generate(tools, biome, style, mirror, props, seed, size, spawns):
    """One map from the generator, and where it put mass and hydrocarbon."""
    with tempfile.TemporaryDirectory() as folder:
        done = subprocess.run([tools.java, "-jar", tools.neroxis, "--out-path", folder, "--map-size", str(size), "--spawn-count", str(spawns),
                               "--num-teams", "2", "--terrain-symmetry", mirror, "--biome", biome, "--terrain-style", style,
                               "--prop-style", props, "--resource-style", "BASIC", "--seed", str(seed)], capture_output=True, text=True)
        made = next(Path(folder).glob("*/*.scmap"), None)
        if not made:
            raise NoRoom("the generator made nothing: " + (done.stderr.strip().splitlines() or ["?"])[-1])
        land = scmap.read(made)
        shadows = next(made.parent.glob("env/decals/map_shadows.dds"), None)
        land["shadows"] = shadows and shadows.read_bytes()
        save = made.with_name(made.stem + "_save.lua").read_text(encoding="utf-8")
    land["resources"] = {"Mass": [], "Hydrocarbon": []}
    for marker in re.findall(r"\['(?:Mex|Mass|Hydro)[^\n]*?\] = \{(.*?)\n\s*\}", save, re.S):
        kind = re.search(r"\['type'\] = STRING\( '(\w+)' \)", marker)
        at = re.search(r"\['position'\] = VECTOR3\( ([\d.]+), [\d.-]+, ([\d.]+) \)", marker)
        if kind and at and kind[1] in land["resources"]:
            land["resources"][kind[1]].append((float(at[1]), float(at[2])))
    land["room"] = size  # a file's size is a power of two, and any other map is in the middle of it
    return land


def cut(land, width, height, left, top):
    """Takes a part out of a generated map, which is square."""
    land, size = dict(land), land["size"]
    left, top = (at + (size - land["room"]) // 2 for at in (left, top))
    land["low"], land["high"] = (scmap.pixels(land[name])[top:top + height, left:left + width].astype(float) for name in ("mask_low", "mask_high"))
    land["height"] = land["height"][top:top + height + 1, left:left + width + 1].astype(float)
    land["terrain"] = land["terrain"][top:top + height, left:left + width]
    for name in ("foam", "flatness", "depth_bias"):
        land[name] = land[name][top // 2:(top + height) // 2, left // 2:(left + width) // 2]

    def moved(p):
        return p[0] - left, p[1] - top

    def inside(p, room=0):
        return room <= p[0] < width - room and room <= p[1] < height - room
    land["resources"] = {kind: [moved(p) for p in at if inside(moved(p))] for kind, at in land["resources"].items()}
    land["props"] = [(prop, (*moved((at[0], at[2])), at[1]), turn, scale) for prop, at, turn, scale in land["props"] if inside(moved((at[0], at[2])))]
    land["decals"] = [dict(d, at=(d["at"][0] - left, d["at"][1], d["at"][2] - top)) for d in land["decals"]
                      if not d["textures"][0].startswith("/maps/") and inside(moved((d["at"][0], d["at"][2])))]
    if land["shadows"]:
        land["shadows"] = scmap.cut_dxt5(land["shadows"], left / size, top / size, width / size, height / size)
    land["size"] = (width, height)
    return land


# ---- finding places ----------------------------------------------------------------------------

def slope_of(height):
    """How much the ground rises within each square: what decides where units can walk."""
    corners = np.stack([height[:-1, :-1], height[1:, :-1], height[:-1, 1:], height[1:, 1:]])
    return corners.max(0) - corners.min(0)


def walkable(height, water):
    """Where a group of units five wide can go."""
    return ndimage.minimum_filter((slope_of(height) <= STEEPEST) & (height[:-1, :-1] > water + 0.2), 5)


def disc(radius):
    y, x = np.mgrid[-radius:radius + 1, -radius:radius + 1]
    return x * x + y * y <= radius * radius


def distance(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def area_of(points, size):
    """The part of a sector that's played on, as AreaFor in modules/sim/Places.lua has it."""
    sides = []
    for axis in (0, 1):
        low = min(p[axis] for p in points) - MARGIN
        high = max(p[axis] for p in points) + MARGIN
        short = max(0, LEAST - (high - low)) / 2
        sides.append((max(0, low - short), min(size[axis], high + short)))
    return sides[0][0], sides[1][0], sides[0][1], sides[1][1]


def places_in(size):
    """How many players a sector has room for."""
    return PLAYERS if size[0] * size[1] >= 190000 else GROUP


class NoRoom(Exception):
    pass


class Halves:
    """How the two halves of a sector mirror each other. The players' is the first."""

    def __init__(self, mirror, size):
        self.mirror, self.size = mirror, size
        self.middle = (size[0] / 2, size[1] / 2)

    def across(self, p):
        w, h = self.size
        return {"X": (w - p[0], p[1]), "Z": (p[0], h - p[1]), "XZ": (p[1], p[0]), "ZX": (h - p[1], w - p[0]), "POINT2": (w - p[0], h - p[1])}[self.mirror]

    def ours(self, p):
        w, h = self.size
        return {"X": p[0] < w / 2, "Z": p[1] < h / 2, "XZ": p[0] < p[1], "ZX": p[0] + p[1] < w,
                "POINT2": p[0] < w / 2 if w >= h else p[1] < h / 2}[self.mirror]

    def facing(self, p):
        """How far a place is from the one opposite it."""
        return distance(p, self.across(p))

    def between(self, p):
        other = self.across(p)
        return (p[0] + other[0]) / 2, (p[1] + other[1]) / 2

    def middles(self, p):
        """Points about as far from a place as from the one opposite it, on whole numbers."""
        w, h = self.size
        if self.mirror == "POINT2":
            other, away = self.across(p), self.facing(p)
            dx, dz = (other[0] - p[0]) / away, (other[1] - p[1]) / away
            line = [(w / 2 - dz * t + dx * u, h / 2 + dx * t + dz * u) for t in range(-120, 121, 4) for u in (-12, 0, 12)]
        else:
            line = {"X": [(w / 2, t) for t in range(0, h, 4)], "Z": [(t, h / 2) for t in range(0, w, 4)],
                    "XZ": [(t, t) for t in range(0, w, 4)], "ZX": [(t, w - t) for t in range(0, w, 4)]}[self.mirror]
        return [(int(x), int(z)) for x, z in line if 40 <= x <= w - 40 and 40 <= z <= h - 40]


def around(points, radius, find):
    """The lowest or highest of what's around every point of a field that has every fourth one."""
    return find(points, footprint=disc(radius // 4))


def lay_out(land, mirror, reach, start):
    """Places for both sides, on level ground, with their mass points. The land is changed to fit.

    `reach` is how far the first two bases should be apart, and `start` which of the best places for them to take.
    """
    height, water, size = land["height"], land["water_levels"][0], land["size"]
    halves = Halves(mirror, size)
    across, facing = halves.across, halves.facing
    players = places_in(size)

    # Where a base could be levelled into the ground without tearing a cliff into it, looked up on every fourth point.
    if "rough" not in land:
        coarse = height[::4, ::4]
        land["rough"] = around(coarse, AROUND, ndimage.maximum_filter) - around(coarse, AROUND, ndimage.minimum_filter)
        land["dry"] = around(coarse, BASE + 2, ndimage.minimum_filter) > water
        land["calm"] = around(coarse, 24, ndimage.maximum_filter) - around(coarse, 24, ndimage.minimum_filter)
    rough, dry, calm = land["rough"], land["dry"], land["calm"]
    fits = [(x, z) for z in range(FROM_EDGE, size[1] - FROM_EDGE + 1, 4) for x in range(FROM_EDGE, size[0] - FROM_EDGE + 1, 4)
            if halves.ours((x, z)) and facing((x, z)) >= OPPOSED and rough[z // 4, x // 4] < 10 and dry[z // 4, x // 4]]
    if len(fits) < 7 * players:
        raise NoRoom("too little level ground")

    def uneven(p):
        return rough[p[1] // 4, p[0] // 4]

    def spread(points):
        x0, z0, x1, z1 = area_of([*points, *map(across, points)], size)
        return (x1 - x0) * (z1 - z0)

    places = []
    for _ in range(players // GROUP):
        def fair(p, others):
            return all(distance(p, q) >= APART and distance(p, across(q)) >= OPPOSED for q in others)
        free = [p for p in fits if fair(p, places)]
        first = [p for p in free if (-90 if places else -28) <= facing(p) - reach <= (120 if places else 28)]
        if not first:
            raise NoRoom("nowhere to begin")
        # The first of a group: opposite its opponent at the right distance, level, and far from the other group.
        first.sort(key=lambda p: abs(facing(p) - reach) / 10 + uneven(p) - sum(min(distance(p, q), 260) for q in places[:1]) / 12
                   + distance(halves.between(p), halves.middle) / (1e9 if places else 40))
        spaced = []
        for p in first:
            if len(spaced) <= start and all(distance(p, q) >= 28 for q in spaced):
                spaced.append(p)
        group = [spaced[-1] if places else spaced[min(start, len(spaced) - 1)]]
        while len(group) < GROUP:
            near = [p for p in free if fair(p, group) and facing(p) <= max(380, 0.75 * max(size))]
            if not near:
                raise NoRoom("no room for a whole group")
            group.append(min(near, key=lambda p: spread([*group, p]) + 60 * uneven(p) + 25 * min(distance(p, q) for q in group)))
        places += group
    opposite = [across(p) for p in places]

    zones = []
    for first in range(0, players, GROUP):
        between = [halves.between(p) for p in places[first:first + 2]]
        beside = tuple(sum(p[axis] for p in between) / 2 for axis in (0, 1))
        spots = [s for s in halves.middles(places[first]) if calm[s[1] // 4, s[0] // 4] < 9 and dry[s[1] // 4, s[0] // 4]
                 and (mirror == "POINT2" or all(distance(s, z) > 60 for z in zones)) and all(distance(s, q) > APART / 2 + 18 for q in places + opposite)]
        if not spots:
            raise NoRoom("no middle to fight over")
        zones.append(min(spots, key=lambda s: distance(s, beside)))
        if distance(zones[-1], beside) > 80:
            raise NoRoom("the middle is too far away")

    # Level ground.
    z, x = np.mgrid[0:size[1] + 1, 0:size[0] + 1]
    height = height.copy()

    def level(points, inner, outer):
        away = [np.hypot(x - p[0], z - p[1]) for p in points]
        grounds = [max(float(np.mean(height[a < inner])), water + 2) for a in away]
        share = [smooth(outer, inner, a) for a in away]
        # Between two of them, the ground goes from the height of one to that of the other.
        pull = [s / np.maximum(a - inner, 0.01) ** 2 for s, a in zip(share, away)]
        ground = sum(g * p for g, p in zip(grounds, pull)) / np.maximum(np.sum(pull, 0), 1e-9)
        blend = np.max(share, 0)
        height[:] = height * (1 - blend) + ground * blend
    level(places + opposite, BASE, BASE_EDGE)
    level(zones, 18, 26)

    # Mass points further out: two for every base, on the way to the enemy, and the generator's own.
    walk = walkable(height, water)
    calm = ndimage.maximum_filter(height, 7) - ndimage.minimum_filter(height, 7)
    region = ndimage.label(walk)[0]
    home = region[places[0][1], places[0][0]]
    bases = places + opposite

    def good(p, taken):
        px, pz = int(p[0]), int(p[1])
        return (28 < px < size[0] - 28 and 28 < pz < size[1] - 28 and calm[pz, px] < 0.8 and height[pz, px] > water + 0.8 and region[pz, px] == home
                and all(distance(p, q) >= 38 for q in bases) and all(distance(p, q) >= 10 for q in taken) and all(distance(p, q) >= 8 for q in zones))
    further = []
    for p, q in zip(places, opposite):
        ahead = ((q[0] - p[0]) / facing(p), (q[1] - p[1]) / facing(p))
        found = [c for c in ((cx, cz) for cz in range(int(p[1]) - 84, int(p[1]) + 85, 4) for cx in range(int(p[0]) - 84, int(p[0]) + 85, 4))
                 if 42 <= distance(p, c) <= 84 and halves.ours(c) and facing(c) >= 10]
        for _ in range(2):
            spots = [c for c in found if good(c, further) and good(across(c), further) and all(distance(c, f) >= 18 for f in further)]
            if not spots:
                raise NoRoom("no mass points on the way")
            best = min(spots, key=lambda c: distance(p, c) - 0.8 * ((c[0] - p[0]) * ahead[0] + (c[1] - p[1]) * ahead[1]))
            further += [best, across(best)]
    most = FURTHER * players // PLAYERS
    for p in sorted(land["resources"]["Mass"], key=lambda p: min(distance(p, q) for q in bases)):
        if len(further) < most and halves.ours(p) and facing(p) > 20 and all(good(q, further) and distance(q, f) >= 20 for q in (p, across(p)) for f in further):
            further += [p, across(p)]
    wells = []
    for p in sorted(land["resources"]["Hydrocarbon"]):
        if halves.ours(p) and facing(p) > 24 and all(good(q, wells) and distance(q, f) >= 18 for q in (p, across(p)) for f in further + wells):
            wells += [p, across(p)]
    level(further, 3, 6)
    if wells:
        level(wells, 7, 10)

    # Where waves can come from: spread over the ground that can be walked, away from every base.
    walk = walkable(height, water)
    region = ndimage.label(walk)[0]
    home = region[places[0][1], places[0][0]]
    open_ground = [(px, pz) for pz in range(24, size[1] - 23, 8) for px in range(24, size[0] - 23, 8)
                   if region[pz, px] == home and all(distance((px, pz), q) > 46 for q in bases)]
    flanks = []
    while open_ground and len(flanks) < 16:
        flanks.append(max(open_ground, key=lambda p: min([distance(p, q) for q in flanks + zones], default=0)))
        if len(flanks) > 4 and min(distance(flanks[-1], q) for q in flanks[:-1]) < 24:
            flanks.pop()
            break

    # Whoever plays has to be able to walk to all of it without leaving the area.
    for first in range(0, players, GROUP):
        order = [(first + i) % players for i in range(players)]
        for count in range(1, players + 1):
            used = [places[i] for i in order[:count]] + [opposite[i] for i in order[:count]]
            x0, z0, x1, z1 = (int(v) for v in area_of(used, size))
            inside = np.zeros_like(walk)
            inside[z0 + 4:z1 - 4, x0 + 4:x1 - 4] = walk[z0 + 4:z1 - 4, x0 + 4:x1 - 4]
            reachable = ndimage.label(inside)[0]
            wanted = {reachable[p[1], p[0]] for p in [*used, zones[first // GROUP]]}
            if 0 in wanted or len(wanted) != 1:
                raise NoRoom(f"{count} players can't reach each other")
    land["height"] = height
    return dict(P=places, E=opposite, Zone=zones, F=flanks, X=further, Y=wells)


# ---- one map out of several --------------------------------------------------------------------

def rects_of(key):
    return LAYOUTS[MAPS_OF[key]["layout"]]


def join(lands, rects, name, finer=1):
    """One field of all sectors as one array. `finer` is how many units of ground one value of it is for."""
    joined = np.zeros((SIZE // finer, SIZE // finer, *lands[0][name].shape[2:]), lands[0][name].dtype)
    for land, (left, top, width, height) in zip(lands, rects):
        joined[top // finer:(top + height) // finer, left // finer:(left + width) // finer] = land[name][:height // finer, :width // finer]
    return joined


def seams(lands, rects, name, reach):
    """Makes sectors meet at their borders: each gives way by half of the difference, less and less further in."""
    fade = smooth(reach, 0, np.arange(reach + 1.0))
    for turn in (True, False):  # beside each other, then above each other
        for a, one in zip(lands, rects):
            for b, two in zip(lands, rects):
                across, along = (0, 1) if turn else (1, 0)
                start, end = max(one[along], two[along]), min(one[along] + one[along + 2], two[along] + two[along + 2])
                if one[across] + one[across + 2] != two[across] or start >= end:
                    continue
                before, after = ((land[name].swapaxes(0, 1) if turn else land[name]) for land in (a, b))
                extra = 1 if name == "height" else 0
                here, there = slice(start - one[along], end - one[along] + extra), slice(start - two[along], end - two[along] + extra)
                middle = (before[-1, here] + after[0, there]) / 2
                gap_a, gap_b = middle - before[-1, here], middle - after[0, there]
                for d in range(reach + 1):
                    before[-1 - d, here] += gap_a * fade[d]
                    after[d, there] += gap_b * fade[d]


def assemble(key, lands, found):
    rects = rects_of(key)
    for land in lands:
        if land["water_levels"] != lands[0]["water_levels"] or land["albedo"] != lands[0]["albedo"]:
            sys.exit("The sectors of a map don't have the same look")
    seams(lands, rects, "height", 26)
    for name in ("low", "high"):
        seams(lands, rects, name, 12)
    whole = dict(lands[0], size=SIZE)
    height = np.zeros((SIZE + 1, SIZE + 1))
    for land, (left, top, across, down) in zip(lands, rects):
        height[top:top + down + 1, left:left + across + 1] = land["height"]
    whole["height"] = height
    water, _, abyss = whole["water_levels"]

    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1))[:SIZE, :SIZE] / 2
    dz = (np.roll(height, -1, 0) - np.roll(height, 1, 0))[:SIZE, :SIZE] / 2
    length = np.sqrt(dx * dx + dz * dz + 1)
    half = SIZE // 2
    whole["normal"] = scmap.dds(SIZE, SIZE, scmap.dxt5(0, 127.5 - 127.5 * dz / length, 0, 127.5 - 127.5 * dx / length), b"DXT5")
    depth = water - height[:SIZE:2, :SIZE:2]
    shore = np.where(depth > 0, smooth(2.2, 0, depth), 1) * 255
    whole["water_map"] = scmap.dds(half, half, scmap.dxt5(255, np.clip(depth / (water - abyss), 0, 1) * 255, shore, 0), b"DXT5")
    for name, target in (("low", "mask_low"), ("high", "mask_high")):
        mask = join(lands, rects, name)
        mask = mask.reshape(half, 2, half, 2, 4).mean((1, 3))  # half as fine, a quarter of the size
        whole[target] = scmap.dds(half, half, np.rint(np.clip(mask, 0, 255)).astype(np.uint8).tobytes())
    for name in ("foam", "flatness", "depth_bias"):
        whole[name] = join(lands, rects, name, 2)
    whole["terrain"] = join(lands, rects, "terrain")

    whole["decals"], whole["props"], textures = [], [], {}
    for index, (land, (left, top, across, down)) in enumerate(zip(lands, rects)):
        taken = [(p, BASE - 2) for p in found[index]["P"] + found[index]["E"]] + [(p, 14) for p in found[index]["Zone"]]
        taken += [(p, 5) for p in found[index]["X"]] + [(p, 8) for p in found[index]["Y"]]
        whole["decals"] += [dict(d, at=(d["at"][0] + left, d["at"][1], d["at"][2] + top)) for d in land["decals"]]
        if land["shadows"]:  # made for this land, so it comes along
            file = f"env/decals/sector{index + 1}_shadows.dds"
            textures[file] = land["shadows"]
            whole["decals"].append(dict(kind=4, textures=[f"/maps/{folder_of(key)}/{file}", ""], scale=(float(across), 512.0, float(down)),
                                        at=(float(left), 0.0, float(top)), turn=(0.0, 0.0, 0.0), cut=(1000.0, 0.0), army=-1))
        for prop, (x, z, _), turn, scale in land["props"]:
            if all(distance((x, z), p) > room for p, room in taken):
                x, z = x + left, z + top
                whole["props"].append((prop, (x, float(height[int(z), int(x)]), z), turn, scale))

    steep = smooth(0.4, 1.0, slope_of(height)[::4, ::4])[..., None]
    wet = (height[:SIZE:4, :SIZE:4] < water)[..., None]
    ground, cliff, sea = (np.array(c, float) for c in MAPS_OF[key]["colours"])
    shade = np.clip(0.95 - 0.35 * (dx + dz)[::4, ::4], 0.5, 1.4)[..., None]
    picture = np.clip(np.where(wet, sea, (ground * (1 - steep) + cliff * steep) * shade), 0, 255)
    whole["preview"] = scmap.dds(256, 256, np.concatenate([picture[..., ::-1], np.full((256, 256, 1), 255)], -1).astype(np.uint8).tobytes())
    return whole, textures


# ---- settlements -------------------------------------------------------------------------------

def places_of(here, rect, group, count, players):
    """Where this many players and their opponents are in a sector, from the first or the second group's places on."""
    order = [(group * GROUP + i) % players + 1 for i in range(count)]
    return [(here[f"{kind}{i}"][0] - rect[0], here[f"{kind}{i}"][1] - rect[1]) for i in order for kind in "PE"]


def settle(whole, named, rects):
    """Finds two places for a settlement near each group's bases, which can be walked to, and clears them.

    They're inside what's played on with any number of players. More players don't always make that bigger.
    """
    height, water = whole["height"], whole["water_levels"][0]
    region = ndimage.label(walkable(height, water))[0]
    reach = SETTLEMENT * 2 + 1
    rough = ndimage.maximum_filter(height, reach) - ndimage.minimum_filter(height, reach)
    dry = ndimage.minimum_filter(height, reach) > water + 0.3
    for index, rect in enumerate(rects):
        left, top, size = rect[0], rect[1], rect[2:]
        players = places_in(size)
        here = {n[3:]: p for n, p in named.items() if n.startswith(f"S{index + 1}_")}
        bases = [here[f"{kind}{i}"] for kind in "PE" for i in range(1, players + 1)]
        others = [p for n, p in here.items() if re.match(r"[XY]\d", n)]
        chosen = []
        for group in range(players // GROUP):
            first = group * GROUP + 1
            home, enemy, zone = here[f"P{first}"], here[f"E{first}"], here[f"Zone{group + 1}"]
            areas = [area_of(places_of(here, rect, group, count, players), size) for count in range(1, players + 1)]
            (x0, z0), (x1, z1) = (max(area[i] for area in areas) for i in (0, 1)), (min(area[i] for area in areas) for i in (2, 3))
            ground = region[int(home[1]), int(home[0])]
            found = [(x, z) for z in range(int(top + z0) + 20, int(top + z1) - 19, 3) for x in range(int(left + x0) + 20, int(left + x1) - 19, 3)
                     if region[z, x] == ground and dry[z, x]]
            for _ in range(2):
                # Far from every base, from the middle and from each other. Closer, rather than none at all.
                for room, apart in ((56, 40), (50, 40), (44, 40), (38, 32), (32, 28)):
                    spots = [p for p in found if all(distance(p, q) >= room for q in bases) and distance(p, zone) >= room - 20
                             and all(distance(p, q) >= apart for q in chosen)]
                    if spots:
                        break
                else:
                    raise NoRoom(f"no place for a settlement in sector {index + 1}")
                chosen.append(min(spots, key=lambda p: rough[p[1], p[0]] + sum(distance(p, q) < SETTLEMENT for q in others)
                                  + abs(distance(p, home) - distance(p, enemy)) / 40))
        for i, p in enumerate(chosen, 1):
            named[f"S{index + 1}_C{i}"] = (p[0] + 0.5, p[1] + 0.5)
    spots = [p for n, p in named.items() if re.match(r"S\d_C", n)]
    whole["props"] = [prop for prop in whole["props"] if all(distance((prop[1][0], prop[1][2]), p) > SETTLEMENT for p in spots)]


# ---- the Lua files -----------------------------------------------------------------------------

def file_of(key):
    return f"requiem_{key}"


def folder_of(key):
    return f"{file_of(key)}.v{MAPS_OF[key]['version']:04}"


def markers(key, found):
    """Everything with a position, by name, in the map's coordinates."""
    named = {}
    for index, (here, (left, top, _, _)) in enumerate(zip(found, rects_of(key))):

        def put(name, p):
            named[f"S{index + 1}_{name}"] = (int(p[0]) + left + 0.5, int(p[1]) + top + 0.5)
        for kind in ("P", "E"):
            for i, p in enumerate(here[kind], 1):
                put(f"{kind}{i}", p)
                for k, (dx, dz) in enumerate(BASE_MASS, 1):
                    put(f"{kind}{i}_M{k}", (p[0] + dx, p[1] + dz))
                put(f"{kind}{i}_H", (p[0] + BASE_HYDRO[0], p[1] + BASE_HYDRO[1]))
        for kind in ("Zone", "F", "X", "Y"):
            for i, p in enumerate(here[kind], 1):
                put(f"{kind}{i}", p)
    for i in range(PLAYERS):  # the first sector always has room for everyone
        named[f"ARMY_{i + 1}"] = named[f"S1_P{i + 1}"]
    return named


def save_file(named, height):
    lines = ["-- Made by dev/maps.py.", "Scenario = {", "    next_area_id = '1',", "    Props = {},", "    Areas = {},", "    MasterChain = {",
             "        ['_MASTERCHAIN_'] = {", "            Markers = {"]
    for name, (x, z) in named.items():
        lines.append(f"                ['{name}'] = {{ ['type'] = STRING('Blank Marker'), ['prop'] = STRING('/env/common/props/markers/M_Blank_prop.bp'), "
                     f"['color'] = STRING('ff808080'), ['orientation'] = VECTOR3(0, 0, 0), ['position'] = VECTOR3({x:g}, {height[int(z), int(x)]:.3f}, {z:g}) }},")
    lines += ["            },", "        },", "    },", "    Chains = {},", "    next_queue_id = '1',", "    Orders = {},", "    next_platoon_id = '1',",
              "    Platoons = { next_platoon_builder_id = '0', Builders = {} },", "    next_army_id = '1',", "    next_group_id = '1',",
              "    next_unit_id = '1',", "    Armies = {"]
    for i in range(PLAYERS):
        lines += [f"        ['ARMY_{i + 1}'] = {{", "            personality = '', plans = '', color = 0, faction = 0,",
                  "            Economy = { mass = 0, energy = 0 }, Alliances = {},",
                  "            ['Units'] = GROUP { orders = '', platoon = '', Units = { ['INITIAL'] = GROUP { orders = '', platoon = '', Units = {} } } },",
                  "            PlatoonBuilders = { next_platoon_builder_id = '0', Builders = {} },", "        },"]
    return "\n".join(lines + ["    },", "}", ""])


def ground_of(size, mirror, reach, style):
    """What a sector is to fight over, in a few words for the players."""
    if reach >= 260:
        shape = "A long march"
    elif mirror in ("XZ", "ZX"):
        shape = "Corner to corner"
    elif places_in(size) < PLAYERS or reach <= 160:
        shape = "Close quarters"
    elif min(size) >= 512:
        shape = "Open country"
    else:
        shape = "A narrow front"
    return f"{shape}, {LANDS[style]}"


def sectors_text(key):
    lines = []
    for (x, z, width, height), (style, mirror, reach, _, _) in zip(rects_of(key), MAPS_OF[key]["sectors"]):
        lines.append(f"            {{ x = {x}, z = {z}, width = {width}, height = {height}, places = {places_in((width, height))}, "
                     f"ground = '{ground_of((width, height), mirror, reach, style)}' }},")
    return "\n".join(lines)


def scenario_file(key):
    armies = ", ".join(f"'ARMY_{i + 1}'" for i in range(PLAYERS))
    enemies = " ".join(f"REQUIEM_{i + 1}" for i in range(PLAYERS))
    this, name, folder = MAPS_OF[key], file_of(key), folder_of(key)
    act, series = this["act"], SERIES[this["series"]]
    return f"""-- Made by dev/maps.py.
version = 3
ScenarioInfo = {{
    name = "Requiem act {act}: {this['name']} ({series})",
    description = "Act {act} of {series}, one of the series of maps of the Requiem mod, for one to eight players and bots against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = {this['version']},
    size = {{{SIZE}, {SIZE}}},
    map = '/maps/{folder}/{name}.scmap',
    save = '/maps/{folder}/{name}_save.lua',
    script = '/maps/{folder}/{name}_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua): which of data/maps.lua's this is, and its
    -- sectors (modules/sim/Places.lua).
    requiem = {{
        act = {act},
        map = '{key}',
        sectors = {{
{sectors_text(key)}
        }},
    }},
    Configurations = {{
        ['standard'] = {{
            teams = {{
                {{ name = 'FFA', armies = {{{armies}}} }},
            }},
            customprops = {{
                -- The opponents (modules/sim/Enemies.lua).
                ['ExtraArmies'] = STRING('{enemies}'),
            }},
        }},
    }},
}}
"""


SCRIPT = """-- Made by dev/maps.py.
local ScenarioUtils = import('/lua/sim/ScenarioUtilities.lua')

function OnPopulate()
    ScenarioUtils.InitializeArmies()
end

function OnStart(self)
    for _, mod in __active_mods do
        if mod.name == 'Requiem' then
            return
        end
    end
    ForkThread(function()
        WaitSeconds(5)
        PrintText('This map needs the Requiem mod. Leave, and turn it on in the Mods Manager.', 24, 'ffffcc33', 30, 'center')
    end)
end
"""


# ---- all of it ---------------------------------------------------------------------------------

def try_seed(tools, biome, style, mirror, props, seed, reach, size, players, wanted, cuts):
    """A sector from one of the generator's maps, with its places: any way that they fit. Or why not."""
    try:
        whole = generate(tools, biome, style, mirror, props, seed, size, 2 * players if size >= 512 else 6)
    except NoRoom as problem:
        return problem
    for left, top in cuts:
        land = cut(whole, *wanted, left, top)
        for change in (0, 30, -30):
            for start in range(6):
                try:
                    return land, lay_out(land, mirror, reach + change, start)
                except NoRoom as reason:
                    problem = reason
    return problem


def make(tools, key):
    this = MAPS_OF[key]
    lands, found = [], []
    for (_, _, width, height), (style, mirror, reach, props, seed) in zip(rects_of(key), this["sectors"]):
        size, players = max(width, height), places_in((width, height))
        # Where to cut it out so that its halves stay alike: along the line they mirror at, anywhere will do.
        middle = ((size - width) // 2, (size - height) // 2)
        cuts = [middle]
        if mirror in ("X", "Z") and middle[mirror == "X"]:
            cuts += [(middle[0], middle[1] * i) if mirror == "X" else (middle[0] * i, middle[1]) for i in (0, 2)]
        for attempt in range(48):
            sector = try_seed(tools, this["biome"], style, mirror, props, seed + attempt, reach, size, players, (width, height), cuts)
            if isinstance(sector, tuple):
                lands.append(sector[0])
                found.append(sector[1])
                print(f"{key}, sector {len(lands)}: {style.lower()} {seed + attempt}, {len(found[-1]['X'])} mass points further out", flush=True)
                break
            print(f"  {style.lower()} {seed + attempt}: {sector}", flush=True)
        else:
            sys.exit(f"{key}: none of 48 maps of {style} had room for {players} players")
    whole, textures = assemble(key, lands, found)
    named, name = markers(key, found), file_of(key)
    settle(whole, named, rects_of(key))
    folder = MAPS / folder_of(key)
    files = {f"{name}.scmap": scmap.write(whole), f"{name}_save.lua": save_file(named, whole["height"]).encode(),
             f"{name}_scenario.lua": scenario_file(key).encode(), f"{name}_script.lua": SCRIPT.encode(), **textures}
    for file, content in files.items():
        (folder / file).parent.mkdir(parents=True, exist_ok=True)
        (folder / file).write_bytes(content)
    print(f"{folder.name}: {sum(map(len, files.values())) / 1e6:.1f} MB, {len(whole['props'])} props, {len(whole['decals'])} decals")


def check(key):
    """What the mod needs of a map, looked up in the files that are there. Returns what's wrong."""
    name, folder = file_of(key), MAPS / folder_of(key)
    if (folder / f"{name}_scenario.lua").read_text(encoding="utf-8") != scenario_file(key):
        return ["its scenario file isn't what this would write. Run it with --texts"]
    land = scmap.read(folder / f"{name}.scmap")
    height, water = land["height"], land["water_levels"][0]
    save = (folder / f"{name}_save.lua").read_text(encoding="utf-8")
    named = {n: (float(x), float(z)) for n, x, z in re.findall(r"\['(\w+)'\] = \{ \['type'\].*?VECTOR3\(([\d.]+), [\d.]+, ([\d.]+)\) \}", save)}
    walk = walkable(height, water)
    problems = []
    for index, rect in enumerate(rects_of(key)):
        left, top, size = rect[0], rect[1], rect[2:]
        players = places_in(size)
        here = {n[3:]: p for n, p in named.items() if n.startswith(f"S{index + 1}_")}
        wanted = {f"{kind}{i}{part}" for kind in "PE" for i in range(1, players + 1) for part in ("", "_H", *(f"_M{k}" for k in range(1, 7)))}
        groups = players // GROUP
        wanted |= {"F1", "F2", *(f"Zone{i + 1}" for i in range(groups)), *(f"C{i + 1}" for i in range(2 * groups))}
        if wanted - set(here):
            problems.append(f"sector {index + 1} has no {sorted(wanted - set(here))}")
            continue
        for place, (x, z) in here.items():
            if not (left < x < left + size[0] and top < z < top + size[1]):
                problems.append(f"S{index + 1}_{place} isn't in its sector")
            if re.search(r"_M|_H|^X|^Y", place):
                reach = 4 if re.search(r"_H|^Y", place) else 2
                patch = height[int(z) - reach:int(z) + reach + 2, int(x) - reach:int(x) + reach + 2]
                if patch.max() - patch.min() > 1 or patch.min() < water + 0.3:
                    problems.append(f"the ground at S{index + 1}_{place} is too rough to build on")
        for group in range(groups):
            for count in range(1, players + 1):
                used = places_of(here, rect, group, count, players)
                x0, z0, x1, z1 = (int(v) for v in area_of(used, size))
                for i in (2 * group + 1, 2 * group + 2):
                    x, z = here[f"C{i}"][0] - left, here[f"C{i}"][1] - top
                    if not (x0 + SETTLEMENT < x < x1 - SETTLEMENT and z0 + SETTLEMENT < z < z1 - SETTLEMENT):
                        problems.append(f"S{index + 1}_C{i} is outside of what {count} players see")
                view = walk[top + z0 + 4:top + z1 - 4, left + x0 + 4:left + x1 - 4]
                reachable = ndimage.label(view)[0]
                zone = here[f"Zone{group + 1}"]
                if len({reachable[int(z) - z0 - 4, int(x) - x0 - 4] for x, z in [*used, (zone[0] - left, zone[1] - top)]} | {0}) != 2:
                    problems.append(f"sector {index + 1}: {count} players from place {group * GROUP + 1} can't reach each other")
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--neroxis", help="the generator's .jar, version 1.23.0")
    parser.add_argument("--java", default="java", help="Java 25 or newer, which the generator needs")
    parser.add_argument("--map", choices=MAPS_OF, help="only this one")
    parser.add_argument("--texts", action="store_true", help="write only the scenario files, with the names and descriptions")
    parser.add_argument("--check", action="store_true", help="write nothing, and fail if a map isn't what the mod needs")
    tools = parser.parse_args()
    if not tools.check and not tools.texts and not tools.neroxis:
        parser.error("name the generator with --neroxis, or use --texts or --check")
    problems = []
    for key in MAPS_OF if tools.map is None else [tools.map]:
        if tools.texts:
            (MAPS / folder_of(key) / f"{file_of(key)}_scenario.lua").write_text(scenario_file(key), encoding="utf-8", newline="\n")
        elif not tools.check:
            make(tools, key)
        found = check(key)
        problems += [f"{key}: {problem}" for problem in found]
        print(f"{key}: {'all well' if not found else f'{len(found)} problems'}")
    if problems:
        sys.exit("\n".join(problems[:20]))


if __name__ == "__main__":
    main()
