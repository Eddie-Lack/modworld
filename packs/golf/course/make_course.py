#!/usr/bin/env python3
"""Draws the golf course from scratch.

The course is a set of islands in a sea. Each hole is a row in HOLES below: a tee, a line for the fairway, a green
with a cup, bunkers and ponds. From these rows the script works out a height and a kind of ground for every place.
It writes, next to itself:

  course0.gltf and on  the ground, in pieces, with one picture (sand, rough, fairway and green side by side)
  pin.gltf      the flag that stands in a cup
  mark.gltf     the marker that shows where a shot is aimed
  ring0.gltf to ring3.gltf  the ring of the ring challenge, facing four ways
  holes.lua     the same rows as a Lua table, which build.sh puts into ../script.lua

Nothing comes from the game. Run it with no arguments. build.sh runs it and then makes the pack.
"""

import base64
import json
import math
import os
import struct
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))

# The rows below are drawn small. A hole's line is LONG times as long on the course. Its fairway, green and bunkers are
# WIDE times as large, and its ponds POND times.
LONG, WIDE, POND = 3.0, 2.0, 2.5
# The ground is a grid of squares of this many units. A glove is about 30 units across.
CELL = 40.0
# The sea's height. Ground below it is under water.
WATER = 0.0
# The ground at an island's edge, a little under the sea.
SHORE = -10.0
# Rough this wide lies around every fairway and green before the shore starts.
MARGIN = 100.0
# The shore falls from the island's height to SHORE over this many units.
BEACH = 80.0
# The cup: a pit in the green.
CUP_RADIUS = 9.0
CUP_DEPTH = 12.0
# The tee is a square with this half size, on a round rise of TEE_LAND.
TEE_HALF, TEE_LAND = 45.0, 120.0
# A pond's bank rises from an oval POND_LOW times the pond's size to one POND_HIGH times it. Rough lines the pond up to
# POND_EDGE times its size.
POND_LOW, POND_HIGH, POND_EDGE = 0.9, 1.12, 1.25
# The platforms' tags, by which the script finds them: the flag of hole k is PIN + k, and ring j of the course is
# RING + j. The aim marker has MARK.
PIN, MARK, RING = 100, 90, 150
# The hole of a ring of the ring challenge.
RING_RADIUS = 60.0
# The picture's bands along u, each a quarter wide.
U_SAND, U_ROUGH, U_FAIRWAY, U_GREEN = 0.125, 0.375, 0.625, 0.875

# Each hole: par, the tee, the fairway's line and half width, the green (center, half sizes, and its slope along x
# and z), the cup, bunkers and ponds (center and half sizes), and the rings of the ring challenge (place and height
# above the ground). Places are x, z. HOLES is filled in at the end of this file's top part.
HOLES = []


def hole(par, tee, line, half, green, cup, bunkers=(), ponds=(), rings=(), height=14.0, link=True):
    spine = [tee] + list(line) + [green[:2]]

    def far(p):
        return (p[0] * LONG, p[1] * LONG)

    def beside(p, k):
        """A place that keeps its side of the hole's spine: the spine's nearest point goes LONG times as far, and the
        way from there to the place is k times as long."""
        best, q = 1e18, spine[0]
        for i in range(len(spine) - 1):
            (ax, az), (bx, bz) = spine[i], spine[i + 1]
            dx, dz = bx - ax, bz - az
            n = dx * dx + dz * dz
            t = 0.0 if n == 0 else min(1.0, max(0.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / n))
            c = (ax + t * dx, az + t * dz)
            d = math.hypot(p[0] - c[0], p[1] - c[1])
            if d < best:
                best, q = d, c
        return (round(q[0] * LONG + (p[0] - q[0]) * k), round(q[1] * LONG + (p[1] - q[1]) * k))

    def oval_of(e, k):
        return beside(e, k) + (e[2] * k, e[3] * k)

    HOLES.append({"par": par, "tee": far(tee), "line": [far(p) for p in line], "half": half * WIDE,
                  "green": far(green) + (green[2] * WIDE, green[3] * WIDE, green[4], green[5]), "cup": far(cup),
                  "bunkers": [oval_of(b, WIDE) for b in bunkers], "ponds": [oval_of(p, POND) for p in ponds],
                  "rings": [beside(r, WIDE) + (r[2] * WIDE,) for r in rings], "height": height * WIDE,
                  "link": link})


# Hole 1, par 4: a straight opener with a bunker on each side of the landing place.
hole(4, (0, 0), [(0, 90), (20, 420), (0, 700)], 62, (0, 800, 78, 66, 0.012, -0.02), (0, 800),
     bunkers=[(-95, 430, 34, 46), (100, 520, 30, 40), (86, 800, 24, 34)],
     rings=[(10, 260, 62), (10, 560, 62)], height=16.0)
# Hole 2, par 3: over a pond to a green with sand behind it.
hole(3, (420, 840), [(420, 900), (420, 960)], 46, (420, 1260, 72, 60, -0.02, 0.01), (420, 1260),
     bunkers=[(420, 1344, 50, 22), (340, 1240, 22, 34)], ponds=[(420, 1085, 120, 78)],
     rings=[(420, 1080, 85)], height=20.0)
# Hole 3, par 5: a long bend to the right around a pond, with sand at the corner.
hole(5, (800, 1240), [(800, 1160), (790, 900), (860, 680), (1040, 540), (1220, 500)], 64,
     (1340, 500, 70, 76, 0.018, 0.012), (1340, 500),
     bunkers=[(700, 800, 30, 50), (980, 660, 44, 30), (1340, 600, 40, 22)], ponds=[(1010, 780, 100, 84)],
     rings=[(795, 1000, 70), (900, 640, 62), (1180, 505, 62)], height=18.0)
# Hole 4, par 4: a bend to the left. Sand waits on the far side of the corner.
hole(4, (1640, 420), [(1640, 340), (1660, 60), (1560, -150), (1400, -260)], 58,
     (1300, -320, 66, 60, -0.015, -0.015), (1300, -320),
     bunkers=[(1740, -40, 34, 60), (1520, -30, 28, 40), (1300, -230, 44, 20)],
     rings=[(1655, 150, 62), (1480, -210, 62)], height=22.0)
# Hole 5, par 3: an island green. Nothing but sea lies between the tee and the green.
hole(3, (1040, -420), [], 0, (720, -560, 74, 64, 0.02, 0.0), (720, -560),
     bunkers=[(640, -600, 24, 30)], rings=[(880, -490, 95)], height=17.0, link=False)
# Hole 6, par 4: a pond lies across the fairway. Play short of it or over it.
hole(4, (440, -620), [(360, -620), (140, -600), (-140, -560)], 66, (-260, -520, 70, 64, 0.0, 0.022), (-260, -520),
     bunkers=[(-240, -620, 40, 22), (-150, -440, 26, 30)], ponds=[(120, -600, 70, 150)],
     rings=[(250, -610, 62), (-60, -575, 70)], height=15.0)
# Hole 7, par 5: an S through sand on both sides.
hole(5, (-520, -400), [(-520, -320), (-560, -80), (-430, 160), (-540, 400)], 60,
     (-580, 520, 68, 72, -0.012, 0.018), (-580, 520),
     bunkers=[(-660, -120, 30, 56), (-340, 120, 30, 50), (-640, 330, 30, 44), (-490, 540, 22, 40)],
     rings=[(-545, -200, 65), (-470, 80, 62), (-500, 300, 62)], height=19.0)
# Hole 8, par 3: short, to a green that leans hard, with sand all round.
hole(3, (-620, 760), [(-600, 820), (-580, 860)], 40, (-460, 1080, 64, 58, 0.03, -0.01), (-460, 1080),
     bunkers=[(-550, 1060, 22, 40), (-440, 1164, 46, 20), (-370, 1070, 20, 38)],
     rings=[(-540, 930, 75)], height=24.0)
# Hole 9, par 4: the long way home, with the sea on the left of the green.
hole(4, (-360, 1300), [(-300, 1350), (-80, 1520), (160, 1600)], 62, (300, 1640, 74, 62, 0.014, 0.014), (300, 1640),
     bunkers=[(-60, 1420, 40, 30), (120, 1700, 46, 24), (390, 1610, 22, 36)], ponds=[(300, 1760, 90, 50)],
     rings=[(-190, 1440, 62), (60, 1570, 62)], height=18.0)


def clamp(v, lo, hi):
    return lo if v < lo else hi if v > hi else v


def smooth(t):
    t = clamp(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def seg_dist(px, pz, ax, az, bx, bz):
    dx, dz = bx - ax, bz - az
    n = dx * dx + dz * dz
    t = 0.0 if n == 0 else clamp(((px - ax) * dx + (pz - az) * dz) / n, 0.0, 1.0)
    return math.hypot(px - ax - t * dx, pz - az - t * dz)


def line_dist(h, x, z):
    """How far a place is from the hole's fairway line."""
    pts = h["line"]
    if not pts:
        return 1e9
    if len(pts) == 1:
        return math.hypot(x - pts[0][0], z - pts[0][1])
    return min(seg_dist(x, z, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]) for i in range(len(pts) - 1))


def oval(x, z, e):
    """1 at the oval's edge, less inside, more outside."""
    return math.hypot((x - e[0]) / e[2], (z - e[1]) / e[3])


def oval_edge(x, z, e):
    """About how many units a place is outside the oval's edge. Negative inside."""
    return (oval(x, z, e) - 1.0) * min(e[2], e[3])


def spine_dist(h, x, z):
    """How far a place is from the hole's whole spine: the tee, the fairway's line and the green's center. A hole
    without a link has no spine: its tee and its green are islands of their own."""
    if not h["link"]:
        return 1e9
    pts = [h["tee"]] + h["line"] + [h["green"][:2]]
    return min(seg_dist(x, z, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]) for i in range(len(pts) - 1))


def edge(x, z):
    """How far a place is outside the course's land. Negative on land."""
    best = 1e9
    for h in HOLES:
        g = h["green"]
        best = min(best, spine_dist(h, x, z) - h["half"] - MARGIN, oval_edge(x, z, g) - MARGIN,
                   math.hypot(x - h["tee"][0], z - h["tee"][1]) - TEE_LAND)
        for b in h["bunkers"]:
            best = min(best, oval_edge(x, z, b) - 50.0)
    return best


def base(x, z):
    """The rolling ground before the holes shape it."""
    x, z = x / WIDE, z / WIDE
    return WIDE * (5.0 * math.sin(x / 170.0 + 1.0) * math.cos(z / 210.0) + 3.0 * math.sin((x + z) / 97.0))


def height(x, z):
    hgt = 14.0 * WIDE + base(x, z)
    # Each hole pulls the ground near it toward its own height.
    for h in HOLES:
        near = min(spine_dist(h, x, z) - h["half"], oval_edge(x, z, h["green"]),
                   math.hypot(x - h["tee"][0], z - h["tee"][1]) - TEE_HALF)
        w = smooth(1.0 - near / (MARGIN + BEACH))
        hgt += w * (h["height"] - 14.0 * WIDE)
    for h in HOLES:
        g = h["green"]
        plane = h["height"] + 2.0 + g[4] * (x - g[0]) + g[5] * (z - g[1])
        w = smooth((1.7 - oval(x, z, g)) / 0.7)
        hgt += w * (plane - hgt)
        t = math.hypot(x - h["tee"][0], z - h["tee"][1])
        w = smooth((TEE_LAND - t) / (TEE_LAND - TEE_HALF))
        hgt += w * (h["height"] + 3.0 - hgt)
    for h in HOLES:
        for b in h["bunkers"]:
            hgt -= 9.0 * smooth((1.15 - oval(x, z, b)) / 0.5)
        for p in h["ponds"]:
            w = smooth((POND_HIGH - oval(x, z, p)) / (POND_HIGH - POND_LOW))
            hgt += w * (SHORE - 3.0 - hgt)
    e = edge(x, z)
    w = smooth(-e / BEACH)
    return SHORE + (hgt - SHORE) * w


def shade(x, z):
    """Where a place is along the picture's bands: sand, rough, fairway, green."""
    fair, green, sand, tee = 0.0, 0.0, 0.0, 0.0
    for h in HOLES:
        fair = max(fair, clamp(0.5 - (line_dist(h, x, z) - h["half"]) / CELL, 0.0, 1.0))
        green = max(green, clamp(0.5 - oval_edge(x, z, h["green"]) / CELL, 0.0, 1.0))
        t = max(abs(x - h["tee"][0]), abs(z - h["tee"][1])) - TEE_HALF
        tee = max(tee, clamp(0.5 - t / CELL, 0.0, 1.0))
        for p in h["ponds"]:
            fair = min(fair, clamp(0.5 + oval_edge(x, z, p) / CELL - (POND_EDGE - 1.0) * min(p[2], p[3]) / CELL, 0.0, 1.0))
        for b in h["bunkers"]:
            sand = max(sand, clamp(0.5 - oval_edge(x, z, b) / CELL, 0.0, 1.0))
    u = U_ROUGH + 0.25 * max(fair, green, tee) + 0.25 * green
    u += sand * (U_SAND - u)
    return clamp(u, 0.04, 0.96)


# ---- Pictures


def png(width, height, rows):
    """A PNG of 8-bit RGBA rows, with no filter."""
    raw = b"".join(b"\x00" + bytes(row) for row in rows)

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b""))


def speck(x, y):
    """A small whole number from 0 to 4 that changes from texel to texel."""
    return ((x * 7 + y * 13 + (x * y) % 5) * 31 + x * x) % 5


def ground_picture():
    """32 by 32: four bands of 8 texels. From the left: sand, rough, fairway, green. The fairway and the green have
    mowing stripes along v."""
    rows = []
    for y in range(32):
        row = []
        for x in range(32):
            band = x // 8
            n = speck(x, y)
            if band == 0:
                c = (214 + 4 * n, 190 + 4 * n, 128 + 3 * n)
            elif band == 1:
                c = (38 + 5 * n, 104 + 7 * n, 34 + 3 * n)
            elif band == 2:
                stripe = 14 if y < 16 else 0
                c = (70 + stripe + 2 * n, 158 + stripe + 3 * n, 52 + n)
            else:
                stripe = 10 if (y // 8) % 2 == 0 else 0
                c = (118 + stripe + n, 204 + stripe + 2 * n, 84 + n)
            row.extend((c[0], c[1], c[2], 255))
        rows.append(row)
    return png(32, 32, rows)


def flat_picture(color, size=8, dark=10):
    rows = []
    for y in range(size):
        row = []
        for x in range(size):
            d = dark if (x + y) % 2 else 0
            row.extend((max(0, color[0] - d), max(0, color[1] - d), max(0, color[2] - d), 255))
        rows.append(row)
    return png(size, size, rows)


# ---- Meshes


class Mesh:
    """Triangles with a position, a normal and a texture coordinate at each corner, in groups by material."""

    def __init__(self):
        self.pos, self.nrm, self.uv = [], [], []
        self.groups = {}

    def tri(self, material, a, b, c, ta, tb, tc):
        ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
        vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        n = (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
        length = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2)
        if length < 1e-9:
            return
        n = (n[0] / length, n[1] / length, n[2] / length)
        first = len(self.pos)
        self.pos += [a, b, c]
        self.nrm += [n, n, n]
        self.uv += [ta, tb, tc]
        self.groups.setdefault(material, []).extend((first, first + 1, first + 2))

    def quad(self, material, a, b, c, d, ta, tb, tc, td):
        self.tri(material, a, b, c, ta, tb, tc)
        self.tri(material, a, c, d, ta, tc, td)


def write_gltf(name, mesh, materials):
    """materials: a list of (name, PNG bytes), in the order of the mesh's groups' numbers."""
    n = len(mesh.pos)
    blob = b"".join(struct.pack("<3f", *p) for p in mesh.pos)
    blob += b"".join(struct.pack("<3f", *p) for p in mesh.nrm)
    blob += b"".join(struct.pack("<2f", *p) for p in mesh.uv)
    views = [
        {"buffer": 0, "byteOffset": 0, "byteLength": 12 * n, "target": 34962},
        {"buffer": 0, "byteOffset": 12 * n, "byteLength": 12 * n, "target": 34962},
        {"buffer": 0, "byteOffset": 24 * n, "byteLength": 8 * n, "target": 34962},
    ]
    lo = [min(p[a] for p in mesh.pos) for a in range(3)]
    hi = [max(p[a] for p in mesh.pos) for a in range(3)]
    accessors = [
        {"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3", "min": lo, "max": hi},
        {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"},
        {"bufferView": 2, "componentType": 5126, "count": n, "type": "VEC2"},
    ]
    primitives = []
    for material in sorted(mesh.groups):
        idx = mesh.groups[material]
        while len(blob) % 4:
            blob += b"\x00"
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": 4 * len(idx), "target": 34963})
        blob += b"".join(struct.pack("<I", i) for i in idx)
        accessors.append({"bufferView": len(views) - 1, "componentType": 5125, "count": len(idx), "type": "SCALAR"})
        primitives.append({"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                           "indices": len(accessors) - 1, "material": material})
    doc = {
        "asset": {"version": "2.0", "generator": "make_course.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": name, "mesh": 0}],
        "meshes": [{"name": name, "primitives": primitives}],
        "materials": [{"name": m[0], "pbrMetallicRoughness": {"baseColorTexture": {"index": i}}}
                      for i, m in enumerate(materials)],
        "textures": [{"source": i, "sampler": 0} for i in range(len(materials))],
        "samplers": [{"magFilter": 9728, "minFilter": 9728, "wrapS": 10497, "wrapT": 10497}],
        "images": [{"uri": "data:image/png;base64," + base64.b64encode(m[1]).decode()} for m in materials],
        "buffers": [{"byteLength": len(blob),
                     "uri": "data:application/octet-stream;base64," + base64.b64encode(blob).decode()}],
        "bufferViews": views,
        "accessors": accessors,
    }
    with open(os.path.join(HERE, name + ".gltf"), "w", newline="\n") as f:
        json.dump(doc, f, separators=(",", ":"))
        f.write("\n")
    return len(mesh.pos) // 3


def cup_cells():
    """The grid squares that each cup's pit takes the place of: the four around the cup's grid corner."""
    taken = {}
    for k, h in enumerate(HOLES):
        ix, iz = round(h["cup"][0] / CELL), round(h["cup"][1] / CELL)
        for dx in (-1, 0):
            for dz in (-1, 0):
                taken[(ix + dx, iz + dz)] = k
    return taken


# The level tool cuts a model with more triangles than this. The course's pieces stay under it.
MOST_TRIANGLES = 1500
PIECE = 1000.0


def owner(x, z):
    """Which piece of the ground a square belongs to: the hole that is nearest, and a square of PIECE units."""
    def way(h):
        return min(spine_dist(h, x, z) - h["half"], oval_edge(x, z, h["green"]),
                   math.hypot(x - h["tee"][0], z - h["tee"][1]) - TEE_HALF)
    k = min(range(len(HOLES)), key=lambda i: (way(HOLES[i]), i))
    return k, int((x + PIECE / 2) // PIECE), int((z + PIECE / 2) // PIECE)


def course_meshes():
    """The ground's pieces. The game draws a model's points at whole numbers from the middle of its box, cut toward
    the middle. Two pieces meet without a crack only where their shared points and their middles are whole numbers."""
    xs = [p[0] for h in HOLES for p in [h["tee"]] + h["line"] + [h["green"][:2]]]
    zs = [p[1] for h in HOLES for p in [h["tee"]] + h["line"] + [h["green"][:2]]]
    pad = 520
    ix0, ix1 = int((min(xs) - pad) // CELL), int((max(xs) + pad) // CELL)
    iz0, iz1 = int((min(zs) - pad) // CELL), int((max(zs) + pad) // CELL)
    taken = cup_cells()
    heights, shades, edges = {}, {}, {}
    for ix in range(ix0, ix1 + 1):
        for iz in range(iz0, iz1 + 1):
            x, z = ix * CELL, iz * CELL
            heights[ix, iz], shades[ix, iz], edges[ix, iz] = height(x, z), shade(x, z), edge(x, z)
    squares, pieces = {}, {}
    for ix in range(ix0, ix1):
        for iz in range(iz0, iz1):
            # A square wholly past the shore is sea.
            if min(edges[ix, iz], edges[ix, iz + 1], edges[ix + 1, iz + 1], edges[ix + 1, iz]) <= 0.0:
                h = taken.get((ix, iz))
                piece = owner((ix + 0.5) * CELL, (iz + 0.5) * CELL) if h is None else owner(*HOLES[h]["cup"])
                squares[ix, iz] = piece
                for c in ((ix, iz), (ix, iz + 1), (ix + 1, iz + 1), (ix + 1, iz)):
                    pieces.setdefault(c, set()).add(piece)
    for c, near in pieces.items():
        if len(near) > 1:
            heights[c] = float(round(heights[c]))
    for piece in sorted(set(squares.values())):
        mine = sorted(c for c in pieces if piece in pieces[c])
        top = max(heights[c] for c in mine)
        # The lowest point of the piece's own, under the sea, sets the height of the box's middle.
        low = min((c for c in mine if len(pieces[c]) == 1), key=lambda c: (heights[c], c))
        bottom = min(heights[c] for c in mine)
        heights[low] = 2.0 * math.floor((bottom + top) / 2.0) - top

    def corner(ix, iz):
        return (ix * CELL, heights[ix, iz], iz * CELL), shades[ix, iz]

    meshes = {}
    for ix in range(ix0, ix1):
        for iz in range(iz0, iz1):
            if (ix, iz) in taken or (ix, iz) not in squares:
                continue
            pa, ua = corner(ix, iz)
            pb, ub = corner(ix, iz + 1)
            pc, uc = corner(ix + 1, iz + 1)
            pd, ud = corner(ix + 1, iz)
            v0, v1 = stripe(iz), stripe(iz + 1)
            meshes.setdefault(squares[ix, iz], Mesh()).quad(0, pa, pb, pc, pd, (ua, v0), (ub, v1), (uc, v1), (ud, v0))
    for h in HOLES:
        cup_pit(meshes[owner(*h["cup"])], h, heights)
    for mesh in meshes.values():
        assert len(mesh.pos) // 3 <= MOST_TRIANGLES
        for a in range(3):
            middle = (min(p[a] for p in mesh.pos) + max(p[a] for p in mesh.pos)) / 2
            assert abs(middle - round(middle)) < 1e-6
    return [meshes[k] for k in sorted(meshes)]


def stripe(row):
    """The picture's v at a place along z, in grid squares. It goes back and forth from row to row, so each corner
    has one v and the picture never wraps."""
    t = row % 2
    return 0.25 + 0.5 * (t if t <= 1 else 2 - t)


def cup_pit(mesh, h, heights):
    """The green around a cup, with the pit: the ground from the corners of the square of four grid squares in to
    the pit's rim, the pit's wall and its floor."""
    ix, iz = round(h["cup"][0] / CELL), round(h["cup"][1] / CELL)
    cx, cz = ix * CELL, iz * CELL
    outer, inner, low = [], [], []
    # Eight places around the square, from its corner at low x and low z, with the grid's own corners.
    steps = [(-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1), (1, 0), (1, -1), (0, -1)]
    for dx, dz in steps:
        x, z = cx + dx * CELL, cz + dz * CELL
        # Only the square's corners are points of the ground: the squares beside it have no point between them.
        outer.append((x, heights[ix + dx, iz + dz], z) if dx != 0 and dz != 0 else None)
        n = math.hypot(dx, dz)
        x, z = cx + dx / n * CUP_RADIUS, cz + dz / n * CUP_RADIUS
        y = height(x, z)
        inner.append((x, y, z))
        low.append((x, height(cx, cz) - CUP_DEPTH, z))

    def uv(p):
        # A point has one place in the picture, the same for the squares beside the pit.
        return shade(p[0], p[2]), stripe(p[2] / CELL)

    for i in range(8):
        j = (i + 1) % 8
        if i % 2 == 0:
            a, b, k = outer[i], outer[(i + 2) % 8], (i + 2) % 8
            mesh.tri(0, a, b, inner[j], uv(a), uv(b), uv(inner[j]))
            mesh.tri(0, a, inner[j], inner[i], uv(a), uv(inner[j]), uv(inner[i]))
            mesh.tri(0, b, inner[k], inner[j], uv(b), uv(inner[k]), uv(inner[j]))
        # The wall faces the pit's middle.
        mesh.quad(1, inner[i], inner[j], low[j], low[i], (0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
        mesh.tri(1, low[i], low[j], (cx, low[i][1], cz), (0.0, 0.0), (1.0, 0.0), (0.5, 1.0))


def box(mesh, material, lo, hi):
    x0, y0, z0 = lo
    x1, y1, z1 = hi
    t = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
    mesh.quad(material, (x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0), *t)
    mesh.quad(material, (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), *t)
    mesh.quad(material, (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1), *t)
    mesh.quad(material, (x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0), *t)
    mesh.quad(material, (x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1), *t)
    mesh.quad(material, (x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0), *t)


def pin_mesh():
    """A pole 110 units high with a flag at its top. Its foot is at the origin. The game draws points at whole numbers
    from the middle of the model's box, so every corner and the middle are whole numbers. The flag is thick at the pole,
    and shows from its end too."""
    mesh = Mesh()
    box(mesh, 0, (-1.0, -CUP_DEPTH, -1.0), (1.0, 110.0, 1.0))
    t = ((0.0, 0.0), (1.0, 0.5), (0.0, 1.0))
    top, low, left, right, tip = ((1.0, 110.0, 0.0), (1.0, 80.0, 0.0), (1.0, 95.0, -7.0), (1.0, 95.0, 7.0),
                                  (45.0, 95.0, 0.0))
    for a, b in ((top, right), (right, low), (low, left), (left, top)):
        mesh.tri(1, a, b, tip, *t)
        mesh.tri(1, b, a, (1.0, 95.0, 0.0), *t)
    return mesh


def flat_ring(mesh, material, inner, outer, y, sides=12):
    """A flat ring seen from above and from below."""
    for i in range(sides):
        a0, a1 = 2 * math.pi * i / sides, 2 * math.pi * (i + 1) / sides
        p = [(math.sin(a0) * inner, y, math.cos(a0) * inner), (math.sin(a0) * outer, y, math.cos(a0) * outer),
             (math.sin(a1) * outer, y, math.cos(a1) * outer), (math.sin(a1) * inner, y, math.cos(a1) * inner)]
        t = ((0.0, 0.0), (0.0, 1.0), (1.0, 1.0), (1.0, 0.0))
        mesh.quad(material, p[0], p[1], p[2], p[3], *t)
        mesh.quad(material, p[3], p[2], p[1], p[0], t[3], t[2], t[1], t[0])


def mark_mesh():
    """The aim marker: two flat rings and a small pole, at the place a shot is aimed at."""
    mesh = Mesh()
    flat_ring(mesh, 0, 34.0, 44.0, 2.0)
    flat_ring(mesh, 0, 6.0, 14.0, 2.0)
    box(mesh, 0, (-1.0, 0.0, -1.0), (1.0, 60.0, 1.0))
    return mesh


def hoop_mesh(k):
    """The ring of the ring challenge: a hoop that stands upright. Hoop k faces along k eighths of a turn from z."""
    mesh = Mesh()
    sides, r0, r1, w = 12, RING_RADIUS, RING_RADIUS + 10.0, 5.0
    t = ((0.0, 0.0), (0.0, 1.0), (1.0, 1.0), (1.0, 0.0))
    n = k * math.pi / 4
    for i in range(sides):
        a0, a1 = 2 * math.pi * i / sides, 2 * math.pi * (i + 1) / sides

        def at(a, r, d):
            u, y = math.sin(a) * r, math.cos(a) * r
            return (u * math.cos(n) + d * math.sin(n), y, -u * math.sin(n) + d * math.cos(n))

        mesh.quad(0, at(a0, r0, w), at(a0, r1, w), at(a1, r1, w), at(a1, r0, w), *t)
        mesh.quad(0, at(a1, r0, -w), at(a1, r1, -w), at(a0, r1, -w), at(a0, r0, -w), *t)
        mesh.quad(0, at(a0, r1, w), at(a0, r1, -w), at(a1, r1, -w), at(a1, r1, w), *t)
        mesh.quad(0, at(a1, r0, w), at(a1, r0, -w), at(a0, r0, -w), at(a0, r0, w), *t)
        # The same faces seen from the other side.
        mesh.quad(0, at(a1, r0, w), at(a1, r1, w), at(a0, r1, w), at(a0, r0, w), *t)
        mesh.quad(0, at(a0, r0, -w), at(a0, r1, -w), at(a1, r1, -w), at(a1, r0, -w), *t)
    return mesh


def ring_facing(h, r):
    """Which of the four hoops faces the way of play at a ring's place."""
    pts = [h["tee"]] + h["line"] + [h["cup"]]
    best, k = 1e9, 0
    for i in range(len(pts) - 1):
        d = seg_dist(r[0], r[1], pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])
        if d < best:
            best = d
            a = math.atan2(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1])
            k = int(round(a / (math.pi / 4))) % 4
    return k


# ---- The rows for the script


def lua_number(v):
    return ("%.3f" % v).rstrip("0").rstrip(".")


def lua_list(values):
    return "{" + ", ".join(lua_number(v) for v in values) + "}"


def write_lua():
    # A model's own origin is the middle of its box. The script moves the marker by its foot.
    mark = mark_mesh()
    off = [(min(p[a] for p in mark.pos) + max(p[a] for p in mark.pos)) / 2 for a in range(3)]
    lines = ["-- Made by course/make_course.py. Do not change these rows by hand.",
             "local WATER, CUP_RADIUS, CUP_DEPTH, POND_EDGE = %s, %s, %s, %s" % (
                 lua_number(WATER), lua_number(CUP_RADIUS), lua_number(CUP_DEPTH), lua_number(POND_EDGE)),
             "local LONG, WIDE, TEE_HALF, RING_RADIUS = %s, %s, %s, %s" % (
                 lua_number(LONG), lua_number(WIDE), lua_number(TEE_HALF), lua_number(RING_RADIUS)),
             "local MARK, MARK_OFF = %d, %s" % (MARK, lua_list(off)),
             "local HOLES = {"]
    ring = 0
    for h in HOLES:
        cx, cz = round(h["cup"][0] / CELL) * CELL, round(h["cup"][1] / CELL) * CELL
        tee_y = height(h["tee"][0], h["tee"][1])
        lines.append("  {par = %d, half = %s," % (h["par"], lua_number(h["half"])))
        lines.append("   tee = %s, cup = %s," % (lua_list((h["tee"][0], tee_y, h["tee"][1])),
                                                 lua_list((cx, height(cx, cz), cz))))
        lines.append("   line = {%s}," % ", ".join(lua_list(p) for p in h["line"]))
        lines.append("   green = %s," % lua_list(h["green"][:4]))
        lines.append("   bunkers = {%s}," % ", ".join(lua_list(b) for b in h["bunkers"]))
        lines.append("   ponds = {%s}," % ", ".join(lua_list(p) for p in h["ponds"]))
        rows = []
        for r in h["rings"]:
            # A ring's place, and its platform's tag.
            rows.append(lua_list((r[0], height(r[0], r[1]) + r[2], r[1], RING + ring)))
            ring += 1
        lines.append("   rings = {%s}}," % ", ".join(rows))
    lines.append("}")
    with open(os.path.join(HERE, "holes.lua"), "w", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    ground = [("ground", ground_picture()), ("cup", flat_picture((40, 34, 30)))]
    for k, mesh in enumerate(course_meshes()):
        print("course%d.gltf: %d triangles" % (k, write_gltf("course%d" % k, mesh, ground)))
    write_gltf("pin", pin_mesh(), [("pole", flat_picture((236, 236, 224), dark=0)),
                                   ("flag", flat_picture((226, 40, 44), dark=0))])
    write_gltf("mark", mark_mesh(), [("mark", flat_picture((255, 226, 40), dark=0))])
    for k in range(4):
        write_gltf("ring%d" % k, hoop_mesh(k), [("ring%d" % k, flat_picture((255, 150, 30), dark=0))])
    write_lua()


if __name__ == "__main__":
    main()
