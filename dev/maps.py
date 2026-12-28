#!/usr/bin/env python3
"""Generates the maps of the acts.

    pip install numpy
    python dev/maps.py            # writes maps/requiem_act1.v0001 and the others in ACTS
    python dev/maps.py --check    # only checks that the maps in the repository are what this makes

An act's map is 1024 by 1024 and has four sectors, each a quarter of it: 512 by 512, with room for
eight players on one side and eight opponents on the other. Fewer players use fewer of the places,
in order, and the mod shrinks the sector to fit (modules/sim/Places.lua). Markers in the save file
say where everything is:

    S1_P1 .. S1_P8    where players gate in, in the first sector
    S1_E1 .. S1_E8    where opponents have their bases
    S1_F1 .. S1_F4    other places their waves can come from
    S1_Zone           what's fought over in the middle

Everything is made here. The maps name the game's textures and props, but none are copied. The file
format is described in RTS Core Engine's src/engine/assets/scmap.rs.
"""
import argparse
import struct
import sys
from pathlib import Path

try:
    import numpy as np
except ImportError:
    sys.exit("This needs numpy: pip install numpy")

MAPS = Path(__file__).resolve().parent.parent / "maps"
SIZE, SECTOR = 1024, 512
PLAYERS = 8

GROUND, WATER, ABYSS = 24.0, 17.5, 2.5
STEEPEST = 0.75  # what land units can still climb, in height per unit of ground

# A sector as seen with the players on the left (u) and the opponents on the right. v goes across.
# The first places are the middle ones, so that a sector for few players is a small one.
LANES = [(176, 201), (176, 311), (104, 256), (176, 91), (176, 421), (104, 146), (104, 366), (104, 470)]
FLANKS = [(256, 146), (256, 366), (256, 40), (256, 476)]
ZONE = (256, 256)
# Mass points to expand to, on the way to the enemy.
EXPANSIONS = [(u, v) for v in (201, 311, 91, 421) for u in (229, 283)]

# How a sector is turned: from (u, v) to (x, z).
TURNS = [lambda u, v: (u, v), lambda u, v: (v, u), lambda u, v: (SECTOR - u, v), lambda u, v: (v, SECTOR - u)]

EVERGREEN = dict(
    light=[1.6, -0.5141, 0.4848, -0.7076, 0, 0, 0, 1.03, 0.94, 0.79, 0.69, 0.69, 0.95, 0, 0, 0, 0.0112, 0, 0.34, 0.39, 0.31, 0, 520],
    water=[0, 0.21, 0.09, 0.156, 0.376, 0.38, 0.14, 1.5, 1, 0.752, 41.3, 3.9, 0.0995, -0.9626, 0.2519, 0.52, 0.47, 0.35, 0.83, 0.165],
    sky="/textures/environment/skycube_geothermal02a.dds", ramp="/textures/engine/waterramp_eg.dds",
    albedo=[("evergreen2/layers/eg_gravel005_albedo", 4), ("evergreen2/layers/evgrass005_albedo", 4),
            ("evergreen2/layers/evgrass009_albedo", 3.5), ("evergreen2/layers/evrock008_albedo", 16.8),
            ("evergreen2/layers/eg_dirt003_albedo", 4)],
    upper=("evergreen/layers/macrotexture000_albedo", 128),
    normal=[("tundra/layers/tund_sandlight_normal", 8.75), ("evergreen2/layers/evtrans01_normals", 4),
            ("evergreen2/layers/evtrans01_normals", 11.5), ("evergreen2/layers/evrock007_normal", 16),
            ("evergreen2/layers/evtrans01_normals", 4)],
    trees=["evergreen/props/trees/groups/oak01_group1", "evergreen/props/trees/groups/brch01_group01", "evergreen/props/trees/groups/dc01_group1"],
    rocks=["evergreen/props/rocks/rock02", "evergreen/props/rocks/fieldstone02", "evergreen/props/rocks/rockpile01"],
    terrain=223, forest=0.56, colours=[(86, 104, 58), (120, 110, 84), (70, 110, 130)])

RED_ROCK = dict(
    light=[1.5, 0.6014, 0.7431, 0.2933, 0, 0, 0, 1.41, 1.13, 0.91, 0.28, 0.28, 0.33, 0, 0, 0, 0, 0.1212, 0.18, 0.09, 0.09, 0, 360],
    water=[0.44, 0.13, 0.04, 0.339, 0, 0.375, 0, 1.12, 1, 0.932, 11, 4.125, 0.0995, -0.9626, 0.2519, 1.04, 0.58, 0.14, 1.83, 0.083],
    sky="/textures/environment/skycube_redrocks10.dds", ramp="/textures/engine/waterramp_redrock03.dds",
    albedo=[("red barrens/layers/rb_rock_albedo", 16), ("red barrens/layers/rb_sand_albedo", 4),
            ("red barrens/layers/rb_cracked_albedo", 8), ("red barrens/layers/rb_rock07_albedo", 4),
            ("red barrens/layers/rb_rock06_albedo", 8)],
    upper=("red barrens/layers/macrotexture001_albedo", 128),
    normal=[("red barrens/layers/rb_rock_normal", 16), ("red barrens/layers/rb_sand_normal", 4),
            ("red barrens/layers/rb_cracked02_normal", 8), ("red barrens/layers/rb_rock_normal", 4),
            ("red barrens/layers/rb_rock_normal", 4)],
    trees=["redrocks/props/trees/groups/redtree01_group1", "redrocks/props/trees/groups/carotenoid01_group1"],
    rocks=["redrocks/props/boulder02", "redrocks/props/rock02", "redrocks/props/rock_sm03"],
    terrain=154, forest=0.66, colours=[(150, 92, 62), (112, 62, 44), (110, 60, 40)])

LAVA = dict(
    light=[1.23, 0.4503, 0.6428, -0.6197, 0.28, 0.28, 0.28, 1.7, 0.85, 0.69, 0.19, 0, 0.24, 0.6, 0, 0, 0, 0.08, 0.59, 0.01, 0.01, 0, 560],
    water=[0.78, 0.33, 0, 0, 0.11, 0.375, 0, 2, 0.5, 0.422, 49, 0, 0.0995, -0.9626, 0.2519, 1.25, 0.44, 0.42, 5.41, 0],
    sky="/textures/environment/skycube_redrocks09a.dds", ramp="/textures/engine/waterramp_redrock.dds",
    albedo=[("lava/layers/lav_gravel_albedo", 4), ("lava/layers/lav_cracked02_albedo", 4),
            ("lava/layers/lav_ribbon01_albedo", 8), ("lava/layers/lav_rock01_albedo", 4), ("lava/layers/lav_rock03_albedo", 4)],
    upper=("lava/layers/lav_macrotexture000_albedo", 51.5),
    normal=[("lava/layers/lav_gravel_normals", 8), ("red barrens/layers/rb_cracked02_normal", 4),
            ("lava/layers/lav_ribbon_normals", 8), ("lava/layers/lav_rock01_normals", 4), ("lava/layers/lav_rock04_normals", 4)],
    trees=["lava/props/trees/groups/dead01_group1", "lava/props/trees/groups/dead01_group2"],
    rocks=["lava/props/rocks/lav_rock02", "lava/props/rocks/lav_rock04", "lava/props/rocks/lav_rock05"],
    terrain=157, forest=0.68, colours=[(74, 62, 60), (48, 42, 44), (190, 74, 20)])

# For each act: its look, a seed, and its sectors in the order of the route's fights: the land's
# shape, how it's turned, and how closed in it is (0 to 1).
ACTS = {
    1: dict(name="Requiem act 1: The Verge", look=EVERGREEN, seed=11,
            sectors=[("hills", 0, 0.35), ("river", 1, 0.4), ("canyon", 2, 0.6), ("open", 3, 0.25)]),
    2: dict(name="Requiem act 2: The Shelf", look=RED_ROCK, seed=23,
            sectors=[("canyon", 1, 0.65), ("hills", 0, 0.5), ("river", 3, 0.5), ("open", 2, 0.35)]),
    3: dict(name="Requiem act 3: The Furnace", look=LAVA, seed=37,
            sectors=[("river", 0, 0.45), ("canyon", 3, 0.7), ("hills", 2, 0.55), ("open", 1, 0.3)]),
}


# ---- shapes ------------------------------------------------------------------------------------

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(rng, size, cell, octaves=4):
    """Smooth noise from 0 to 1 on a size by size grid, whose largest features are `cell` wide."""
    total, weight, amplitude = np.zeros((size, size)), 0, 1.0
    for _ in range(octaves):
        count = int(size / cell) + 3
        grid = rng.random((count, count))
        at = np.arange(size) / cell
        i = at.astype(int)
        f = at - i
        f = f * f * (3 - 2 * f)
        rows = grid[:, i] * (1 - f) + grid[:, i + 1] * f
        total += amplitude * (rows[i] * (1 - f)[:, None] + rows[i + 1] * f[:, None])
        weight += amplitude
        amplitude /= 2
        cell = max(cell / 2, 2)
    total /= weight
    low, high = np.quantile(total, [0.01, 0.99])
    return np.clip((total - low) / (high - low), 0, 1)


def to_segments(u, v, segments):
    """The distance from every point to the nearest of some lines."""
    nearest = np.full(u.shape, 1e9)
    for (au, av), (bu, bv), width in segments:
        du, dv = bu - au, bv - av
        length = max(du * du + dv * dv, 1e-6)
        t = np.clip(((u - au) * du + (v - av) * dv) / length, 0, 1)
        nearest = np.minimum(nearest, np.hypot(u - au - t * du, v - av - t * dv) - width)
    return nearest


def sector(rng, shape, closed):
    """Heights of one sector, seen from the players' side, and where things are in it."""
    size = SECTOR + 1
    v, u = np.mgrid[0:size, 0:size].astype(float)
    players = LANES
    enemies = [(SECTOR - pu, pv) for pu, pv in LANES]
    warp_u = (noise(rng, size, 70, 2) - 0.5) * 34
    warp_v = (noise(rng, size, 70, 2) - 0.5) * 34

    # Roads that must stay open.
    roads = []
    for side in (players, enemies):
        front = sorted((p for p in side if p[1] and abs(p[0] - SECTOR / 2) < 100), key=lambda p: p[1])
        roads += [(a, b, 9) for a, b in zip(front, front[1:])]
        for place in side:
            if place not in front:
                near = sorted(front, key=lambda p: abs(p[1] - place[1]))[:2]
                roads += [(place, p, 9) for p in near]
    for i in (0, 1, 3, 4):
        roads.append((players[i], enemies[i], 10))
    roads += [(ZONE, players[0], 9), (ZONE, players[1], 9), (ZONE, enemies[0], 9), (ZONE, enemies[1], 9)]
    for flank in FLANKS:
        roads.append((flank, min(players, key=lambda p: abs(p[1] - flank[1]) + abs(p[0] - flank[0])), 7))
        roads.append((flank, min(enemies, key=lambda p: abs(p[1] - flank[1]) + abs(p[0] - flank[0])), 7))
    road = to_segments(u + warp_u, v + warp_v, roads)
    # Rooms: straight distances, so that a base is where its marker is.
    room = to_segments(u, v, [(p, p, 31) for p in players + enemies] + [(ZONE, ZONE, 24)] + [(f, f, 9) for f in FLANKS + EXPANSIONS])
    clear = np.minimum(road, room)

    height = GROUND + (noise(rng, size, 150, 3) - 0.5) * 5
    rock = noise(rng, size, 60, 4)
    if shape == "river":
        course = SECTOR / 2 + (noise(rng, size, 120, 2) - 0.5) * 70
        water = smooth(30, 12, np.abs(u - course)) * smooth(-2, 9, clear)
        height -= water * (GROUND - ABYSS - 6)
        rock = rock * smooth(20, 60, np.abs(u - course))
    density = {"hills": 0.62, "river": 0.6, "canyon": 0.4, "open": 0.72}[shape] - 0.3 * (closed - 0.4)
    field = rock + 0.25 * smooth(8, 60, clear)
    cliff = smooth(density + 0.1, density + 0.16, field) * smooth(5, 13, clear)
    height += cliff * (11 + 8 * noise(rng, size, 40, 2))
    # The edge of the sector, so that it feels like a place of its own.
    edge = np.minimum(np.minimum(u, SECTOR - u), np.minimum(v, SECTOR - v))
    height += smooth(15, 5, edge + (noise(rng, size, 30, 2) - 0.5) * 8) * smooth(2, 9, clear) * 24

    # Bases and mass points stand on level ground.
    for (pu, pv), outer, inner in [(e, 13, 5) for e in EXPANSIONS] + [(p, 44, 30) for p in players + enemies + [ZONE]]:
        away = np.hypot(u - pu, v - pv)
        level = max(height[pv, pu], WATER + 2)
        blend = smooth(outer, inner, away)
        height = height * (1 - blend) + level * blend
    return height, road, room


def blur(a, radius):
    for axis in (0, 1):
        padded = np.concatenate([np.repeat(a.take([0], axis), radius + 1, axis), a, np.repeat(a.take([-1], axis), radius, axis)], axis)
        total = np.cumsum(padded, axis)
        n = a.shape[axis]
        width = 2 * radius + 1
        a = (total.take(range(width, width + n), axis) - total.take(range(0, n), axis)) / width
    return a


def slope_of(height):
    """How much the ground rises within each square: what decides where units can walk."""
    corners = np.stack([height[:-1, :-1], height[1:, :-1], height[:-1, 1:], height[1:, 1:]])
    return corners.max(0) - corners.min(0)


# ---- places ------------------------------------------------------------------------------------

# Mass points around a base, from its middle. The first six are for the mod's own mexes.
MASS = [(0, -13), (0, 13), (-13, 0), (13, 0), (-14, -14), (14, 14), (27, -15), (-15, 27)]
HYDRO = (-21, 12)


def places(act):
    """Everything with a position, by name, in the map's coordinates."""
    found, mass, hydro = {}, [], []
    for number, (_, turn, _) in enumerate(act["sectors"]):
        left, top = (number % 2) * SECTOR, (number // 2) * SECTOR

        def at(u, v):
            x, z = TURNS[turn](u, v)
            return left + x + 0.5, top + z + 0.5
        enemies = [(SECTOR - pu, pv) for pu, pv in LANES]
        for kind, points in (("P", LANES), ("E", enemies), ("F", FLANKS)):
            for i, point in enumerate(points):
                found[f"S{number + 1}_{kind}{i + 1}"] = at(*point)
        found[f"S{number + 1}_Zone"] = at(*ZONE)
        for i in range(PLAYERS):
            x, z = found[f"S{number + 1}_P{i + 1}"]
            mass += [(x + dx, z + dz) for dx, dz in MASS]
            hydro.append((x + HYDRO[0], z + HYDRO[1]))
        mass += [at(*point) for point in EXPANSIONS]
    for i in range(PLAYERS):
        found[f"ARMY_{i + 1}"] = found[f"S1_P{i + 1}"]
    return found, mass, hydro


# ---- the map file ------------------------------------------------------------------------------

def dds(width, height, data, fourcc=None):
    if fourcc:
        pixel = struct.pack("<II4s5I", 32, 4, fourcc, 0, 0, 0, 0, 0)
        pitch, flags = width * height, 0x81007
    else:
        pixel = struct.pack("<II4s5I", 32, 0x41, b"\0" * 4, 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000)
        pitch, flags = width * 4, 0x100F
    header = struct.pack("<4s7I", b"DDS ", 124, flags, height, width, pitch, 0, 0) + b"\0" * 44 + pixel
    return header + struct.pack("<5I", 0x1000, 0, 0, 0, 0) + data


def bc_indices(block, low, high, steps):
    """Which of `steps` evenly spaced values from low to high is nearest."""
    span = np.maximum(high - low, 1e-6)
    return np.clip(np.rint((block - low) / span * steps), 0, steps).astype(np.uint64)


def dxt5(red, green, blue, alpha):
    """Compresses four channels of 0 to 255. Each block's colour runs between its extremes."""
    h, w = green.shape

    def blocks(channel):
        return channel.reshape(h // 4, 4, w // 4, 4).transpose(0, 2, 1, 3).reshape(-1, 16)
    r, g, b, a = (blocks(np.broadcast_to(c, (h, w)).astype(float)) for c in (red, green, blue, alpha))
    out = np.zeros((len(a), 16), np.uint8)

    high, low = np.rint(a.max(1, keepdims=True)), np.rint(a.min(1, keepdims=True))
    out[:, 0], out[:, 1] = high[:, 0], low[:, 0]
    level = bc_indices(a, low, high, 7)  # 7 is the high end, whose code is 0, and 0 the low end, code 1
    code = np.where(level == 7, 0, np.where(level == 0, 1, 8 - level)).astype(np.uint64)
    code = np.where(high > low, code, 0).astype(np.uint64)
    bits = np.zeros(len(a), np.uint64)
    for i in range(16):
        bits |= code[:, i] << np.uint64(3 * i)
    for i in range(6):
        out[:, 2 + i] = (bits >> np.uint64(8 * i)) & np.uint64(255)

    # Along green, which is what varies in both of a map's compressed textures.
    first, last = g.argmax(1), g.argmin(1)
    rows = np.arange(len(g))

    def packed(at):
        return (np.rint(r[rows, at] * 31 / 255).astype(int) << 11 | np.rint(g[rows, at] * 63 / 255).astype(int) << 5
                | np.rint(b[rows, at] * 31 / 255).astype(int))
    c0, c1 = packed(first), packed(last)
    swap = c0 < c1
    c0, c1 = np.where(swap, c1, c0), np.where(swap, c0, c1)
    level = bc_indices(g, g.min(1, keepdims=True), g.max(1, keepdims=True), 3)
    level = np.where(swap[:, None], 3 - level.astype(int), level.astype(int))
    code = np.choose(level, [1, 3, 2, 0]).astype(np.uint32)
    code = np.where((c0 == c1)[:, None], 0, code).astype(np.uint32)
    out[:, 8], out[:, 9], out[:, 10], out[:, 11] = c0 & 255, c0 >> 8, c1 & 255, c1 >> 8
    for y in range(4):
        out[:, 12 + y] = code[:, 4 * y] | code[:, 4 * y + 1] << 2 | code[:, 4 * y + 2] << 4 | code[:, 4 * y + 3] << 6
    return out.tobytes()


def text(value):
    return value.encode() + b"\0"


def floats(*values):
    return struct.pack(f"<{len(values)}f", *values)


def props(rng, look, height, slope, open_ground):
    """Trees where the forest noise is high and rocks here and there, off the roads and out of the bases."""
    forest = noise(rng, SIZE + 1, 90, 3)
    found = []
    for z in range(6, SIZE - 6, 9):
        for x in range(6, SIZE - 6, 9):
            px, pz = x + rng.random() * 8, z + rng.random() * 8
            i, j = int(pz), int(px)
            if height[i, j] < WATER + 1 or open_ground[i, j] < 3:
                continue
            roll = rng.random()
            if forest[i, j] > look["forest"] and slope[i, j] < 1.2 and roll < 0.6:
                name, scale = look["trees"][rng.integers(len(look["trees"]))], 1.0
            elif roll > 0.985:
                name, scale = look["rocks"][rng.integers(len(look["rocks"]))], 1.0
            else:
                continue
            turn = rng.random() * 2 * np.pi
            c, s = np.cos(turn), np.sin(turn)
            found.append(text(f"/env/{name}_prop.bp") + floats(px, height[i, j], pz, c, 0, -s, 0, 1, 0, s, 0, c, scale, scale, scale))
    return struct.pack("<i", len(found)) + b"".join(found)


def build(number, act):
    rng = np.random.default_rng(act["seed"])
    look = act["look"]
    height, open_ground = np.zeros((SIZE + 1, SIZE + 1)), np.zeros((SIZE + 1, SIZE + 1))
    trodden = np.zeros((SIZE + 1, SIZE + 1))
    for index, (shape, turn, closed) in enumerate(act["sectors"]):
        made, road, room = sector(rng, shape, closed)
        left, top = (index % 2) * SECTOR, (index // 2) * SECTOR
        view = (slice(top, top + SECTOR + 1), slice(left, left + SECTOR + 1))
        for target, source in ((height, made), (open_ground, np.minimum(road, room)), (trodden, smooth(6, -8, np.minimum(road, room + 12)))):
            turned = [source, source.T, source[:, ::-1], source[:, ::-1].T][turn]
            target[view] = turned
    height = blur(height, 1)
    slope = slope_of(height)

    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1))[:SIZE, :SIZE] / 2
    dz = (np.roll(height, -1, 0) - np.roll(height, 1, 0))[:SIZE, :SIZE] / 2
    length = np.sqrt(dx * dx + dz * dz + 1)
    normals = dxt5(0, 127.5 - 127.5 * dz / length, 0, 127.5 - 127.5 * dx / length)

    half = height[:SIZE:2, :SIZE:2]
    depth = WATER - half
    water = dxt5(255, np.clip(depth / (WATER - ABYSS), 0, 1) * 255, np.where(depth > 0, smooth(2.2, 0, depth), 1) * 255, 0)

    # Strata: grass, a second grass, rock on what's steep, and dirt where everyone walks.
    steep = blur(slope[:SIZE:2, :SIZE:2], 1)
    patches = noise(rng, SIZE // 2, 40, 4)
    grass = smooth(WATER + 0.4, WATER + 2.4, half)
    weights = [grass, 0.75 * smooth(0.45, 0.75, patches) * grass, smooth(0.5, 1.0, steep),
               0.7 * trodden[:SIZE:2, :SIZE:2] * smooth(0.25, 0.7, noise(rng, SIZE // 2, 25, 3)) * grass]
    paint = [np.rint(127 + 128 * np.clip(w, 0, 1)).astype(np.uint8) for w in weights]
    mask = np.stack([paint[2], paint[1], paint[0], paint[3]], -1)  # blue, green, red, alpha

    rock, wet = smooth(0.4, 1.0, slope[::4, ::4][:256, :256])[..., None], (height[:SIZE:4, :SIZE:4] < WATER)[..., None]
    ground, cliff, sea = (np.array(c, float) for c in look["colours"])
    shade = np.clip(0.95 - 0.3 * (dx + dz)[::4, ::4], 0.55, 1.35)[..., None]
    picture = np.clip(np.where(wet, sea, (ground * (1 - rock) + cliff * rock) * shade), 0, 255)
    preview = np.concatenate([picture[..., ::-1], np.full((256, 256, 1), 255)], -1).astype(np.uint8)

    env = lambda layer: text(f"/env/{layer[0]}.dds") + floats(layer[1])
    nothing = text("") + floats(4)
    data = [
        b"Map\x1a", struct.pack("<iIi", 2, 0xBEEFFEED, 2), floats(SIZE, SIZE), struct.pack("<ih", 0, 0)]
    blob = lambda b: struct.pack("<i", len(b)) + b
    samples = np.clip(np.rint(height * 128), 0, 65535).astype("<u2")
    data += [blob(dds(256, 256, preview.tobytes())), struct.pack("<iii", 56, SIZE, SIZE), floats(1 / 128), samples.tobytes(), b"\0",
             text("TTerrain"), text("/textures/environment/blackbackground.dds"), text(look["sky"]),
             struct.pack("<i", 1), text("<default>"), text("/textures/environment/defaultenvcube.dds"), floats(*look["light"]),
             b"\1", floats(WATER, 15, ABYSS), floats(*look["water"]), text(look["sky"]), text(look["ramp"]), floats(0.08, 0.009, 0.06, 0.5)]
    for move, name in (((0, 0.01), "waves"), ((-0.0866, 0.05), "waves"), ((0.0013, 0.0149), "waves001"), ((0.0049, 0.0049), "waves001")):
        data += [floats(*move), text(f"/textures/engine/{name}.dds")]
    data += [struct.pack("<i", 0), struct.pack("<6I", 24, 0xFF478CB5, 0xFF707070, 0xFF8CC9E0, 0xFF75636B, 0xFFCECEB0)]
    data += [env(layer) for layer in look["albedo"]] + [nothing] * 4 + [env(look["upper"])]
    data += [env(layer) for layer in look["normal"]] + [nothing] * 4
    data += [struct.pack("<ii", 0, 0), struct.pack("<ii", 0, 0), struct.pack("<ii", SIZE, SIZE), struct.pack("<i", 1),
             blob(dds(SIZE, SIZE, normals, b"DXT5")), blob(dds(512, 512, mask.tobytes())), blob(dds(512, 512, b"\0" * (512 * 512 * 4))),
             struct.pack("<i", 1), blob(dds(512, 512, water, b"DXT5")), b"\0" * (3 * 512 * 512),
             bytes([look["terrain"]]) * (SIZE * SIZE), props(rng, look, height, slope, open_ground)]
    return b"".join(data), height


def check(number, act, height):
    """Stops if a place can't be reached by land, or isn't level enough to build on."""
    walkable = (slope_of(height) <= STEEPEST) & (height[:-1, :-1] > WATER - 0.2)
    # Room for something five wide.
    wide = blur(walkable.astype(float), 2) > 0.999
    found, mass, hydro = places(act)
    for index in range(len(act["sectors"])):
        names = [n for n in found if n.startswith(f"S{index + 1}_")]
        x, z = found[f"S{index + 1}_P1"]
        seen = np.zeros_like(wide)
        left, top = (index % 2) * SECTOR, (index // 2) * SECTOR
        inside = np.zeros_like(wide)
        inside[top:top + SECTOR, left:left + SECTOR] = True
        front = np.zeros_like(wide)
        front[int(z), int(x)] = True
        while front.any():
            seen |= front
            grown = front.copy()
            grown[1:] |= front[:-1]
            grown[:-1] |= front[1:]
            grown[:, 1:] |= front[:, :-1]
            grown[:, :-1] |= front[:, 1:]
            front = grown & wide & inside & ~seen
        for name in names:
            px, pz = found[name]
            if not seen[int(pz), int(px)]:
                sys.exit(f"act {number}: {name} can't be reached by land. Change the sector's shape or the seed.")
    for x, z in mass + hydro:
        patch = height[int(z) - 2:int(z) + 4, int(x) - 2:int(x) + 4]
        if patch.max() - patch.min() > 1.5 or patch.min() < WATER + 0.5:
            sys.exit(f"act {number}: the ground at {x}, {z} is too rough for a mass point")


# ---- the Lua files -----------------------------------------------------------------------------

def save_file(act, height):
    found, mass, hydro = places(act)
    lines = ["-- Made by dev/maps.py.", "Scenario = {", "    next_area_id = '1',", "    Props = {},", "    Areas = {},", "    MasterChain = {",
             "        ['_MASTERCHAIN_'] = {", "            Markers = {"]

    def marker(name, kind, prop, x, z, extra=""):
        y = height[int(z), int(x)]
        lines.append(f"                ['{name}'] = {{ {extra}['type'] = STRING('{kind}'), ['prop'] = STRING('/env/common/props/markers/{prop}_prop.bp'), "
                     f"['color'] = STRING('ff808080'), ['orientation'] = VECTOR3(0, 0, 0), ['position'] = VECTOR3({x:g}, {y:.3f}, {z:g}) }},")
    for name, (x, z) in found.items():
        marker(name, "Blank Marker", "M_Blank", x, z)
    resource = "['size'] = FLOAT({}), ['resource'] = BOOLEAN(true), ['amount'] = FLOAT(100), "
    for i, (x, z) in enumerate(mass):
        marker(f"Mass {i + 1}", "Mass", "M_Mass", x, z, resource.format(1))
    for i, (x, z) in enumerate(hydro):
        marker(f"Hydrocarbon {i + 1}", "Hydrocarbon", "M_Hydrocarbon", x, z, resource.format(3))
    lines += ["            },", "        },", "    },", "    Chains = {},", "    next_queue_id = '1',", "    Orders = {},", "    next_platoon_id = '1',",
              "    Platoons = { next_platoon_builder_id = '0', Builders = {} },", "    next_army_id = '1',", "    next_group_id = '1',",
              "    next_unit_id = '1',", "    Armies = {"]
    for i in range(PLAYERS):
        lines += [f"        ['ARMY_{i + 1}'] = {{", "            personality = '', plans = '', color = 0, faction = 0,",
                  "            Economy = { mass = 0, energy = 0 }, Alliances = {},",
                  "            ['Units'] = GROUP { orders = '', platoon = '', Units = { ['INITIAL'] = GROUP { orders = '', platoon = '', Units = {} } } },",
                  "            PlatoonBuilders = { next_platoon_builder_id = '0', Builders = {} },", "        },"]
    return "\n".join(lines + ["    },", "}", ""])


def scenario_file(number, act, name, folder):
    armies = "".join(f"'ARMY_{i + 1}', " for i in range(PLAYERS)).rstrip(", ")
    enemies = " ".join(f"REQUIEM_{i + 1}" for i in range(PLAYERS))
    return f"""-- Made by dev/maps.py.
version = 3
ScenarioInfo = {{
    name = "{act['name']}",
    description = "Act {number} of the Requiem mod, for one to eight players against as many opponents. Turn the mod on in the lobby, and leave the slots nobody plays empty.",
    type = 'skirmish',
    starts = true,
    preview = '',
    map_version = 1,
    size = {{{SIZE}, {SIZE}}},
    map = '/maps/{folder}/{name}.scmap',
    save = '/maps/{folder}/{name}_save.lua',
    script = '/maps/{folder}/{name}_script.lua',
    norushradius = 0,
    -- What tells the mod to start a run here (hook/lua/simInit.lua).
    requiem = {{ act = {number} }},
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


def same(path, content):
    """Whether a file is what we'd write. Another processor or numpy may round a few texture bytes
    of a .scmap differently, which isn't worth a new file."""
    if not path.exists() or path.stat().st_size != len(content):
        return False
    old = path.read_bytes()
    if path.suffix != ".scmap" or old == content:
        return old == content
    return np.count_nonzero(np.frombuffer(old, np.uint8) != np.frombuffer(content, np.uint8)) < len(content) / 10000


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="write nothing, and fail if a file would change")
    parser.add_argument("--act", type=int, choices=ACTS, help="only this one")
    args = parser.parse_args()
    changed = []
    for number, act in ACTS.items():
        if args.act not in (None, number):
            continue
        name = f"requiem_act{number}"
        folder = f"{name}.v0001"
        scmap, height = build(number, act)
        check(number, act, height)
        files = {f"{name}.scmap": scmap, f"{name}_save.lua": save_file(act, height).encode(),
                 f"{name}_scenario.lua": scenario_file(number, act, name, folder).encode(), f"{name}_script.lua": SCRIPT.encode()}
        for file, content in files.items():
            path = MAPS / folder / file
            if not same(path, content):
                changed.append(f"{folder}/{file}")
                if not args.check:
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(content)
        print(f"{folder}: {len(scmap) / 1e6:.1f} MB")
    if args.check and changed:
        sys.exit("Not what dev/maps.py makes: " + ", ".join(changed))


if __name__ == "__main__":
    main()
