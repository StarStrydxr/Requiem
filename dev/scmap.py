"""Reads and writes .scmap files of version 56, the game's map format. dev/maps.py uses it.

The fields come in the order the file has them. RTS Core Engine's src/engine/assets/scmap.rs describes
the format too.
"""
import struct

import numpy as np


class Reader:
    def __init__(self, data):
        self.data, self.at = data, 0

    def take(self, form):
        found = struct.unpack_from("<" + form, self.data, self.at)
        self.at += struct.calcsize("<" + form)
        return found if len(found) > 1 else found[0]

    def text(self):
        end = self.data.index(b"\0", self.at)
        found, self.at = self.data[self.at:end].decode(), end + 1
        return found

    def raw(self, count):
        self.at += count
        return self.data[self.at - count:self.at]

    def blob(self):
        return self.raw(self.take("i"))


def read(path):
    r, m = Reader(path.read_bytes()), {}
    if r.raw(4) != b"Map\x1a":
        raise ValueError(f"{path} isn't a map")
    r.take("iIiffih")
    m["preview"] = r.blob()
    version, m["size"], _, scale = r.take("iiif")
    if version != 56:
        raise ValueError(f"{path} is version {version}, and this only knows 56")
    size = m["size"]
    m["height"] = np.frombuffer(r.raw((size + 1) ** 2 * 2), "<u2").reshape(size + 1, size + 1) * scale
    r.raw(1)
    m["shader"], m["background"], m["sky"] = r.text(), r.text(), r.text()
    m["cubes"] = [(r.text(), r.text()) for _ in range(r.take("i"))]
    m["light"] = r.take("23f")
    m["has_water"] = r.raw(1)
    m["water_levels"], m["water"] = r.take("3f"), r.take("20f")
    m["water_sky"], m["water_ramp"], m["wave_repeat"] = r.text(), r.text(), r.take("4f")
    m["waves"] = [(r.take("2f"), r.text()) for _ in range(4)]
    for _ in range(r.take("i")):  # surf, which we don't use
        r.text(), r.text(), r.raw(68)
    m["contours"] = r.take("6I")
    m["albedo"] = [(r.text(), r.take("f")) for _ in range(10)]
    m["normals"] = [(r.text(), r.take("f")) for _ in range(9)]
    r.take("2i")
    m["decals"] = []
    for _ in range(r.take("i")):
        _, kind = r.take("2i")
        textures = [r.raw(r.take("i")).decode() for _ in range(r.take("i"))]
        m["decals"].append(dict(kind=kind, textures=textures, scale=r.take("3f"), at=r.take("3f"), turn=r.take("3f"), cut=r.take("2f"), army=r.take("i")))
    for _ in range(r.take("i")):  # groups of decals, which only an editor uses
        r.take("i"), r.text(), r.raw(4 * r.take("i"))
    r.take("2i")
    m["normal"] = [r.blob() for _ in range(r.take("i"))][0]
    m["mask_low"], m["mask_high"] = r.blob(), r.blob()
    m["water_map"] = [r.blob() for _ in range(r.take("i"))][0]
    half = size // 2
    for name in ("foam", "flatness", "depth_bias"):
        m[name] = np.frombuffer(r.raw(half * half), np.uint8).reshape(half, half)
    m["terrain"] = np.frombuffer(r.raw(size * size), np.uint8).reshape(size, size)
    m["props"] = [(r.text(), r.take("3f"), r.take("9f"), r.take("3f")) for _ in range(r.take("i"))]
    return m


def text(value):
    return value.encode() + b"\0"


def blob(data):
    return struct.pack("<i", len(data)) + data


def write(m):
    size = m["size"]
    layers = lambda found: b"".join(text(name) + struct.pack("<f", scale) for name, scale in found)
    data = [
        b"Map\x1a", struct.pack("<iIi2fih", 2, 0xBEEFFEED, 2, size, size, 0, 0), blob(m["preview"]),
        struct.pack("<iiif", 56, size, size, 1 / 128), np.clip(np.rint(m["height"] * 128), 0, 65535).astype("<u2").tobytes(), b"\0",
        text(m["shader"]), text(m["background"]), text(m["sky"]),
        struct.pack("<i", len(m["cubes"])), *(text(a) + text(b) for a, b in m["cubes"]), struct.pack("<23f", *m["light"]),
        m["has_water"], struct.pack("<3f20f", *m["water_levels"], *m["water"]),
        text(m["water_sky"]), text(m["water_ramp"]), struct.pack("<4f", *m["wave_repeat"]),
        *(struct.pack("<2f", *move) + text(name) for move, name in m["waves"]),
        struct.pack("<i6I", 0, *m["contours"]), layers(m["albedo"]), layers(m["normals"]), struct.pack("<iii", 0, 0, len(m["decals"]))]
    for number, d in enumerate(m["decals"]):
        data += [struct.pack("<iii", number, d["kind"], len(d["textures"])), *(blob(t.encode()) for t in d["textures"]),
                 struct.pack("<3f3f3f2fi", *d["scale"], *d["at"], *d["turn"], *d["cut"], d["army"])]
    data += [struct.pack("<iiii", 0, size, size, 1), blob(m["normal"]), blob(m["mask_low"]), blob(m["mask_high"]),
             struct.pack("<i", 1), blob(m["water_map"]), *(m[name].tobytes() for name in ("foam", "flatness", "depth_bias", "terrain")),
             struct.pack("<i", len(m["props"]))]
    data += [text(name) + struct.pack("<15f", *at, *turn, *scale) for name, at, turn, scale in m["props"]]
    return b"".join(data)


# ---- textures ----------------------------------------------------------------------------------

def dds(width, height, data, fourcc=None):
    if fourcc:
        pixel = struct.pack("<II4s5I", 32, 4, fourcc, 0, 0, 0, 0, 0)
        pitch, flags = width * height, 0x81007
    else:
        pixel = struct.pack("<II4s5I", 32, 0x41, b"\0" * 4, 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000)
        pitch, flags = width * 4, 0x100F
    header = struct.pack("<4s7I", b"DDS ", 124, flags, height, width, pitch, 0, 0) + b"\0" * 44 + pixel
    return header + struct.pack("<5I", 0x1000, 0, 0, 0, 0) + data


def pixels(data):
    """An uncompressed .dds as an array: blue, green, red, alpha."""
    height, width = struct.unpack_from("<2I", data, 12)
    return np.frombuffer(data, np.uint8, width * height * 4, 128).reshape(height, width, 4)


def steps_of(block, low, high, steps):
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
    level = steps_of(a, low, high, 7)  # 7 is the high end, whose code is 0, and 0 the low end, code 1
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
    level = steps_of(g, g.min(1, keepdims=True), g.max(1, keepdims=True), 3)
    level = np.where(swap[:, None], 3 - level.astype(int), level.astype(int))
    code = np.choose(level, [1, 3, 2, 0]).astype(np.uint32)
    code = np.where((c0 == c1)[:, None], 0, code).astype(np.uint32)
    out[:, 8], out[:, 9], out[:, 10], out[:, 11] = c0 & 255, c0 >> 8, c1 & 255, c1 >> 8
    for y in range(4):
        out[:, 12 + y] = code[:, 4 * y] | code[:, 4 * y + 1] << 2 | code[:, 4 * y + 2] << 4 | code[:, 4 * y + 3] << 6
    return out.tobytes()


def cut_dxt5(data, left, top, width, height):
    """Cuts a part out of a compressed .dds, all in shares of its size, along its blocks of four by four."""
    down, across = struct.unpack_from("<2I", data, 12)
    blocks = np.frombuffer(data, np.uint8, across * down, 128).reshape(down // 4, across // 4, 16)
    x, y, w, h = (round(share * size / 4) for share, size in ((left, across), (top, down), (width, across), (height, down)))
    return dds(w * 4, h * 4, blocks[y:y + h, x:x + w].tobytes(), b"DXT5")
