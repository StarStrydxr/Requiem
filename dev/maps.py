#!/usr/bin/env python3
"""Makes the maps of the acts, out of maps from the Neroxis Map Generator.

    pip install numpy scipy
    python dev/maps.py --neroxis NeroxisGen_1.23.0.jar --java <java 25>    # makes all of them again
    python dev/maps.py --neroxis ... --act 2                               # only this one
    python dev/maps.py --check                                             # checks the ones that are there

The generator is FAF's own: https://github.com/FAForever/Neroxis-Map-Generator (MIT). It shapes and
paints the land. An act's map is 1024 by 1024 and has four sectors, each a generated map of 512 by
512 with its two halves alike. This joins the four, finds places for eight players on one half and
eight opponents opposite them, and puts mass points where they can be built on.

A sector is played on as much of it as the group needs (modules/sim/Places.lua). Places 1 to 4 are
near each other, and so are 5 to 8, somewhere else in the sector: a small group that comes back to a
sector later in a long act fights over other ground. Markers in the save file say where all is:

    S1_P1 .. S1_P8        where players gate in, in the first sector
    S1_E1 .. S1_E8        where opponents have their bases, each opposite the player of its number
    S1_Zone1, S1_Zone2    what's fought over in the middle, for places 1 to 4 and for 5 to 8
    S1_F1 ..              places on the way that waves can come from
    S1_P1_M1 .. M6, H     the mass points and the hydrocarbon deposit of a base. E1 has them too
    S1_X1 ..              mass points further out
    S1_Y1 ..              hydrocarbon deposits further out

They aren't the game's own kind of marker for deposits: the mod makes the deposits when a sector is
entered, only for those who play, so that none show where nobody can build.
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
SIZE, SECTOR = 1024, 512
PLAYERS, GROUP = 8, 4
STEEPEST = 0.75  # what land units can still climb, in height per unit of ground

# As in modules/sim/Places.lua.
MARGIN, LEAST = 88, 224

BASE = 30  # a base's room is level this far out, and its edge goes over into the land up to BASE_EDGE
BASE_EDGE = 68  # far enough that it's no step: shots don't get over one, and a fight at it never ends
AROUND = 44  # how far out a place has to be about level already
APART = 72  # between two bases
FURTHER = 64  # as many mass points as this lie outside the bases of a sector

# Around a base's middle. The first six mass points are for the mod's own extractors.
BASE_MASS = [(0, -13), (0, 13), (-13, 0), (13, 0), (-14, -14), (14, 14)]
BASE_HYDRO = (-21, 12)

# For each act: its look (a biome of the generator's), the colours of its preview (ground, cliff,
# water), and its sectors: the generator's terrain style, which way its halves mirror ("X": left and
# right, "Z": top and bottom), its props, and where to start looking for a seed.
ACTS = {
    1: dict(name="The Verge", biome="WONDER", colours=[(92, 112, 58), (112, 104, 84), (64, 104, 124)],
            sectors=[("BASIC", "X", "BASIC", 100), ("VALLEY", "Z", "ROCK_FIELD", 203),
                     ("CENTER_LAKE", "X", "BASIC", 300), ("LITTLE_MOUNTAIN", "Z", "BOULDER_FIELD", 401)]),
    2: dict(name="The Shelf", biome="DESERT", colours=[(176, 146, 96), (124, 96, 66), (84, 118, 122)],
            sectors=[("CENTER_LAKE", "Z", "BOULDER_FIELD", 100), ("MOUNTAIN_RANGE", "X", "BASIC", 200),
                     ("BASIC", "Z", "ROCK_FIELD", 300), ("FRACTAL_LAND", "X", "BOULDER_FIELD", 400)]),
    3: dict(name="The Furnace", biome="MOONLIGHT", colours=[(150, 72, 32), (84, 78, 76), (72, 84, 104)],
            sectors=[("LITTLE_MOUNTAIN", "X", "ROCK_FIELD", 101), ("FRACTAL_LAND", "Z", "BASIC", 202),
                     ("VALLEY", "X", "BOULDER_FIELD", 301), ("CENTER_LAKE", "Z", "ROCK_FIELD", 400)]),
    4: dict(name="The Hollow", biome="CRYSTALLINE", colours=[(72, 62, 62), (44, 40, 42), (56, 70, 84)],
            sectors=[("MOUNTAIN_RANGE", "Z", "ROCK_FIELD", 101), ("BASIC", "X", "BOULDER_FIELD", 200),
                     ("FRACTAL_PLATEAU", "X", "BASIC", 331), ("VALLEY", "Z", "BASIC", 404)]),
    5: dict(name="The Crown", biome="FRITHEN", colours=[(196, 206, 214), (120, 128, 138), (90, 128, 156)],
            sectors=[("CENTER_LAKE", "X", "BASIC", 100), ("LITTLE_MOUNTAIN", "Z", "ROCK_FIELD", 200),
                     ("FRACTAL_LAND", "X", "BASIC", 300), ("MOUNTAIN_RANGE", "Z", "BOULDER_FIELD", 403)]),
}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---- the generator -----------------------------------------------------------------------------

def generate(tools, biome, style, mirror, props, seed):
    """One map from the generator, and where it put mass and hydrocarbon."""
    with tempfile.TemporaryDirectory() as folder:
        done = subprocess.run([tools.java, "-jar", tools.neroxis, "--out-path", folder, "--map-size", str(SECTOR), "--spawn-count", "16",
                               "--num-teams", "2", "--terrain-symmetry", mirror, "--biome", biome, "--terrain-style", style,
                               "--prop-style", props, "--resource-style", "BASIC", "--seed", str(seed)], capture_output=True, text=True)
        made = next(Path(folder).glob("*/*.scmap"), None)
        if not made:
            sys.exit(f"The generator made nothing:\n{done.stdout}\n{done.stderr}")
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


def area_of(points, middle):
    """The part of a sector that's played on, as AreaFor in modules/sim/Places.lua has it."""
    sides = []
    for axis in (0, 1):
        low = min(p[axis] for p in points) - MARGIN
        high = max(p[axis] for p in points) + MARGIN
        short = max(0, LEAST - (high - low)) / 2
        sides.append((max(0, low - short), min(SECTOR, high + short)))
    return sides[0][0], sides[1][0], sides[0][1], sides[1][1]


class NoRoom(Exception):
    pass


def lay_out(land, mirror):
    """Places for both sides, on level ground, with their mass points. Changes the land to fit."""
    height, water = land["height"], land["water_levels"][0]
    across = (lambda p: (SECTOR - p[0], p[1])) if mirror == "X" else (lambda p: (p[0], SECTOR - p[1]))
    towards = 0 if mirror == "X" else 1

    # Where a base could be levelled into the ground without tearing a cliff into it, looked up on every fourth point.
    coarse = height[::4, ::4]

    def around(points, radius, find):
        return find(points, footprint=disc(radius // 4))
    rough = around(coarse, AROUND, ndimage.maximum_filter) - around(coarse, AROUND, ndimage.minimum_filter)
    dry = around(coarse, BASE + 2, ndimage.minimum_filter) > water
    fits = [(x, z) for z in range(48, SECTOR - 47, 4) for x in range(48, SECTOR - 47, 4)
            if (x, z)[towards] <= SECTOR / 2 - 48 and rough[z // 4, x // 4] < 8 and dry[z // 4, x // 4]]
    if len(fits) < 60:
        raise NoRoom("too little level ground")

    def uneven(p):
        return rough[p[1] // 4, p[0] // 4]

    def facing(p):
        return SECTOR - 2 * p[towards]

    def spread(points):
        x0, z0, x1, z1 = area_of([*points, *map(across, points)], None)
        return (x1 - x0) * (z1 - z0)

    places = []
    for _ in range(PLAYERS // GROUP):
        free = [p for p in fits if all(distance(p, q) >= APART for q in places)]
        first = [p for p in free if 156 <= facing(p) <= 210]
        if not first:
            raise NoRoom("nowhere to begin")
        # The first of a group: opposite its opponent at a good distance, level, and far from the other group.
        group = [min(first, key=lambda p: abs(facing(p) - 180) / 10 + uneven(p) - sum(min(distance(p, q), 260) for q in places[:1]) / 12
                     + abs(p[1 - towards] - SECTOR / 2) / (1e9 if places else 40))]
        while len(group) < GROUP:
            near = [p for p in free if all(distance(p, q) >= APART for q in group) and facing(p) <= 380]
            if not near:
                raise NoRoom("no room for a whole group")
            group.append(min(near, key=lambda p: spread([*group, p]) + 60 * uneven(p) + 25 * min(distance(p, q) for q in group)))
        places += group
    opposite = [across(p) for p in places]

    zones = []
    calm = around(coarse, 24, ndimage.maximum_filter) - around(coarse, 24, ndimage.minimum_filter)
    dry = around(coarse, 20, ndimage.minimum_filter) > water
    for group in (places[:GROUP], places[GROUP:]):
        beside = sum(p[1 - towards] for p in group[:2]) / 2
        spots = [((SECTOR // 2, v) if mirror == "X" else (v, SECTOR // 2)) for v in range(40, SECTOR - 39, 4)]
        spots = [s for s in spots if calm[s[1] // 4, s[0] // 4] < 8 and dry[s[1] // 4, s[0] // 4] and all(distance(s, z) > 60 for z in zones)]
        if not spots:
            raise NoRoom("no middle to fight over")
        zones.append(min(spots, key=lambda s: abs(s[1 - towards] - beside)))
        if abs(zones[-1][1 - towards] - beside) > 70:
            raise NoRoom("the middle is too far away")

    # Level ground.
    z, x = np.mgrid[0:SECTOR + 1, 0:SECTOR + 1]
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
        return (28 < px < SECTOR - 28 and 28 < pz < SECTOR - 28 and calm[pz, px] < 0.8 and height[pz, px] > water + 0.8 and region[pz, px] == home
                and all(distance(p, q) >= 38 for q in bases) and all(distance(p, q) >= 10 for q in taken) and all(distance(p, q) >= 8 for q in zones))
    further = []
    for p in places:
        found = [(px, pz) for pz in range(int(p[1]) - 84, int(p[1]) + 85, 4) for px in range(int(p[0]) - 84, int(p[0]) + 85, 4)
                 if 42 <= distance(p, (px, pz)) <= 84 and (px, pz)[towards] <= SECTOR / 2 - 5]
        for _ in range(2):
            spots = [q for q in found if good(q, further) and all(distance(q, f) >= 18 for f in further)]
            if not spots:
                raise NoRoom("no mass points on the way")
            best = min(spots, key=lambda q: distance(p, q) - 0.8 * (q[towards] - p[towards]))
            further += [best, across(best)]
    for p in sorted(land["resources"]["Mass"], key=lambda p: min(distance(p, q) for q in bases)):
        if len(further) < FURTHER and p[towards] < SECTOR / 2 - 10 and all(good(q, further) and distance(q, f) >= 20 for q in (p, across(p)) for f in further):
            further += [p, across(p)]
    wells = []
    for p in sorted(land["resources"]["Hydrocarbon"]):
        if p[towards] < SECTOR / 2 - 12 and all(good(q, wells) and distance(q, f) >= 18 for q in (p, across(p)) for f in further + wells):
            wells += [p, across(p)]
    level(further, 3, 6)
    if wells:
        level(wells, 7, 10)

    # Where waves can come from: spread over the ground that can be walked, away from every base.
    walk = walkable(height, water)
    region = ndimage.label(walk)[0]
    home = region[places[0][1], places[0][0]]
    open_ground = [(px, pz) for pz in range(24, SECTOR - 23, 8) for px in range(24, SECTOR - 23, 8)
                   if region[pz, px] == home and all(distance((px, pz), q) > 46 for q in bases)]
    flanks = []
    while open_ground and len(flanks) < 16:
        flanks.append(max(open_ground, key=lambda p: min([distance(p, q) for q in flanks + zones], default=0)))

    # Whoever plays has to be able to walk to all of it without leaving the area.
    for first in (0, GROUP):
        order = [(first + i) % PLAYERS for i in range(PLAYERS)]
        for count in range(1, PLAYERS + 1):
            used = [places[i] for i in order[:count]] + [opposite[i] for i in order[:count]]
            x0, z0, x1, z1 = (int(v) for v in area_of(used, None))
            inside = np.zeros_like(walk)
            inside[z0 + 4:z1 - 4, x0 + 4:x1 - 4] = walk[z0 + 4:z1 - 4, x0 + 4:x1 - 4]
            reach = ndimage.label(inside)[0]
            wanted = {reach[p[1], p[0]] for p in [*used, zones[first // GROUP]]}
            if 0 in wanted or len(wanted) != 1:
                raise NoRoom(f"{count} players can't reach each other")
    land["height"] = height
    return dict(P=places, E=opposite, Zone=zones, F=flanks, X=further, Y=wells)


# ---- one map out of four -----------------------------------------------------------------------

def corner(index):
    return (index % 2) * SECTOR, (index // 2) * SECTOR


def join(lands, name):
    """One field of the four sectors as one array."""
    size = len(lands[0][name])
    whole = size - size % 2
    joined = np.zeros((2 * whole, 2 * whole, *lands[0][name].shape[2:]), lands[0][name].dtype)
    for index, land in enumerate(lands):
        left, top = (index % 2) * whole, (index // 2) * whole
        joined[top:top + whole, left:left + whole] = land[name][:whole, :whole]
    return joined


def seams(lands, name, reach):
    """Makes sectors meet at their borders: each gives way by half of the difference, less and less further in."""
    fade = smooth(reach, 0, np.arange(reach + 1.0))
    for one, two, turn in ((0, 1, True), (2, 3, True), (0, 2, False), (1, 3, False)):
        a, b = (lands[i][name].swapaxes(0, 1) if turn else lands[i][name] for i in (one, two))
        middle = (a[-1].astype(float) + b[0]) / 2
        gap_a, gap_b = middle - a[-1], middle - b[0]
        for d in range(reach + 1):
            a[-1 - d] = a[-1 - d] + gap_a * fade[d]
            b[d] = b[d] + gap_b * fade[d]


def assemble(act, lands, found):
    for land in lands:
        land["low"], land["high"] = (scmap.pixels(land[name]).astype(float) for name in ("mask_low", "mask_high"))
        land["height"] = land["height"].astype(float)
        if land["water_levels"] != lands[0]["water_levels"] or land["albedo"] != lands[0]["albedo"]:
            sys.exit("The sectors of an act don't have the same look")
    seams(lands, "height", 26)
    for name in ("low", "high"):
        seams(lands, name, 12)
    whole = dict(lands[0], size=SIZE)
    height = np.zeros((SIZE + 1, SIZE + 1))
    for index, land in enumerate(lands):
        left, top = corner(index)
        height[top:top + SECTOR + 1, left:left + SECTOR + 1] = land["height"]
    whole["height"] = height
    water, _, abyss = whole["water_levels"]

    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1))[:SIZE, :SIZE] / 2
    dz = (np.roll(height, -1, 0) - np.roll(height, 1, 0))[:SIZE, :SIZE] / 2
    length = np.sqrt(dx * dx + dz * dz + 1)
    whole["normal"] = scmap.dds(SIZE, SIZE, scmap.dxt5(0, 127.5 - 127.5 * dz / length, 0, 127.5 - 127.5 * dx / length), b"DXT5")
    depth = water - height[:SIZE:2, :SIZE:2]
    shore = np.where(depth > 0, smooth(2.2, 0, depth), 1) * 255
    whole["water_map"] = scmap.dds(SECTOR, SECTOR, scmap.dxt5(255, np.clip(depth / (water - abyss), 0, 1) * 255, shore, 0), b"DXT5")
    for name, target in (("low", "mask_low"), ("high", "mask_high")):
        mask = join(lands, name)
        mask = mask.reshape(SECTOR, 2, SECTOR, 2, 4).mean((1, 3))  # half as fine, a quarter of the size
        whole[target] = scmap.dds(SECTOR, SECTOR, np.rint(np.clip(mask, 0, 255)).astype(np.uint8).tobytes())
    for name in ("foam", "flatness", "depth_bias", "terrain"):
        whole[name] = join(lands, name)

    whole["decals"], whole["props"], textures = [], [], {}
    for index, land in enumerate(lands):
        left, top = corner(index)
        taken = [(p, BASE - 2) for p in found[index]["P"] + found[index]["E"]] + [(p, 14) for p in found[index]["Zone"]]
        taken += [(p, 5) for p in found[index]["X"]] + [(p, 8) for p in found[index]["Y"]]
        for d in land["decals"]:
            names = d["textures"]
            if names[0].startswith("/maps/"):  # one of the two made for this land. Its shadows are worth having
                if "shadows" not in names[0] or not land["shadows"]:
                    continue
                file = f"env/decals/sector{index + 1}_shadows.dds"
                textures[file] = land["shadows"]
                names = [f"/maps/{folder_of(act)}/{file}", ""]
            whole["decals"].append(dict(d, textures=names, at=(d["at"][0] + left, d["at"][1], d["at"][2] + top)))
        for prop, at, turn, scale in land["props"]:
            if all(distance((at[0], at[2]), p) > room for p, room in taken):
                x, z = at[0] + left, at[2] + top
                whole["props"].append((prop, (x, float(height[int(z), int(x)]), z), turn, scale))

    steep = smooth(0.4, 1.0, slope_of(height)[::4, ::4])[..., None]
    wet = (height[:SIZE:4, :SIZE:4] < water)[..., None]
    ground, cliff, sea = (np.array(c, float) for c in ACTS[act]["colours"])
    shade = np.clip(0.95 - 0.35 * (dx + dz)[::4, ::4], 0.5, 1.4)[..., None]
    picture = np.clip(np.where(wet, sea, (ground * (1 - steep) + cliff * steep) * shade), 0, 255)
    whole["preview"] = scmap.dds(256, 256, np.concatenate([picture[..., ::-1], np.full((256, 256, 1), 255)], -1).astype(np.uint8).tobytes())
    return whole, textures


# ---- the Lua files -----------------------------------------------------------------------------

def file_of(act):
    return f"requiem_act{act}"


def folder_of(act):
    return f"{file_of(act)}.v0002"


def markers(found):
    """Everything with a position, by name, in the map's coordinates."""
    named = {}
    for index, here in enumerate(found):
        left, top = corner(index)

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
    for i in range(PLAYERS):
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


def scenario_file(act):
    armies = ", ".join(f"'ARMY_{i + 1}'" for i in range(PLAYERS))
    enemies = " ".join(f"REQUIEM_{i + 1}" for i in range(PLAYERS))
    name, folder = file_of(act), folder_of(act)
    return f"""-- Made by dev/maps.py.
version = 3
ScenarioInfo = {{
    name = "Requiem act {act}: {ACTS[act]['name']}",
    description = "Act {act} of the Requiem mod, for one to eight players against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty. Land by the Neroxis Map Generator.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 2,
    size = {{{SIZE}, {SIZE}}},
    map = '/maps/{folder}/{name}.scmap',
    save = '/maps/{folder}/{name}_save.lua',
    script = '/maps/{folder}/{name}_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua).
    requiem = {{ act = {act} }},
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

def make(tools, act):
    lands, found = [], []
    for style, mirror, props, seed in ACTS[act]["sectors"]:
        for attempt in range(40):
            land = generate(tools, ACTS[act]["biome"], style, mirror, props, seed + attempt)
            try:
                found.append(lay_out(land, mirror))
            except NoRoom as problem:
                print(f"  {style.lower()} {seed + attempt}: {problem}")
                continue
            lands.append(land)
            print(f"act {act}, sector {len(lands)}: {style.lower()} {seed + attempt}, {len(found[-1]['X'])} mass points further out")
            break
        else:
            sys.exit(f"act {act}: none of 40 maps of {style} had room for {PLAYERS} players")
    whole, textures = assemble(act, lands, found)
    named, name = markers(found), file_of(act)
    folder = MAPS / folder_of(act)
    files = {f"{name}.scmap": scmap.write(whole), f"{name}_save.lua": save_file(named, whole["height"]).encode(),
             f"{name}_scenario.lua": scenario_file(act).encode(), f"{name}_script.lua": SCRIPT.encode(), **textures}
    for file, content in files.items():
        (folder / file).parent.mkdir(parents=True, exist_ok=True)
        (folder / file).write_bytes(content)
    print(f"{folder.name}: {sum(map(len, files.values())) / 1e6:.1f} MB, {len(whole['props'])} props, {len(whole['decals'])} decals")


def check(act):
    """What the mod needs of a map, looked up in the files that are there. Returns what's wrong."""
    name, folder = file_of(act), MAPS / folder_of(act)
    land = scmap.read(folder / f"{name}.scmap")
    height, water = land["height"], land["water_levels"][0]
    save = (folder / f"{name}_save.lua").read_text(encoding="utf-8")
    named = {n: (float(x), float(z)) for n, x, z in re.findall(r"\['(\w+)'\] = \{ \['type'\].*?VECTOR3\(([\d.]+), [\d.]+, ([\d.]+)\) \}", save)}
    walk = walkable(height, water)
    problems = []
    for index in range(4):
        left, top = corner(index)
        here = {n[3:]: p for n, p in named.items() if n.startswith(f"S{index + 1}_")}
        wanted = {f"{kind}{i}{part}" for kind in "PE" for i in range(1, PLAYERS + 1) for part in ("", "_H", *(f"_M{k}" for k in range(1, 7)))}
        missing = (wanted | {"Zone1", "Zone2", "F1", "F2"}) - set(here)
        if missing:
            problems.append(f"sector {index + 1} has no {sorted(missing)}")
            continue
        for place, (x, z) in here.items():
            if not (left < x < left + SECTOR and top < z < top + SECTOR):
                problems.append(f"S{index + 1}_{place} isn't in its sector")
            if re.search(r"_M|_H|^X|^Y", place):
                reach = 4 if re.search(r"_H|^Y", place) else 2
                patch = height[int(z) - reach:int(z) + reach + 2, int(x) - reach:int(x) + reach + 2]
                if patch.max() - patch.min() > 1 or patch.min() < water + 0.3:
                    problems.append(f"the ground at S{index + 1}_{place} is too rough to build on")
        for first in (0, GROUP):
            for count in range(1, PLAYERS + 1):
                order = [(first + i) % PLAYERS + 1 for i in range(count)]
                used = [(here[f"{kind}{i}"][0] - left, here[f"{kind}{i}"][1] - top) for i in order for kind in "PE"]
                x0, z0, x1, z1 = (int(v) for v in area_of(used, None))
                view = walk[top + z0 + 4:top + z1 - 4, left + x0 + 4:left + x1 - 4]
                reach = ndimage.label(view)[0]
                zone = here[f"Zone{first // GROUP + 1}"]
                if len({reach[int(z) - z0 - 4, int(x) - x0 - 4] for x, z in [*used, (zone[0] - left, zone[1] - top)]} | {0}) != 2:
                    problems.append(f"sector {index + 1}: {count} players from place {first + 1} can't reach each other")
    return problems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--neroxis", help="the generator's .jar, version 1.23.0")
    parser.add_argument("--java", default="java", help="Java 25 or newer, which the generator needs")
    parser.add_argument("--act", type=int, choices=ACTS, help="only this one")
    parser.add_argument("--check", action="store_true", help="write nothing, and fail if a map isn't what the mod needs")
    tools = parser.parse_args()
    if not tools.check and not tools.neroxis:
        parser.error("name the generator with --neroxis, or use --check")
    problems = []
    for act in ACTS if tools.act is None else [tools.act]:
        if not tools.check:
            make(tools, act)
        found = check(act)
        problems += [f"act {act}: {problem}" for problem in found]
        print(f"act {act}: {'all well' if not found else f'{len(found)} problems'}")
    if problems:
        sys.exit("\n".join(problems[:20]))


if __name__ == "__main__":
    main()
