"""Decor for the Xuyên Việt levels (Hà Nội, Huế, Đà Nẵng, Hội An, Sài Gòn).

gen_env.py builds these together with the other props. To rebuild only some of them:
    python3 tools/art/gen_env.py tube_house0 loco ...
Everything stands on y=0 with the front toward +Z. The landmarks are toy-sized miniatures: the
camera only sees about five units behind the kitchen.
"""
import math
import random

import numpy as np

from artkit import (GLOW, MATTE, METAL, SATIN, WET, Mesh, cyl, ellipsoid, lathe, prism, rbox, text, torus,
                    tube)
from gen_env import FONT, awning, leaf, sign

TAU = math.tau


def box(x, y, z, sx, sy, sz, colour, mat=MATTE, ao=0.14, r=0.012):
    return rbox(x, y, z, sx, sy, sz, r, 1).paint(colour, mat, ao)


def ball(x, y, z, rx, ry, rz, colour, mat=MATTE, ao=0.2, seg=7, rings=4):
    return ellipsoid(x, y, z, rx, ry, rz, seg=seg, rings=rings).paint(colour, mat, ao)


def arch(x, y, z, w, h, colour, depth=0.03, mat=MATTE):
    """Flat round-topped opening standing on (x, y) with its face at z + depth."""
    r = w / 2
    pts = [(x - r, -y), (x + r, -y)]
    for k in range(9):
        a = math.pi * k / 8
        pts.append((x + r * math.cos(a), -(y + h - r + r * math.sin(a))))
    return prism(pts, z, z + depth).rot(rx=90).paint(colour, mat, ao=0)


def _surface(points, rows, cols):
    """Grid of points to a mesh with upward normals."""
    p = np.array(points).reshape(rows, cols, 3)
    du = np.gradient(p, axis=1)
    dv = np.gradient(p, axis=0)
    n = np.cross(du, dv).reshape(-1, 3)
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    n[n[:, 1] < 0] *= -1
    idx = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            a = r * cols + c
            idx += [(a, a + 1, a + cols + 1), (a, a + cols + 1, a + cols)]
    return Mesh(p.reshape(-1, 3), n, idx)


def roof(cx, y, cz, w, d, h, colour, lift=0.0, hip=0.0, ribs=0.2, ridge=None, gable=None):
    """Tiled roof with its ridge along X. lift turns the corners up, hip pulls the ridge ends in."""
    cols, rows = 11, 5
    ridge = ridge or colour
    parts = []
    dark = np.array([int(colour[i:i + 2], 16) / 255.0 for i in (1, 3, 5)])

    def point(u, v, s):
        x = cx + u * w / 2 * (1.0 - hip * v)
        yy = y + h * v ** 1.35 + lift * abs(u) ** 3 * (1.0 - v) ** 1.5
        return (x, yy, cz + s * d / 2 * (1.0 - v))

    us = [-1 + 2 * c / (cols - 1) for c in range(cols)]
    vs = [r / (rows - 1) for r in range(rows)]
    for s in (-1, 1):
        parts.append(_surface([point(u, v, s) for v in vs for u in us], rows, cols).paint(colour, SATIN, ao=0.22))
        eave = [point(u, 0, s) for u in us]
        parts.append(tube(eave, 0.028, 6).paint(dark * 0.72, SATIN))
        n = max(int(w / ribs), 2) if ribs else 0
        for i in range(n + 1):
            u = -0.97 + 1.94 * i / max(n, 1)
            line = [np.array(point(u, v, s)) + (0, 0.012, 0) for v in (0, 0.33, 0.66, 1)]
            parts.append(tube(line, 0.022, 4, caps=False).paint(dark * 0.86, SATIN))
    parts.append(tube([np.array(point(u, 1, 1)) + (0, 0.025 + lift * 0.7 * abs(u) ** 3, 0) for u in us], 0.05, 6)
                 .paint(ridge, SATIN))
    for e in (-1, 1):
        a, b, t = point(e, 0, 1), point(e, 0, -1), point(e, 1, 1)
        if hip > 0:
            a, b, t = np.array(a), np.array(b), np.array(t)
            nn = np.cross(b - a, t - a)
            nn /= np.linalg.norm(nn)
            if nn[0] * e < 0:
                nn = -nn
            parts.append(Mesh([a, b, t], [nn] * 3, [(0, 1, 2)]).paint(colour, SATIN, ao=0.2))
            for p in (a, b):
                parts.append(tube([p, t], 0.035, 5).paint(ridge, SATIN))
        else:
            parts.append(Mesh([a, b, t], [(e, 0, 0)] * 3, [(0, 1, 2)]).paint(gable or colour, ao=0.1))
    return parts


def plant_pot(x, y, z, r=0.09, green="#4d8f4a", flower=None, seed=1):
    rnd = random.Random(seed)
    parts = [cyl(x, y + r * 0.6, z, r * 0.75, r * 1.2, 8, 0.01).paint("#a8603f", ao=0.3)]
    for _ in range(3):
        parts.append(ball(x + rnd.uniform(-r, r) * 0.6, y + r * (1.3 + rnd.random()), z + rnd.uniform(-r, r) * 0.6,
                          r * 0.95, r * 0.8, r * 0.95, green, ao=0.35, seg=6, rings=3))
    if flower:
        for _ in range(5):
            parts.append(ball(x + rnd.uniform(-r, r), y + r * (1.7 + rnd.random() * 0.8), z + r * 0.6 + rnd.uniform(-0.02, 0.04),
                              0.045, 0.035, 0.04, flower, SATIN, 0, 5, 3))
    return parts


def shutters(x, y, z, w, h, frame, glass="#5a5045", lit=False):
    """Small window with two louvred shutters folded open, centred on (x, y)."""
    parts = [box(x, y, z, w + 0.06, h + 0.06, 0.03, "#efe6d2"),
             box(x, y, z + 0.012, w, h, 0.025, "#ffcf82" if lit else glass, GLOW if lit else SATIN, 0.3),
             box(x, y, z + 0.03, 0.025, h, 0.012, frame),
             box(x, y - h / 2 - 0.035, z + 0.04, w + 0.14, 0.05, 0.1, "#cdbfa6")]
    for s in (-1, 1):
        sx = x + s * (w / 2 + w * 0.2)
        parts.append(box(sx, y, z + 0.035, w * 0.34, h, 0.03, frame, SATIN))
        for k in range(4):
            parts.append(box(sx, y - h * 0.36 + k * h * 0.24, z + 0.055, w * 0.24, h * 0.09, 0.012, "#2f4f44" if frame.startswith("#3") else "#6d4330"))
    return parts


def rail(x0, x1, y, z, colour, step=0.13, h=0.22):
    """Balcony railing along X."""
    parts = [box((x0 + x1) / 2, y + h, z, x1 - x0, 0.035, 0.04, colour, SATIN),
             box((x0 + x1) / 2, y + 0.02, z, x1 - x0, 0.03, 0.035, colour)]
    n = max(int((x1 - x0) / step), 1)
    for i in range(n + 1):
        parts.append(box(x0 + (x1 - x0) * i / n, y + h / 2, z, 0.018, h, 0.018, colour))
    return parts


# ---- Hà Nội -----------------------------------------------------------------

def tube_house(variant):
    """Narrow old-quarter shop house, about 1.3 wide and 1.7 to 2.1 tall."""
    wall, trim, shut, tile, w, h = [
        ("#d9b77a", "#8d6b48", "#3f6b5a", "#a35a44", 1.34, 1.82),
        ("#a9bfae", "#5f7a6c", "#7a4a36", "#75655f", 1.14, 2.05),
        ("#d7a58c", "#8a5f50", "#3f6472", "#a8604a", 1.42, 1.62),
        ("#c9c2ae", "#716a5c", "#3f6b5a", "#6c7471", 1.2, 1.92),
    ][variant]
    g = 0.78
    parts = [box(0, h / 2, -0.35, w, h, 0.7, wall, ao=0.2),
             box(0, g / 2, 0.012, w - 0.16, g - 0.06, 0.02, "#3d3029", ao=0.4),
             box(0, g + 0.03, 0.1, w + 0.02, 0.07, 0.22, trim),
             box(0, h + 0.02, 0.02, w + 0.08, 0.08, 0.1, trim)]
    # open shop front: folding doors at the sides, goods on shelves inside
    for s in (-1, 1):
        parts.append(box(s * (w / 2 - 0.16), g / 2 - 0.02, 0.035, 0.16, g - 0.12, 0.025, shut, SATIN))
    rnd = random.Random(variant + 20)
    for i in range(7):
        parts.append(box(-w * 0.27 + i * w * 0.09, 0.42, 0.04, 0.06, rnd.uniform(0.08, 0.16), 0.04,
                         rnd.choice(("#c7913f", "#a84a3c", "#5d8a62", "#d8cfae")), SATIN))
    parts += [m.move(0, g + 0.02, 0.02) for m in awning(w - 0.12, ["#a8524a", "#4f7d6c", "#c29446", "#5a7896"][variant],
                                                       "#e3d8be", 0.34)]
    # balcony floor
    y = g + 0.24
    parts.append(box(0, y - 0.04, 0.16, w - 0.04, 0.07, 0.34, trim))
    parts += rail(-w / 2 + 0.06, w / 2 - 0.06, y, 0.3, "#3b4442")
    wy = y + 0.36
    if variant % 2 == 0:
        for s in (-1, 1):
            parts += shutters(s * w * 0.23, wy, 0.005, w * 0.2, 0.5, shut)
    else:
        parts += shutters(0, wy, 0.005, w * 0.34, 0.54, shut)
    parts += plant_pot(-w * 0.34, y, 0.2, 0.075, flower="#e0708a" if variant != 1 else None, seed=variant)
    parts += plant_pot(w * 0.34, y, 0.2, 0.065, green="#6a9a4c", seed=variant + 3)
    if h > 1.75:
        parts.append(box(0, h - 0.13, 0.02, w * 0.5, 0.12, 0.03, trim))
    parts += roof(0, h + 0.05, -0.3, w + 0.14, 0.86, 0.36, tile, ribs=0.15, gable=wall)
    return parts


def speaker_pole():
    parts = [cyl(0, 1.15, 0, 0.065, 2.3, 9, 0.015, r_top=0.05).paint("#8d8a84", ao=0.3),
             box(0, 1.86, 0, 0.44, 0.05, 0.05, "#3a3d42")]
    for s, y in ((-1, 2.12), (1, 1.92)):
        horn = lathe([(0, 0), (0.05, 0), (0.055, 0.1), (0.11, 0.2), (0.19, 0.27), (0.17, 0.275), (0.09, 0.2), (0, 0.18)], 14)
        parts.append(horn.rot(rz=-s * 90).rot(ry=-s * 25).move(s * 0.06, y, 0.02).paint("#c8ccc6", METAL))
        parts.append(ball(s * 0.05, y, 0.0, 0.07, 0.07, 0.07, "#4d5258", METAL))
    for i in range(4):
        parts.append(torus(0, 1.55 + i * 0.05, 0, 0.09, 0.009, seg=12, sides=4).paint("#24252a"))
    return parts


def _wheel(x, r, z=0.0, colour="#2e2f34"):
    parts = [torus(0, 0, 0, r, 0.028, seg=22, sides=6).rot(rx=90).move(x, r + 0.03, z).paint(colour),
             cyl(0, 0, 0, 0.03, 0.06, 8, 0.01).rot(rx=90).move(x, r + 0.03, z).paint("#c7ccd0", METAL)]
    for k in range(5):
        a = math.pi * k / 5
        d = np.array((math.cos(a), math.sin(a), 0)) * (r - 0.01)
        c = np.array((x, r + 0.03, z))
        parts.append(tube([c - d, c + d], 0.006, 4).paint("#c7ccd0", METAL))
    return parts


def flower_bike():
    """Bicycle carrying a big basket of flowers, side on."""
    teal = "#3d6e70"
    parts = _wheel(-0.42, 0.25) + _wheel(0.46, 0.25)
    for a, b in (((-0.42, 0.28), (-0.05, 0.28)), ((-0.05, 0.28), (-0.18, 0.66)), ((-0.42, 0.28), (-0.18, 0.62)),
                 ((-0.05, 0.28), (0.32, 0.64)), ((-0.16, 0.6), (0.32, 0.66)), ((0.46, 0.28), (0.3, 0.8)),
                 ((0.3, 0.8), (0.3, 0.86))):
        parts.append(tube([(a[0], a[1], 0), (b[0], b[1], 0)], 0.02, 6).paint(teal, SATIN))
    parts.append(box(-0.2, 0.69, 0, 0.18, 0.05, 0.09, "#5a3a2a", SATIN, r=0.02))
    parts.append(tube([(0.3, 0.86, -0.16), (0.3, 0.86, 0.16)], 0.016, 6).paint("#3a3d42", METAL))
    rnd = random.Random(31)
    for bx, by, r in ((-0.5, 0.6, 0.27), (0.5, 0.66, 0.17)):
        parts.append(lathe([(0, 0), (r * 0.7, 0), (r, r * 0.6), (r * 0.9, r * 0.66), (0, r * 0.5)], 14)
                     .move(bx, by, 0).paint("#b8904e", ao=0.3))
        for _ in range(int(r * 80)):
            a, d = rnd.uniform(0, TAU), rnd.random() ** 0.6 * r * 0.95
            x, z = bx + math.cos(a) * d, math.sin(a) * d * 0.8
            yy = by + r * 0.75 + (r - d) * 0.9 + rnd.uniform(-0.03, 0.05)
            parts.append(ball(x, yy - 0.05, z, 0.05, 0.035, 0.05, "#4f8a4a", ao=0.3, seg=5, rings=3))
            c = rnd.choice(("#f4f1e4", "#f4f1e4", "#f2bf3c", "#e2739a", "#a97ac4", "#e8584a"))
            parts.append(ball(x, yy, z, 0.06, 0.038, 0.06, c, SATIN, 0, 6, 3))
            parts.append(ball(x, yy + 0.028, z, 0.022, 0.016, 0.022, "#e8a82a", SATIN, 0, 4, 3))
    return parts


def loco():
    """Front of a small diesel locomotive, nose toward +Z."""
    red, cream = "#a8443a", "#e8d9a8"
    parts = [box(0, 0.3, 0, 1.3, 0.22, 2.4, "#33373e", SATIN, r=0.04),
             rbox(0, 0.86, -0.35, 1.26, 0.92, 1.7, 0.14, 2).paint(red, SATIN, ao=0.25),
             rbox(0, 0.66, 0.78, 1.1, 0.52, 0.66, 0.16, 2).paint(red, SATIN, ao=0.25),
             box(0, 0.66, -0.35, 1.28, 0.12, 1.72, cream, SATIN),
             box(0, 0.66, 0.79, 1.12, 0.12, 0.66, cream, SATIN),
             rbox(0, 1.36, -0.38, 1.16, 0.1, 1.66, 0.04, 1).paint("#4a4e56", SATIN),
             box(0, 0.22, 1.24, 1.36, 0.14, 0.12, "#e0b23a", SATIN, r=0.03)]
    for s in (-1, 1):
        parts.append(box(s * 0.3, 1.07, 0.512, 0.44, 0.3, 0.02, "#bfe0ea", WET, 0.2))
        parts.append(ball(s * 0.34, 0.48, 1.11, 0.085, 0.085, 0.04, "#fff1b8", GLOW, 0))
        parts.append(ball(s * 0.45, 0.3, 1.32, 0.09, 0.09, 0.07, "#9aa1a8", METAL))
        for k in range(5):
            parts.append(box(s * 0.56 - s * 0.06 * k, 0.12, 1.24, 0.03, 0.16, 0.04, "#2b2e34"))
        for z in (-0.95, -0.35, 0.65):
            parts.append(cyl(0, 0, 0, 0.17, 0.08, 14, 0.02).rot(rz=90).move(s * 0.55, 0.19, z).paint("#24262c", METAL))
        for z in (-0.95, -0.5):
            parts.append(box(s * 0.635, 1.02, z, 0.015, 0.3, 0.3, "#bfe0ea", WET))
    parts.append(ball(0, 1.45, 0.4, 0.09, 0.08, 0.09, "#fff1b8", GLOW, 0))
    parts.append(cyl(0.25, 1.5, -0.7, 0.11, 0.22, 10, 0.03).paint("#2f3238", METAL))
    return parts


def rail_track():
    """Two metres of track running along Z."""
    parts = [box(0, -0.005, 0, 1.36, 0.02, 2.0, "#6d6862", r=0.0)]
    for i in range(7):
        parts.append(box(0, 0.025, -0.86 + i * 0.286, 1.24, 0.045, 0.13, "#5b4436"))
    for s in (-1, 1):
        parts.append(box(s * 0.44, 0.075, 0, 0.06, 0.06, 2.0, "#a7adb4", METAL, r=0.012))
    rnd = random.Random(9)
    for _ in range(14):
        parts.append(ball(rnd.uniform(-0.66, 0.66), 0.01, rnd.uniform(-0.98, 0.98), 0.04, 0.025, 0.035,
                          rnd.choice(("#8d877e", "#a49d92", "#77716a")), seg=6, rings=4))
    return parts


def shoulder_pole():
    """Street vendor's carrying pole with two baskets and a conical hat (gánh hàng rong)."""
    parts = [tube([(-0.62, 0.62, 0), (-0.3, 0.72, 0), (0.3, 0.72, 0), (0.62, 0.62, 0)], 0.022, 6).paint("#c49a54", SATIN)]
    rnd = random.Random(33)
    for s, goods in ((-1, ("#e8a82a", "#d9603c")), (1, ("#8aa83c", "#f0e0b0"))):
        parts.append(lathe([(0, 0.04), (0.2, 0.04), (0.28, 0.18), (0.25, 0.19), (0, 0.15)], 14).move(s * 0.62, 0, 0)
                     .paint("#a9834c", ao=0.3))
        for a in (0.5, 2.6, 4.7):
            parts.append(tube([(s * 0.62 + math.cos(a) * 0.26, 0.18, math.sin(a) * 0.26), (s * 0.62, 0.62, 0)], 0.008, 4)
                         .paint("#8a6a3c"))
        for _ in range(14):
            a, d = rnd.uniform(0, TAU), rnd.random() ** 0.5 * 0.19
            parts.append(ball(s * 0.62 + math.cos(a) * d, 0.2 + (0.2 - d) * 0.4, math.sin(a) * d, 0.065, 0.055, 0.065,
                              rnd.choice(goods), SATIN, 0.2, 6, 3))
    parts += conical_hat(0.1, 0.02, 0.28, 0.23, 8, "#c4472f")
    return parts


# ---- Huế --------------------------------------------------------------------

BRICK, BRICK_D, STONE, GOLD, PURPLE = "#b3735a", "#8e5646", "#cbb893", "#e2a93a", "#6b4a8c"


def _bricks(x0, x1, y0, y1, z, seed):
    rnd = random.Random(seed)
    parts = []
    for _ in range(int((x1 - x0) * (y1 - y0) * 16)):
        parts.append(box(rnd.uniform(x0 + 0.1, x1 - 0.1), rnd.uniform(y0 + 0.04, y1 - 0.04), z, 0.17, 0.065, 0.012,
                         rnd.choice((BRICK_D, "#c4866a", "#9d6450"))))
    return parts


def citadel_wall():
    """Two metres of the old brick wall with merlons."""
    parts = [box(0, 0.42, -0.2, 2.02, 0.84, 0.4, BRICK, ao=0.3),
             box(0, 0.06, 0.02, 2.02, 0.14, 0.06, "#77806a"),
             box(0, 0.88, -0.2, 2.04, 0.09, 0.48, STONE)]
    for i in range(5):
        parts.append(box(-0.8 + i * 0.4, 1.0, -0.02, 0.24, 0.17, 0.12, BRICK_D, r=0.025))
    parts += _bricks(-1, 1, 0.14, 0.82, 0.006, 41)
    return parts


def citadel_gate():
    """Ngọ Môn in miniature: stone and brick base with three arches and a two-tier pavilion."""
    parts = [box(0, 0.5, -0.35, 3.9, 1.0, 0.8, BRICK, ao=0.3),
             box(0, 0.07, 0.07, 3.96, 0.15, 0.07, "#8b8672"),
             box(0, 1.04, -0.35, 4.02, 0.1, 0.92, STONE)]
    parts += _bricks(-1.95, -1.45, 0.16, 0.96, 0.056, 42) + _bricks(1.45, 1.95, 0.16, 0.96, 0.056, 43)
    for x, w, h in ((0, 0.62, 0.82), (-1.0, 0.44, 0.66), (1.0, 0.44, 0.66)):
        parts.append(arch(x, 0.0, 0.05, w + 0.18, h + 0.1, STONE, 0.02))
        parts.append(arch(x, 0.0, 0.065, w, h, "#4a2e28", 0.02))
        parts.append(box(x, h + 0.14, 0.07, 0.14, 0.09, 0.04, GOLD, SATIN))
    for i in range(17):
        parts.append(box(-1.92 + i * 0.24, 1.17, 0.05, 0.14, 0.14, 0.08, "#d8c79e", r=0.02))
    # pavilion
    for i in range(8):
        x = -1.33 + i * 0.38
        parts.append(cyl(x, 1.3, -0.12, 0.035, 0.46, 8, 0.008).paint("#a83a32", SATIN))
    parts.append(box(0, 1.3, -0.4, 2.8, 0.44, 0.4, "#8f3b31"))
    for x in (-0.95, -0.38, 0.38, 0.95):
        parts.append(box(x, 1.27, -0.19, 0.28, 0.34, 0.02, "#f0c566", SATIN))
    parts += roof(0, 1.5, -0.3, 3.5, 1.2, 0.3, "#d9a232", lift=0.22, hip=0.22, ribs=0.17, ridge="#3f7a62")
    parts.append(box(0, 1.86, -0.32, 1.7, 0.24, 0.45, "#8f3b31"))
    parts.append(box(0, 1.86, -0.085, 0.8, 0.16, 0.02, GOLD, SATIN))
    parts += roof(0, 1.95, -0.32, 2.2, 0.82, 0.3, "#d9a232", lift=0.2, hip=0.26, ribs=0.16, ridge="#3f7a62")
    parts.append(ball(0, 2.33, -0.32, 0.09, 0.11, 0.09, "#e8603c", SATIN, 0))
    return parts


def lotus(seed, flowers):
    rnd = random.Random(seed)
    parts = []
    spots = [(0, 0), (0.34, 0.14), (-0.3, 0.2), (0.12, -0.26), (-0.22, -0.18)]
    for i, (x, z) in enumerate(spots):
        r = rnd.uniform(0.13, 0.21)
        outline = [(x + math.cos(k * TAU / 11) * r, z + math.sin(k * TAU / 11) * r) for k in range(10)] + [(x, z)]
        parts.append(prism(outline, 0.004, 0.018 + i * 0.002).paint(("#4f8a52", "#65a05a", "#417a4c")[i % 3], SATIN, ao=0))
    for f in range(flowers):
        x, z = rnd.uniform(-0.3, 0.3), rnd.uniform(-0.22, 0.22)
        y = rnd.uniform(0.12, 0.25)
        parts.append(tube([(x, 0, z), (x, y, z)], 0.012, 5).paint("#5d8a4a"))
        for ring, (n, tilt, rr, c) in enumerate(((8, 35, 0.085, "#e8769c"), (6, 68, 0.06, "#f4aac0"))):
            for k in range(n):
                petal = ellipsoid(0, 0, rr, 0.038, 0.012, rr, seg=5, rings=3).rot(rx=-tilt).rot(ry=k * 360 / n + ring * 22)
                parts.append(petal.move(x, y, z).paint(c, SATIN, ao=0))
        parts.append(ball(x, y + 0.05, z, 0.03, 0.025, 0.03, "#f2c43c", SATIN, 0, 8, 4))
    return parts


def royal_parasol(canopy, fringe):
    """Tiered ceremonial parasol (lọng)."""
    parts = [cyl(0, 0.85, 0, 0.022, 1.7, 7, 0.006).paint("#a83a32", SATIN),
             cyl(0, 0.04, 0, 0.14, 0.08, 12, 0.02).paint(STONE)]
    parts.append(lathe([(0.48, 1.52), (0.44, 1.6), (0.2, 1.74), (0, 1.79)], 18, sharp=70).paint(canopy, SATIN, ao=0.25))
    parts.append(lathe([(0, 1.52), (0.47, 1.515)], 18).paint(canopy, ao=0.3))
    for k in range(18):
        a = TAU * k / 18
        parts.append(tube([(0.47 * math.sin(a), 1.52, 0.47 * math.cos(a)), (0.48 * math.sin(a), 1.4, 0.48 * math.cos(a))],
                          [0.03, 0.012], 5).paint(fringe, SATIN))
    parts.append(ball(0, 1.83, 0, 0.05, 0.07, 0.05, GOLD, METAL))
    return parts


def conical_hat(x, y, z, r=0.24, tilt=0.0, ribbon="#8a5aa8"):
    hat = [lathe([(r, 0), (r * 0.55, r * 0.34), (0, r * 0.68)], 20, sharp=80).paint("#ecdcae", SATIN, ao=0.25),
           torus(0, r * 0.14, 0, r * 0.8, 0.008, seg=20, sides=4).paint("#c8b076"),
           torus(0, r * 0.34, 0, r * 0.5, 0.008, seg=20, sides=4).paint("#c8b076"),
           torus(0, 0.012, 0, r * 0.97, 0.012, seg=22, sides=4).paint(ribbon, SATIN)]
    return [m.rot(rx=tilt).move(x, y, z) for m in hat]


def hat_rack():
    parts = []
    for x in (-0.58, 0.58):
        parts.append(tube([(x, 0, -0.15), (x * 0.9, 1.2, -0.3)], 0.025, 6).paint("#8a6a3c"))
    for y in (0.5, 1.0):
        parts.append(tube([(-0.6, y, -0.15 - y * 0.12), (0.6, y, -0.15 - y * 0.12)], 0.018, 5).paint("#8a6a3c"))
    for i in range(3):
        parts += conical_hat(-0.38 + i * 0.38, 1.0, -0.2, 0.22, 68, ("#8a5aa8", "#d96a5a", "#4f8a70")[i])
        parts += conical_hat(-0.38 + i * 0.38, 0.5, -0.14, 0.22, 68, ("#d9a232", "#8a5aa8", "#8a5aa8")[i])
    for i in range(3):
        parts += conical_hat(0.0, 0.02 + i * 0.055, 0.22, 0.25)
    return parts


def banner():
    """Plain festival banner in royal purple with a gold fringe."""
    parts = [cyl(0, 0.95, 0, 0.022, 1.9, 7, 0.006).paint("#8a3a30", SATIN),
             box(0.19, 1.34, 0, 0.34, 0.92, 0.02, PURPLE, SATIN, 0.1),
             box(0.19, 1.34, 0.013, 0.26, 0.82, 0.006, "#7d5aa0", SATIN, 0.1),
             tube([(0, 1.81, 0), (0.38, 1.81, 0)], 0.016, 5).paint(GOLD, METAL),
             ball(0, 1.93, 0, 0.045, 0.06, 0.045, GOLD, METAL)]
    for y in (1.12, 1.34, 1.56):
        parts.append(torus(0, 0, 0, 0.075, 0.012, seg=16, sides=4).rot(rx=90).move(0.19, y, 0.022).paint(GOLD, SATIN))
    for i in range(6):
        parts.append(box(0.05 + i * 0.056, 0.84, 0, 0.03, 0.1, 0.02, GOLD, SATIN))
    return parts


def frangipani():
    """Old frangipani tree with white flowers in a stone planter."""
    rnd = random.Random(51)
    parts = [box(0, 0.14, 0, 0.72, 0.28, 0.72, STONE, ao=0.3, r=0.05),
             tube([(0, 0.2, 0), (0.06, 0.6, 0.02), (-0.03, 0.95, 0.0)], [0.11, 0.085, 0.07], 8).paint("#8a7a64")]
    for tx, ty, tz in ((-0.45, 1.45, 0.1), (0.42, 1.55, -0.05), (0.05, 1.75, -0.2), (0.1, 1.35, 0.35)):
        parts.append(tube([(-0.02, 0.9, 0), (tx * 0.6, ty - 0.2, tz * 0.6), (tx, ty, tz)], [0.06, 0.04, 0.03], 7).paint("#8a7a64"))
        for _ in range(5):
            x, y, z = tx + rnd.uniform(-0.2, 0.2), ty + rnd.uniform(-0.08, 0.16), tz + rnd.uniform(-0.2, 0.2)
            parts.append(ball(x, y, z, 0.18, 0.12, 0.18, rnd.choice(("#4f8444", "#669a4c", "#3f7240")), ao=0.35, seg=7, rings=4))
        for _ in range(5):
            x, y, z = tx + rnd.uniform(-0.22, 0.22), ty + rnd.uniform(0.08, 0.2), tz + rnd.uniform(-0.2, 0.22)
            parts.append(ball(x, y, z, 0.06, 0.038, 0.06, "#fbf6e4", SATIN, 0, 6, 3))
            parts.append(ball(x, y + 0.03, z, 0.024, 0.016, 0.024, "#f4c23a", SATIN, 0, 4, 3))
    return parts


# ---- Đà Nẵng ----------------------------------------------------------------

def palm(lean, height, seed):
    rnd = random.Random(seed)
    path = [(lean * (t ** 1.8), height * t, 0) for t in (0, 0.25, 0.5, 0.75, 1.0)]
    parts = [tube(path, [0.12, 0.095, 0.082, 0.072, 0.065], 9).paint("#9c7a52", ao=0.3)]
    for i in range(1, 9):
        t = i / 9
        parts.append(torus(lean * t ** 1.8, height * t, 0, 0.1 - 0.035 * t, 0.012, seg=12, sides=4).paint("#7c5f40"))
    top = np.array((lean, height, 0.0))
    for i in range(9):
        ln = rnd.uniform(0.82, 1.08)
        for k, m in enumerate((leaf(ln, 0.14, ("#3f9a52", "#57b058", "#2f8448")[i % 3], rnd.uniform(0.32, 0.46)),)):
            parts.append(m.rot(ry=i * 40 + rnd.uniform(-12, 12)).move(*top))
    for a in (0.4, 2.3, 4.3):
        parts.append(ball(lean + math.cos(a) * 0.11, height - 0.1, math.sin(a) * 0.11, 0.1, 0.11, 0.1, "#7d8a35", SATIN, 0.3))
    return parts


def basket_boat():
    """Round woven coracle (thúng chai)."""
    parts = [lathe([(0, 0), (0.3, 0.02), (0.52, 0.16), (0.6, 0.34), (0.54, 0.35), (0.46, 0.2), (0.28, 0.1), (0, 0.09)], 26,
                   sharp=65).paint("#a9834c", SATIN, ao=0.3),
             torus(0, 0.345, 0, 0.575, 0.036, seg=30, sides=7).paint("#6e5230", SATIN),
             torus(0, 0.22, 0, 0.555, 0.014, seg=30, sides=5).paint("#3d6e8c", SATIN),
             torus(0, 0.13, 0, 0.475, 0.012, seg=30, sides=5).paint("#6e5230"),
             box(0, 0.3, 0.05, 0.98, 0.035, 0.14, "#8a6a40"),
             tube([(-0.5, 0.34, -0.3), (0.55, 0.5, 0.28)], 0.022, 6).paint("#7c5a34"),
             box(0.6, 0.51, 0.31, 0.2, 0.02, 0.1, "#7c5a34")]
    return parts


def beach_chair():
    parts = []
    for i in range(6):
        c = "#3f92b8" if i % 2 == 0 else "#efe8d4"
        parts.append(box(-0.19 + i * 0.076, 0.24, 0.12, 0.078, 0.03, 0.55, c))
        parts.append(rbox(0, 0, 0, 0.078, 0.55, 0.03, 0.008, 1).rot(rx=-32).move(-0.19 + i * 0.076, 0.45, -0.28).paint(c))
    for x in (-0.24, 0.24):
        parts.append(tube([(x, 0, 0.42), (x, 0.24, 0.3), (x, 0.24, -0.15), (x, 0, -0.3)], 0.022, 5).paint("#a9774a"))
        parts.append(tube([(x, 0.23, -0.12), (x, 0.68, -0.43)], 0.022, 5).paint("#a9774a"))
    return parts


def dragon_bridge():
    """Cầu Rồng in miniature: a golden dragon weaving over a long deck, head at +X."""
    gold, fire = "#e8b032", "#e86a32"
    lift = 0.16
    deck = [box(0, 0.3, 0, 7.6, 0.11, 0.56, "#b9b4aa"),
            box(0, 0.3, 0.29, 7.6, 0.06, 0.02, "#6f737c"),
            box(0, 0.46, 0.27, 7.6, 0.025, 0.025, "#e8ecef", SATIN)]
    for i in range(32):
        deck.append(box(-3.72 + i * 0.24, 0.4, 0.27, 0.022, 0.11, 0.022, "#e8ecef"))
    for i in range(6):
        deck.append(cyl(-3.3 + i * 1.32, 0.11, 0.1, 0.13, 0.36, 10, 0.02, r_top=0.09).paint("#8f8c84", ao=0.35))
    parts = []
    path, radii = [], []
    for i in range(61):
        t = i / 60
        x = -3.5 + 6.5 * t
        y = 0.3 + abs(math.sin(t * math.pi * 3)) * (0.42 + 0.22 * math.sin(t * math.pi))
        path.append((x, y, 0))
        radii.append(0.045 + 0.075 * min(t * 2.2, 1.0))
    path += [(3.14, 0.55, 0), (3.28, 0.82, 0)]
    radii += [0.12, 0.11]
    parts.append(tube(path, radii, 9).paint(gold, SATIN, ao=0.18))
    for i in range(3, 60, 3):
        x, y, _ = path[i]
        parts.append(tube([(x, y + radii[i] * 0.6, 0), (x - 0.04, y + radii[i] + 0.09, 0)], [0.035, 0.008], 5).paint(fire, SATIN))
    # head
    parts += [ball(3.44, 0.88, 0, 0.23, 0.16, 0.16, gold, SATIN, 0.2, 14, 9),
              ball(3.68, 0.84, 0, 0.16, 0.085, 0.11, gold, SATIN, 0.2),
              ball(3.62, 0.74, 0, 0.14, 0.04, 0.09, fire, SATIN)]
    for s in (-1, 1):
        parts.append(ball(3.52, 0.95, s * 0.12, 0.05, 0.05, 0.035, "#fff1b8", GLOW, 0))
        parts.append(tube([(3.36, 0.99, s * 0.08), (3.15, 1.14, s * 0.13), (2.98, 1.15, s * 0.16)], [0.035, 0.022, 0.01], 6).paint("#f4e2b0", SATIN))
        parts.append(tube([(3.78, 0.84, s * 0.07), (3.98, 0.9, s * 0.2), (4.06, 1.02, s * 0.24)], [0.018, 0.012, 0.006], 5).paint(fire, SATIN))
    for k in range(6):
        a = math.radians(95 + k * 30)
        parts.append(tube([(3.3, 0.84, 0), (3.3 + 0.3 * math.cos(a), 0.84 + 0.3 * math.sin(a), 0)], [0.07, 0.01], 6).paint(fire, SATIN))
    parts.append(tube([(-3.5, 0.32, 0), (-3.72, 0.46, 0), (-3.82, 0.68, 0)], [0.045, 0.03, 0.01], 6).paint(fire, SATIN))
    return deck + [m.move(0, lift, 0) for m in parts]


def beach_shack():
    """Open bamboo food stall with a palm-leaf roof."""
    bamboo, leaf_c = "#c49a54", "#a88a44"
    parts = [box(0, 0.34, 0.12, 2.1, 0.68, 0.34, "#3f8ca8", SATIN, 0.25),
             box(0, 0.72, 0.16, 2.24, 0.07, 0.46, "#c8975c", SATIN)]
    for i in range(10):
        parts.append(box(-0.95 + i * 0.21, 0.34, 0.3, 0.02, 0.62, 0.012, "#2f708c"))
    for x in (-1.1, 1.1):
        for z in (-0.45, 0.3):
            parts.append(cyl(x, 0.78, z, 0.038, 1.56, 7, 0.01).paint(bamboo, SATIN))
    parts += roof(0, 1.5, -0.08, 2.7, 1.25, 0.46, leaf_c, hip=0.3, ribs=0.09, ridge="#8a6c34")
    for i in range(30):
        parts.append(tube([(-1.3 + i * 0.09, 1.52, 0.55), (-1.29 + i * 0.09, 1.38, 0.58)], [0.035, 0.006], 4).paint("#b99c52"))
    for i, c in enumerate(("#e8b84a", "#d96a4a", "#f0eadc", "#7fa84a")):
        parts.append(cyl(-0.65 + i * 0.4, 0.84, 0.16, 0.1, 0.16, 12, 0.04).paint(c, WET))
    return parts


def starfish(colour):
    parts = [ball(0, 0.03, 0, 0.07, 0.03, 0.07, colour, SATIN)]
    for k in range(5):
        a = TAU * k / 5
        parts.append(tube([(0, 0.025, 0), (math.sin(a) * 0.2, 0.012, math.cos(a) * 0.2)], [0.05, 0.012], 7).paint(colour, SATIN))
    return parts


# ---- Hội An -----------------------------------------------------------------

OLD_YELLOW = "#dca23c"


def covered_bridge():
    """Chùa Cầu in miniature: stone arches, ochre walls, a long tiled roof with turned-up ends."""
    parts = [box(0, 0.24, -0.3, 3.5, 0.48, 0.66, "#8d7c72", ao=0.35)]
    for x in (-1.05, 0, 1.05):
        parts.append(arch(x, 0.0, 0.02, 0.78, 0.43, "#b4a294", 0.02))
        parts.append(arch(x, 0.0, 0.035, 0.62, 0.36, "#1f2c36", 0.02))
    for s in (-1, 1):
        parts.append(rbox(0, 0, 0, 0.72, 0.14, 0.62, 0.02, 1).rot(rz=s * 22).move(s * 2.02, 0.36, -0.3).paint("#8d7c72"))
    parts.append(box(0, 0.51, -0.3, 3.62, 0.09, 0.78, "#a0574a"))
    parts.append(box(0, 0.86, -0.34, 3.2, 0.62, 0.5, "#c9705a", ao=0.2))
    for i in range(9):
        x = -1.5 + i * 0.375
        parts.append(cyl(x, 0.86, -0.06, 0.032, 0.62, 7, 0.008).paint("#6e3428", SATIN))
    for i in range(8):
        x = -1.31 + i * 0.375
        if i in (3, 4):
            parts.append(box(x, 0.8, -0.075, 0.26, 0.5, 0.02, "#ffc46a", GLOW, 0.5))
        else:
            parts.append(box(x, 0.93, -0.075, 0.24, 0.24, 0.02, "#ffb45a", GLOW, 0.4))
            for k in (-1, 0, 1):
                parts.append(box(x + k * 0.07, 0.93, -0.06, 0.022, 0.26, 0.012, "#6e3428"))
            parts.append(box(x, 0.67, -0.07, 0.28, 0.12, 0.015, "#8a4434"))
    parts.append(box(0, 1.16, -0.05, 0.62, 0.15, 0.04, "#7a2e24", SATIN))
    for k in (-1, 0, 1):
        parts.append(box(k * 0.15, 1.16, -0.025, 0.08, 0.07, 0.01, "#f2c04a", SATIN))
    parts += roof(0, 1.18, -0.32, 3.55, 0.98, 0.36, "#6c5149", lift=0.24, ribs=0.13, ridge="#3f6f62", gable="#c9705a")
    for s in (-1, 1):
        parts += roof(s * 1.66, 0.9, -0.3, 0.7, 0.92, 0.24, "#6c5149", lift=0.14, ribs=0.12, ridge="#3f6f62", gable="#c9705a")
        parts.append(box(s * 1.66, 0.72, -0.34, 0.42, 0.42, 0.52, "#c9705a"))
        parts.append(arch(s * 1.66, 0.52, -0.09, 0.26, 0.36, "#ffc46a", 0.015, GLOW))
    return parts


def old_house(variant):
    """Low ochre house of the old town with a dark yin-yang tile roof."""
    wall = ("#dca23c", "#e3b04a", "#cf9236")[variant]
    w, h = ((1.5, 0.92), (1.25, 1.12), (1.75, 0.8))[variant]
    parts = [box(0, h / 2, -0.3, w, h, 0.6, wall, ao=0.25),
             box(0, 0.08, 0.012, w, 0.16, 0.02, "#8f6a40")]
    door_x = (-0.3, 0.0, 0.35)[variant]
    parts.append(box(door_x, 0.34, 0.012, 0.42, 0.68, 0.03, "#5a3324", SATIN))
    for s in (-1, 1):
        parts.append(box(door_x + s * 0.09, 0.34, 0.032, 0.15, 0.6, 0.012, "#7a4a30", SATIN))
        parts.append(ball(door_x + s * 0.09, 0.73, 0.045, 0.035, 0.035, 0.015, "#e8c060", SATIN, 0, 8, 4))
    for x in ((0.38,), (-0.4, 0.4), (-0.45, -0.05))[variant]:
        parts += shutters(x, 0.46 if variant != 1 else 0.86, 0.008, 0.22, 0.26, "#3f6b5a", lit=True)
    if variant == 1:
        parts.append(box(0, 0.74, 0.07, w + 0.06, 0.05, 0.18, "#6e4a34"))
    parts += roof(0, h - 0.01, -0.27, w + 0.22, 0.86, 0.34, ("#6e4a40", "#64453d", "#784f42")[variant], lift=0.07, ribs=0.2,
                  ridge="#8a685a", gable=wall)
    return parts


def yellow_wall():
    """Weathered ochre garden wall with a tiled cap and a green-framed barred window."""
    parts = [box(0, 0.62, -0.15, 2.4, 1.24, 0.3, OLD_YELLOW, ao=0.3),
             box(0, 0.1, 0.012, 2.4, 0.2, 0.02, "#9a7440")]
    rnd = random.Random(61)
    for _ in range(9):
        parts.append(ball(rnd.uniform(-1.05, 1.05), rnd.uniform(0.2, 1.05), 0.002, rnd.uniform(0.08, 0.18),
                          rnd.uniform(0.05, 0.11), 0.006, rnd.choice(("#c9922f", "#e8b252", "#bd8a34")), ao=0))
    parts.append(box(0, 0.68, 0.01, 0.6, 0.52, 0.03, "#3b2c22"))
    for i in range(5):
        parts.append(box(-0.2 + i * 0.1, 0.68, 0.035, 0.03, 0.52, 0.02, "#3f6b5a", SATIN))
    for y in (0.4, 0.96):
        parts.append(box(0, y, 0.045, 0.72, 0.06, 0.07, "#3f6b5a", SATIN))
    parts += roof(0, 1.22, -0.14, 2.5, 0.52, 0.2, "#6e4a40", ribs=0.11, ridge="#8a685a")
    return parts


def bougainvillea(seed):
    rnd = random.Random(seed)
    parts = [tube([(0, 0, 0), (0.04, 0.6, 0.02), (-0.05, 1.05, 0.0), (0.25, 1.35, 0.03)], [0.045, 0.032, 0.025, 0.012], 6).paint("#6d5236")]
    for _ in range(52):
        t = rnd.random()
        x = rnd.gauss(-0.1 + t * 0.55, 0.16)
        y = rnd.gauss(1.22 + t * 0.1, 0.13) - (t > 0.75) * rnd.random() * 0.35
        z = rnd.uniform(-0.05, 0.12)
        c = rnd.choice(("#d0447e", "#e2629a", "#b8357a", "#4f8a48", "#66a04e"))
        parts.append(ball(x, y, z, 0.085, 0.065, 0.072, c, SATIN, 0.1, 5, 3))
    return parts


def sampan(colour):
    """Wooden river boat along X with painted eyes and a lantern at the stern."""
    parts = []
    hull = [(-0.95, 0.34, 0), (-0.72, 0.17, 0), (-0.35, 0.1, 0), (0.35, 0.1, 0), (0.72, 0.17, 0), (0.95, 0.36, 0)]
    parts.append(tube(hull, [0.035, 0.14, 0.2, 0.2, 0.14, 0.035], 10).scale(1, 0.85, 1.15).paint(colour, SATIN, ao=0.35))
    parts.append(box(0, 0.22, 0, 1.2, 0.03, 0.3, "#9a7048"))
    for s in (-1, 1):
        parts.append(tube([(x, y * 0.85 + 0.07, s * z) for x, y, z in ((-0.9, 0.34, 0.02), (-0.55, 0.19, 0.18), (0, 0.17, 0.235), (0.55, 0.19, 0.18), (0.9, 0.36, 0.02))], 0.026, 6).paint("#c89a5c", SATIN))
        parts.append(ball(0.72, 0.19, s * 0.15, 0.05, 0.04, 0.02, "#f4ece0", SATIN, 0, 8, 4))
        parts.append(ball(0.73, 0.19, s * 0.172, 0.022, 0.022, 0.012, "#1d1e22", SATIN, 0, 6, 4))
    for x in (-0.25, 0.1):
        parts.append(box(x, 0.29, 0, 0.09, 0.03, 0.4, "#b08456"))
    parts.append(tube([(-0.68, 0.2, 0), (-0.7, 0.66, 0), (-0.55, 0.74, 0)], 0.016, 5).paint("#5a3a26"))
    parts.append(ball(-0.54, 0.62, 0, 0.09, 0.11, 0.09, "#ff8a42", GLOW, 0.05))
    parts.append(tube([(0.1, 0.33, -0.2), (0.85, 0.2, 0.32)], 0.014, 5).paint("#7c5a34"))
    return parts


def flower_lantern(colour):
    """Paper lotus lantern that floats on the river."""
    parts = [cyl(0, 0.012, 0, 0.13, 0.024, 10, 0.006).paint("#4a8a58", ao=0)]
    for k in range(8):
        petal = ellipsoid(0, 0, 0.1, 0.05, 0.014, 0.075, seg=5, rings=3).rot(rx=-42).rot(ry=k * 45)
        parts.append(petal.move(0, 0.06, 0).paint(colour, GLOW, ao=0.25))
    parts.append(ball(0, 0.085, 0, 0.045, 0.06, 0.045, "#ffe29a", GLOW, 0, 6, 3))
    return parts


# ---- Sài Gòn ----------------------------------------------------------------

def neon_tube_frame(w, h, colour, z=0.075):
    r = 0.018
    pts = [(-w / 2, -h / 2, z), (w / 2, -h / 2, z), (w / 2, h / 2, z), (-w / 2, h / 2, z), (-w / 2, -h / 2, z)]
    return [tube([pts[i], pts[i + 1]], r, 6).paint(colour, GLOW, ao=0) for i in range(4)]


def neon_sign(string, ink, frame, width, height, size=None):
    """Dark board with glowing tube letters, centred on the origin."""
    parts = [box(0, 0, 0, width, height, 0.08, "#1a1830", SATIN, 0.1, 0.03)]
    parts += neon_tube_frame(width - 0.07, height - 0.07, frame, 0.05)
    size = size or height * 0.66
    t = text(string, size, 0.03, FONT, bold=0.02)
    span = t.pos[:, 0].max() - t.pos[:, 0].min()
    fit = min(1.0, width * 0.84 / span)
    mid = (t.pos[:, 1].max() + t.pos[:, 1].min()) / 2
    t.move(0, -mid, 0).scale(fit, fit, 1).move(0, 0, 0.06)
    parts.append(t.paint(ink, GLOW, ao=0))
    return parts


def neon_stand(string, ink, frame, width):
    """Neon sign on two legs for the pavement."""
    # leaned back so the letters face the high camera
    parts = [m.rot(rx=-38).move(0, 0.82, 0) for m in neon_sign(string, ink, frame, width, 0.52)]
    for s in (-1, 1):
        parts.append(box(s * width * 0.36, 0.32, -0.02, 0.05, 0.66, 0.05, "#3a3d52", METAL))
        parts.append(box(s * width * 0.36, 0.02, -0.02, 0.1, 0.04, 0.34, "#3a3d52", METAL))
    return parts


def neon_blade(string, ink, frame):
    """Upright neon sign hanging beside a shop front, one letter above the other. Base at y=0."""
    letters = [c for c in string]
    h = 0.27 * len(letters) + 0.14
    parts = [box(0, h / 2, 0, 0.36, h, 0.08, "#1a1830", SATIN, 0.1, 0.03)]
    parts += [m.move(0, h / 2, 0) for m in neon_tube_frame(0.3, h - 0.06, frame, 0.05)]
    for i, c in enumerate(letters):
        t = text(c, 0.24, 0.025, FONT, bold=0.022)
        mid = (t.pos[:, 1].max() + t.pos[:, 1].min()) / 2
        t.move(0, h - 0.2 - i * 0.27 - mid, 0.06)
        parts.append(t.paint(ink, GLOW, ao=0))
    return parts


def alley_house(variant):
    """Narrow apartment front with balconies, plants, air conditioners and lit windows."""
    wall = ("#5a5a8a", "#4f6f86", "#7a5a7e", "#566a78")[variant]
    w, h = ((1.5, 2.05), (1.3, 1.75), (1.6, 1.9), (1.2, 2.2))[variant]
    rnd = random.Random(70 + variant)
    parts = [box(0, h / 2, -0.3, w, h, 0.6, wall, ao=0.35),
             box(0, h + 0.03, -0.3, w + 0.08, 0.09, 0.68, "#3c3c5a")]
    # ground floor shop, glowing shutter
    parts.append(box(-w * 0.1, 0.34, 0.012, w * 0.6, 0.66, 0.03, "#f0b868" if variant % 2 == 0 else "#8fd0d8", GLOW, 0.65))
    for k in range(4):
        parts.append(box(-w * 0.1, 0.16 + k * 0.15, 0.034, w * 0.62, 0.018, 0.012, "#4a4560"))
    parts.append(box(w * 0.33, 0.34, 0.012, w * 0.2, 0.66, 0.04, "#2e2c48"))
    for level in (0.86, 1.46):
        if level > h - 0.45:
            break
        parts.append(box(0, level - 0.04, 0.14, w - 0.06, 0.07, 0.3, "#3c3c5a"))
        parts += rail(-w / 2 + 0.08, w / 2 - 0.08, level, 0.27, "#9a9ac0", 0.12, 0.19)
        for i in range(2):
            x = (-0.22 + i * 0.44) * w
            lit = rnd.random() < 0.7
            parts.append(box(x, level + 0.27, 0.01, 0.3, 0.44, 0.02, "#ffd28a" if lit else "#26243e", GLOW if lit else SATIN, 0.5))
            parts.append(box(x, level + 0.27, 0.025, 0.025, 0.44, 0.012, "#33324e"))
        parts += plant_pot(rnd.uniform(-0.3, 0.3) * w, level, 0.19, 0.07, flower="#e86aa0" if level < 1 else None, seed=variant)
        parts += plant_pot(-w * 0.4, level, 0.18, 0.06, green="#5aa862", seed=variant + 8)
    ax = w * 0.3
    parts.append(box(ax, h - 0.2, 0.07, 0.34, 0.2, 0.14, "#c9cbd8", SATIN, 0.2, 0.03))
    parts.append(torus(0, 0, 0, 0.065, 0.011, seg=14, sides=4).rot(rx=90).move(ax - 0.05, h - 0.2, 0.148).paint("#7c7f92"))
    parts.append(cyl(-w * 0.25, h + 0.22, -0.3, 0.17, 0.3, 12, 0.04).paint("#9aa2b0", METAL))
    return parts


def benthanh_gate():
    """Chợ Bến Thành's south gate: cream facade, red tiled roofs and the clock tower."""
    cream, trim, red = "#d9c596", "#8a7a5a", "#a84c3c"
    parts = []
    for s in (-1, 1):
        parts.append(box(s * 1.55, 0.44, -0.32, 1.7, 0.88, 0.6, cream, ao=0.3))
        parts.append(box(s * 1.55, 0.9, -0.3, 1.78, 0.07, 0.68, trim))
        parts += roof(s * 1.6, 0.93, -0.32, 1.75, 0.82, 0.3, red, ribs=0.13, hip=0.12, ridge="#8a3c30")
        for x in (0.98, 1.55, 2.12):
            parts.append(arch(s * x, 0.0, -0.02, 0.4, 0.62, "#ffc672", 0.015, GLOW))
            parts.append(arch(s * x, 0.0, -0.025, 0.5, 0.68, trim, 0.012))
        parts.append(box(s * 2.42, 0.56, -0.25, 0.16, 1.12, 0.5, cream))
        parts += roof(s * 2.42, 1.12, -0.25, 0.3, 0.6, 0.2, red, hip=0.7, ribs=0)
    parts.append(box(0, 0.76, -0.25, 1.46, 1.52, 0.62, cream, ao=0.25))
    parts.append(arch(0, 0.0, 0.06, 0.9, 0.82, trim, 0.012))
    parts.append(arch(0, 0.0, 0.074, 0.74, 0.74, "#ffcf85", 0.012, GLOW))
    for x in (-0.18, 0.18):
        parts.append(box(x, 0.3, 0.09, 0.025, 0.6, 0.012, trim))
    for x in (-0.66, 0.66):
        parts.append(box(x, 0.76, 0.08, 0.15, 1.52, 0.07, "#c4ae80"))
    name = text("CHỢ BẾN THÀNH", 0.23, 0.02, FONT, bold=0.024)
    span = name.pos[:, 0].max() - name.pos[:, 0].min()
    mid = (name.pos[:, 1].max() + name.pos[:, 1].min()) / 2
    name.move(0, -mid, 0).scale(min(1.0, 1.34 / span), 1, 1).move(0, 0.99, 0.09)
    parts.append(box(0, 0.99, 0.065, 1.42, 0.27, 0.02, "#f4ecd2", SATIN, 0))
    parts.append(name.paint("#8a2a22", SATIN, ao=0))
    parts.append(box(0, 1.55, -0.25, 1.6, 0.09, 0.74, trim))
    # tower with the clock
    parts.append(box(0, 1.82, -0.25, 0.86, 0.48, 0.5, cream))
    parts.append(box(0, 2.08, -0.25, 0.96, 0.07, 0.6, trim))
    face = cyl(0, 0, 0, 0.2, 0.04, 24, 0.01).rot(rx=90).move(0, 1.82, 0.015).paint("#fff6dc", GLOW, ao=0)
    parts.append(face)
    parts.append(torus(0, 0, 0, 0.205, 0.022, seg=24, sides=6).rot(rx=90).move(0, 1.82, 0.035).paint("#4a3a2c", SATIN))
    for k in range(12):
        a = TAU * k / 12
        parts.append(box(math.sin(a) * 0.16, 1.82 + math.cos(a) * 0.16, 0.04, 0.02, 0.02, 0.008, "#3a2c22"))
    parts.append(tube([(0, 1.82, 0.05), (0.0, 1.95, 0.05)], 0.011, 5).paint("#2a2028"))
    parts.append(tube([(0, 1.82, 0.05), (0.09, 1.8, 0.05)], 0.011, 5).paint("#2a2028"))
    parts += roof(0, 2.11, -0.25, 1.05, 0.72, 0.3, red, hip=0.75, ribs=0.12, ridge="#8a3c30")
    parts.append(tube([(0, 2.4, -0.25), (0, 2.58, -0.25)], [0.035, 0.012], 6).paint("#d8b060", METAL))
    return parts


def _windows(parts, w, y0, y1, z, seed, step=0.14, colour="#ffdc96"):
    rnd = random.Random(seed)
    y = y0
    while y < y1:
        x = -w / 2 + 0.09
        while x < w / 2 - 0.05:
            if rnd.random() < 0.55:
                parts.append(box(x, y, z, 0.07, 0.065, 0.012, rnd.choice((colour, colour, "#9fe0ff")), GLOW, 0, 0.0))
            x += step
        y += step


def tower_helipad():
    """Tapered glass tower with a round pad jutting out near the top."""
    parts = [lathe([(0, 0), (0.3, 0), (0.36, 0.8), (0.33, 1.6), (0.22, 2.25), (0.08, 2.55), (0, 2.58)], 16, sharp=75)
             .paint("#3f68a0", WET, ao=0.45)]
    for k in range(17):
        y = 0.16 + k * 0.13
        r = float(np.interp(y, [0, 0.8, 1.6, 2.25, 2.55], [0.3, 0.36, 0.33, 0.22, 0.08]))
        parts.append(torus(0, y, 0, r + 0.004, 0.009, seg=18, sides=4).paint("#8fdcff" if k % 3 == 0 else "#284a78", GLOW if k % 3 == 0 else SATIN))
    parts.append(cyl(0.34, 1.95, 0.16, 0.24, 0.05, 18, 0.012).paint("#c8d4e4", METAL))
    parts.append(torus(0.34, 1.98, 0.16, 0.2, 0.012, seg=20, sides=4).paint("#ffcf6a", GLOW))
    parts.append(tube([(0.12, 1.75, 0.1), (0.36, 1.92, 0.16)], 0.03, 6).paint("#8fa4c4", METAL))
    parts.append(tube([(0, 2.56, 0), (0, 2.82, 0)], 0.014, 5).paint("#c8d4e4", METAL))
    return parts


def tower_bundle():
    """Tall bundle of square shafts of stepped heights with a spire."""
    parts = []
    shafts = [(0, 0, 2.45), (-0.16, 0.06, 2.0), (0.16, 0.06, 1.8), (-0.31, 0.1, 1.45), (0.31, 0.1, 1.2),
              (0, 0.16, 1.55), (-0.16, -0.14, 1.7), (0.16, -0.14, 2.1)]
    rnd = random.Random(81)
    for i, (x, z, h) in enumerate(shafts):
        parts.append(box(x, h / 2, z, 0.155, h, 0.155, ("#4a6c9c", "#557aa8", "#3f5f8c")[i % 3], WET, 0.4))
        parts.append(box(x, h + 0.012, z, 0.16, 0.025, 0.16, "#cfeaff", GLOW, 0))
        y = 0.2
        while y < h - 0.1:
            if rnd.random() < 0.6:
                parts.append(box(x, y, z + 0.082, 0.1, 0.045, 0.008, rnd.choice(("#ffdc96", "#9fe0ff")), GLOW, 0, 0.0))
            y += 0.13
    parts.append(tube([(0, 2.45, 0), (0, 2.85, 0)], [0.03, 0.006], 6).paint("#e4f4ff", GLOW, ao=0))
    return parts


def city_block(variant):
    """Plain background building with a few lit windows."""
    w, h = ((0.9, 1.3), (1.2, 0.95), (0.75, 1.65))[variant]
    parts = [box(0, h / 2, 0, w, h, 0.5, ("#343a68", "#3d3866", "#2f4266")[variant], ao=0.4),
             box(0, h + 0.02, 0, w + 0.05, 0.05, 0.55, "#585c90")]
    _windows(parts, w, 0.2, h - 0.1, 0.255, 90 + variant, 0.16)
    parts.append(box(w * 0.2, h + 0.1, 0, w * 0.3, 0.14, 0.24, "#2c2e52"))
    return parts


MODELS = {
    "tube_house0": lambda: tube_house(0), "tube_house1": lambda: tube_house(1),
    "tube_house2": lambda: tube_house(2), "tube_house3": lambda: tube_house(3),
    "speaker_pole": speaker_pole, "flower_bike": flower_bike, "shoulder_pole": shoulder_pole, "loco": loco, "rail_track": rail_track,
    "sign_buncha": lambda: sign("BÚN CHẢ", "#8f3a30", "#ffe9b0", 1.5, 0.4),
    "sign_banhcuon": lambda: sign("BÁNH CUỐN NÓNG", "#2f6458", "#fff1c0", 2.2, 0.36),
    "sign_cftrung": lambda: sign("CÀ PHÊ TRỨNG", "#5a3424", "#ffe9c2", 1.9, 0.38),
    "citadel_wall": citadel_wall, "citadel_gate": citadel_gate,
    "lotus0": lambda: lotus(11, 2), "lotus1": lambda: lotus(12, 1), "lotus2": lambda: lotus(13, 0),
    "parasol_royal": lambda: royal_parasol(GOLD, "#c4472f"), "parasol_purple": lambda: royal_parasol(PURPLE, GOLD),
    "hat_rack": hat_rack, "banner_purple": banner, "frangipani": frangipani,
    "sign_nemlui": lambda: sign("NEM LỤI", "#5f3f80", "#ffe27a", 1.7, 0.46),
    "sign_bunbo_hue": lambda: sign("BÚN BÒ HUẾ", "#8f2f27", "#ffe27a", 1.9, 0.44),
    "palm0": lambda: palm(0.45, 2.1, 1), "palm1": lambda: palm(-0.3, 1.7, 2),
    "basket_boat": basket_boat, "beach_chair": beach_chair, "dragon_bridge": dragon_bridge,
    "beach_shack": beach_shack, "starfish": lambda: starfish("#e8825a"),
    "sign_miquang": lambda: sign("MÌ QUẢNG", "#b5482f", "#fff1c0", 1.7, 0.42),
    "sign_chesau": lambda: sign("CHÈ SẦU RIÊNG", "#4f7a3a", "#fff1b0", 2.0, 0.42),
    "covered_bridge": covered_bridge,
    "old_house0": lambda: old_house(0), "old_house1": lambda: old_house(1), "old_house2": lambda: old_house(2),
    "yellow_wall": yellow_wall, "bougainvillea": lambda: bougainvillea(3),
    "sampan0": lambda: sampan("#7a4a32"), "sampan1": lambda: sampan("#3f5f6e"),
    "flower_lantern0": lambda: flower_lantern("#ff7a4a"), "flower_lantern1": lambda: flower_lantern("#ff8fb8"),
    "flower_lantern2": lambda: flower_lantern("#ffd25a"),
    "sign_comga": lambda: sign("CƠM GÀ PHỐ HỘI", "#70432a", "#ffdf8a", 2.1, 0.4),
    "sign_banhxeo": lambda: sign("BÁNH XÈO", "#2f6458", "#ffe9a0", 1.6, 0.42),
    "alley_house0": lambda: alley_house(0), "alley_house1": lambda: alley_house(1),
    "alley_house2": lambda: alley_house(2), "alley_house3": lambda: alley_house(3),
    "benthanh_gate": benthanh_gate, "tower_helipad": tower_helipad, "tower_bundle": tower_bundle,
    "city_block0": lambda: city_block(0), "city_block1": lambda: city_block(1), "city_block2": lambda: city_block(2),
    "blade_pho": lambda: neon_blade("PHỞ", "#ff7a5a", "#5ad8ff"),
    "blade_che": lambda: neon_blade("CHÈ", "#8fffb0", "#ff6aa8"),
    "blade_oc": lambda: neon_blade("ỐC", "#ffd25a", "#ff6aa8"),
    "blade_bun": lambda: neon_blade("BÚN", "#ff8ad0", "#ffd25a"),
    "neon_comtam": lambda: neon_sign("CƠM TẤM", "#ff6aa8", "#5ad8ff", 1.8, 0.5),
    "neon_hutieu": lambda: neon_sign("HỦ TIẾU", "#6af0ff", "#ffcf4a", 1.7, 0.48),
    "neon_caphe": lambda: neon_stand("CÀ PHÊ SỮA ĐÁ", "#ffd25a", "#ff6aa8", 1.9),
    "neon_saigon": lambda: neon_stand("SÀI GÒN", "#8fffb0", "#6a9cff", 1.5),
}
