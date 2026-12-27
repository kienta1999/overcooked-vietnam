"""Builds assets/models/stations/*.glb. Run: python3 tools/art/gen_stations.py

One 1x1 m tile each, counter top at 0.9 m, front toward +Z. Nodes named Bubbles, Glow, Drip,
Water and Glass are animated or given special materials by scripts/visual/station_art.gd.
"""
import math
import os
import random
import sys

from artkit import (GLOW, MATTE, METAL, SATIN, WET, Mesh, Node, cyl, ellipsoid, lathe, prism, rbox, torus,
                    tube, write_glb)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/stations")

STEEL, STEEL_D, DARK = "#bcc6c8", "#75838c", "#33373e"
TEAL, TEAL_D, CREAM = "#2e9c90", "#1f6f68", "#f4e6c8"
WOOD, WOOD_L, WOOD_D = "#a8642f", "#cc8c47", "#6d3d1f"
RED, YELLOW, GREEN, BLUE = "#d94a3a", "#f7bb2b", "#3f9d55", "#2f79c9"
TOP_Y = 0.9


def counter(tiles=(TEAL, "#36ab9d"), top=STEEL, hole=0.0, seed=1):
    """Cabinet with glazed tiles on all four sides and a top that joins its neighbours."""
    rnd = random.Random(seed)
    parts = [rbox(0, 0.05, 0, 0.94, 0.1, 0.94, 0.012, 1).paint(DARK),
             rbox(0, 0.46, 0, 0.965, 0.74, 0.965, 0.012, 1).paint(CREAM, ao=0.3)]
    for side in range(4):
        for row in range(2):
            for col in range(3):
                t = rbox(-0.315 + col * 0.315, 0.29 + row * 0.335, 0.483, 0.295, 0.315, 0.022, 0.0)
                t.paint(tiles[rnd.randrange(len(tiles))], SATIN, ao=0.22 if row == 0 else 0.06)
                parts.append(t.rot(ry=side * 90))
    if hole <= 0:
        parts.append(rbox(0, 0.865, 0, 1.0, 0.07, 1.0, 0.008, 1).paint(top, SATIN, ao=0.25))
        parts.append(rbox(0, 0.825, 0, 0.99, 0.02, 0.99, 0.0).paint(STEEL_D, METAL))
    else:
        w = (1.0 - hole) / 2.0
        for x, z, sx, sz in ((0, -(hole + w) / 2, 1.0, w), (0, (hole + w) / 2, 1.0, w),
                             (-(hole + w) / 2, 0, w, hole), ((hole + w) / 2, 0, w, hole)):
            parts.append(rbox(x, 0.865, z, sx, 0.07, sz, 0.008, 1).paint(top, SATIN, ao=0.25))
    return parts


def st(*meshes, **kw):
    n = Node("Station")
    n.add(*counter(**kw))
    n.add(*meshes)
    return n


def table():
    return st(rbox(0, 0.9, 0, 0.8, 0.006, 0.8, 0.0).paint("#b0babd", SATIN, ao=0),
              rbox(0, 0.901, 0, 0.74, 0.006, 0.74, 0.0).paint("#c6cfd0", SATIN, ao=0))


def chopping():
    board = cyl(-0.04, 0.935, 0.02, 0.39, 0.07, 28, 0.02).paint("#b8742f", SATIN, ao=0.3)
    rings = [torus(-0.04, 0.97, 0.02, r, 0.007, seg=28, sides=4).paint("#8c4f1d", ao=0) for r in (0.11, 0.21, 0.3)]
    blade = rbox(0, 0.0, -0.02, 0.19, 0.022, 0.31, 0.008).paint("#c9d3da", METAL)
    handle = tube([(0.02, 0.0, 0.12), (0.02, 0.0, 0.27)], 0.028, 10).paint(WOOD_D, SATIN)
    hole = cyl(-0.025, 0.009, -0.07, 0.015, 0.006, 10, 0.001).paint(DARK)
    cleaver = [m.rot(ry=18).move(0.34, 0.99, -0.08) for m in (blade, handle, hole)]
    return st(board, *rings, *cleaver, seed=2)


def pot(broth, body=STEEL, rim=STEEL_D, r=0.34, h=0.3, y=0.97):
    prof = [(0.0, 0), (r - 0.04, 0), (r - 0.008, 0.02), (r, 0.06), (r, h - 0.02), (r + 0.022, h - 0.005),
            (r + 0.012, h + 0.012), (r - 0.022, h + 0.004), (r - 0.028, h - 0.05)]
    parts = [lathe(prof, 26).move(0, y, 0).paint(body, METAL, ao=0.25),
             torus(0, y + h + 0.003, 0, r, 0.016, seg=28, sides=6).paint(rim, METAL, ao=0),
             cyl(0, y + h - 0.052, 0, r - 0.025, 0.012, 26, 0.002).paint(broth, WET, ao=0)]
    for s in (-1, 1):
        parts.append(tube([(s * r, y + h - 0.07, -0.09), (s * (r + 0.085), y + h - 0.06, -0.05),
                           (s * (r + 0.085), y + h - 0.06, 0.05), (s * r, y + h - 0.07, 0.09)],
                          0.022, 8).paint(rim, METAL))
    return parts, y + h - 0.046


def burner():
    parts = [rbox(0, 0.925, 0, 0.76, 0.05, 0.76, 0.02, 2).paint(DARK, SATIN),
             torus(0, 0.955, 0, 0.22, 0.022, seg=24, sides=6).paint("#22252a", METAL)]
    for i in range(4):
        parts.append(rbox(0, 0.962, 0.25, 0.04, 0.035, 0.2, 0.01, 1).paint("#2a2e34", METAL).rot(ry=45 + i * 90))
    for i in range(3):
        k = -0.18 + i * 0.18
        parts.append(cyl(0, 0, 0, 0.035, 0.035, 10, 0.008).rot(rx=90).move(k, 0.925, 0.395).paint(RED, SATIN))
    return parts


def flames(n=12, r=0.235, y=0.968):
    out = Node("Glow")
    for i in range(n):
        a = math.tau * i / n
        out.add(ellipsoid(r * math.sin(a), y, r * math.cos(a), 0.022, 0.036, 0.022, seg=8, rings=5)
                .paint("#4fb6ff" if i % 2 else "#ffb03a", GLOW, ao=0))
    return out


def bubbles(y, r, colour, seed=3, inner=0.0):
    rnd = random.Random(seed)
    out = Node("Bubbles", (0, y, 0))
    for i in range(9 if inner <= 0 else 10):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
        if inner > 0:  # an even ring between inner and r
            a, d = math.tau * i / 10 + rnd.uniform(-0.15, 0.15), rnd.uniform(inner, r)
        b = out.child(Node("Bubble%d" % i, (d * math.sin(a), 0, d * math.cos(a))))
        rr = rnd.uniform(0.022, 0.042)
        b.add(ellipsoid(0, 0, 0, rr, rr * 0.7, rr, seg=10, rings=6).paint(colour, WET, ao=0))
    return out


def boiler():
    body, level = pot("#bfe4ef", r=0.31, h=0.26, y=0.99)
    basket = [tube([(0.0, 1.2, -0.22), (0.02, 1.36, -0.44)], 0.022, 8).paint(WOOD_D, SATIN),
              torus(0, 1.19, -0.1, 0.13, 0.012, seg=20, sides=5).paint(STEEL, METAL)]
    n = st(*burner(), *body, *basket, seed=4)
    n.child(flames())
    n.child(bubbles(level, 0.2, "#e9fbff"))
    return n


def broth_station(broth, pot_colour, rim, extras, seed):
    body, level = pot(broth, pot_colour, rim, r=0.40, h=0.42, y=0.97)
    n = st(*burner(), *body, *extras(level), seed=seed)
    n.child(flames(14, 0.3))
    n.child(bubbles(level, 0.24, broth, seed))
    return n


def ladle(level):
    return [tube([(0.12, level + 0.02, 0.02), (0.30, level + 0.22, -0.16), (0.36, level + 0.27, -0.24)],
                 0.018, 8).paint(STEEL, METAL),
            torus(0.11, level + 0.012, 0.03, 0.065, 0.016, seg=16, sides=6).paint(STEEL, METAL)]


def pho_extras(level):
    parts = ladle(level)
    # onion halves, ginger and star anise floating in golden broth
    for x, z in ((-0.17, -0.06), (-0.04, -0.2)):
        parts.append(ellipsoid(x, level, z, 0.085, 0.05, 0.085, lat0=0).paint("#f6e7c2", SATIN, ao=0))
        parts.append(torus(x, level + 0.05, z, 0.033, 0.006, seg=12, sides=4).paint("#c99ac0", ao=0))
    for x, z in ((-0.15, 0.16), (0.17, 0.17)):
        for k in range(8):
            parts.append(ellipsoid(0, 0, 0.033, 0.012, 0.009, 0.033, seg=8, rings=4).rot(ry=k * 45)
                         .move(x, level + 0.008, z).paint("#7a3f22", SATIN, ao=0))
    return parts


def hue_extras(level):
    parts = ladle(level)
    for i, (x, rz) in enumerate(((-0.22, 28), (-0.16, 14), (-0.10, 36))):
        stalk = tube([(0, 0, 0), (0, 0.22, 0), (0, 0.34, 0.02)], [0.03, 0.024, 0.006], 7).rot(rx=-22, rz=rz)
        parts.append(stalk.move(x, level - 0.06, -0.12 - i * 0.03).paint("#b9cf6a", SATIN))
    for x, z, ry in ((-0.12, 0.14, 30), (0.06, 0.2, -50), (0.15, -0.14, 80)):
        chili = tube([(-0.07, 0, 0), (0.0, 0.006, 0.015), (0.07, 0, 0)], [0.024, 0.028, 0.006], 8)
        parts.append(chili.rot(ry=ry).move(x, level + 0.012, z).paint("#e2231a", SATIN, ao=0))
    return parts


def grill():
    prof = [(0.0, 0.0), (0.25, 0.0), (0.30, 0.04), (0.39, 0.2), (0.43, 0.22), (0.415, 0.255), (0.36, 0.25),
            (0.31, 0.14), (0.0, 0.13)]
    parts = [lathe(prof, 26, sharp=45).move(0, 0.9, 0).paint("#c4603a", ao=0.3),
             torus(0, 1.0, 0, 0.335, 0.016, seg=28, sides=6).paint(DARK, METAL),
             rbox(0, 0.96, 0.345, 0.16, 0.08, 0.06, 0.015, 1).paint("#241a18")]
    for i in range(-3, 4):
        x = i * 0.095
        ln = 2 * math.sqrt(max(0.37 ** 2 - x * x, 0.01))
        parts.append(tube([(x, 1.163, -ln / 2), (x, 1.163, ln / 2)], 0.011, 6, caps=False).paint("#4b525a", METAL, ao=0))
    n = st(*parts, seed=5)
    glow = n.child(Node("Glow"))
    rnd = random.Random(7)
    for i in range(34):
        a, d = rnd.uniform(0, math.tau), 0.29 * math.sqrt(rnd.random())
        hot = rnd.random() < 0.55
        glow.add(ellipsoid(d * math.sin(a), 1.045 + rnd.uniform(0, 0.035), d * math.cos(a), 0.05, 0.036, 0.045,
                           seg=7, rings=4).paint("#ff6a1f" if hot else "#2b2220", GLOW if hot else MATTE, ao=0))
    return n


def coffee():
    parts = [rbox(0, 0.915, 0.02, 0.8, 0.03, 0.66, 0.012, 1).paint(WOOD_D, SATIN)]
    # raised shelf with a phin filter over the cup spot; open front so the glass stays visible
    for s in (-1, 1):
        parts.append(rbox(s * 0.27, 1.11, -0.2, 0.06, 0.38, 0.06, 0.018, 1).paint(WOOD, SATIN))
        parts.append(rbox(s * 0.2, 1.31, -0.08, 0.06, 0.05, 0.3, 0.018, 1).paint(WOOD, SATIN))
    parts.append(torus(0, 1.32, 0.0, 0.135, 0.028, seg=20, sides=6).paint(WOOD, SATIN))
    phin = [(0.0, 1.335), (0.16, 1.335), (0.168, 1.35), (0.11, 1.355), (0.115, 1.47), (0.128, 1.475),
            (0.125, 1.49), (0.09, 1.515), (0.03, 1.525), (0.0, 1.525)]
    parts.append(lathe(phin, 20, sharp=55).paint("#cfd6dc", METAL, ao=0.2))
    parts.append(cyl(0, 1.545, 0, 0.03, 0.04, 10, 0.01).paint("#cfd6dc", METAL))
    for y, h, c in ((0.97, 0.07, "#f6e8cc"), (1.045, 0.08, "#7a3f1c"), (1.092, 0.016, "#c8955c")):
        parts.append(cyl(0.3, y, -0.2, 0.085, h, 16, 0.006).paint(c, SATIN, ao=0))
    parts.append(torus(0.3, 1.102, -0.2, 0.09, 0.01, seg=16, sides=4).paint("#eefcff", WET, ao=0))
    parts.append(tube([(0.3, 1.05, -0.2), (0.36, 1.25, -0.16)], 0.012, 5).paint(RED, SATIN))
    # a tin of ground coffee and a condensed milk can beside the stand
    parts.append(cyl(-0.34, 1.02, 0.14, 0.095, 0.19, 16, 0.015).paint("#6b3b22", SATIN))
    parts.append(cyl(-0.34, 1.03, 0.14, 0.099, 0.08, 16, 0.004).paint(CREAM))
    parts.append(cyl(0.34, 0.995, 0.2, 0.075, 0.13, 16, 0.012).paint("#f2f0ea", SATIN))
    parts.append(cyl(0.34, 1.0, 0.2, 0.079, 0.06, 16, 0.004).paint(BLUE, SATIN))
    for i in range(14):
        rnd = random.Random(i)
        parts.append(ellipsoid(rnd.uniform(-0.36, -0.16), 0.942, rnd.uniform(0.22, 0.31), 0.025, 0.016, 0.018,
                               seg=8, rings=5).paint("#3f2114", SATIN))
    n = st(*parts, seed=6)
    drip = n.child(Node("Drip", (0, 1.31, 0)))
    drip.add(ellipsoid(0, 0, 0, 0.017, 0.028, 0.017, seg=8, rings=6).paint("#4a220e", WET, ao=0))
    return n


def rolling():
    parts = []
    for i in range(15):
        z = -0.28 + i * 0.043
        parts.append(tube([(-0.34, 0.923, z), (0.34, 0.923, z)], 0.02, 7, caps=False)
                     .paint("#c9d27a" if i % 2 else "#dcdd8e", SATIN, ao=0.1))
    for x in (-0.22, 0.22):
        parts.append(tube([(x, 0.945, -0.29), (x, 0.945, 0.33)], 0.006, 5).paint("#c25a35", ao=0))
    bowl = [(0.0, 0), (0.07, 0), (0.12, 0.07), (0.128, 0.09), (0.112, 0.09), (0.09, 0.04), (0.0, 0.035)]
    parts.append(lathe(bowl, 18).move(0.32, 0.9, -0.34).paint("#3e78c2", SATIN))
    parts.append(cyl(0.32, 0.965, -0.34, 0.1, 0.01, 18, 0.002).paint("#bfe9f5", WET, ao=0))
    for i, (x, c) in enumerate(((-0.36, "#f1e7cf"), (-0.3, "#e8dcc0"))):
        parts.append(cyl(-0.3, 0.915 + i * 0.012, -0.36, 0.13, 0.012, 20, 0.003).paint(c, SATIN))
    return st(*parts, seed=7)


def tray():
    """The one wooden tray under every stack of vessels; the vessels are added at runtime."""
    parts = [rbox(0, 0.915, 0, 0.74, 0.03, 0.74, 0.012, 1).paint(WOOD_L, SATIN)]
    for x, z, sx, sz in ((0, -0.355, 0.74, 0.03), (0, 0.355, 0.74, 0.03), (-0.355, 0, 0.03, 0.68),
                         (0.355, 0, 0.03, 0.68)):
        parts.append(rbox(x, 0.94, z, sx, 0.036, sz, 0.013, 1).paint(WOOD, SATIN))
    return st(*parts, seed=8)


def serve():
    parts = [rbox(0, 0.912, 0.04, 0.84, 0.024, 0.78, 0.01, 1).paint("#3aa65c", SATIN),
             rbox(0, 0.92, 0.04, 0.72, 0.016, 0.66, 0.006, 1).paint("#47bd6c", SATIN, ao=0)]
    # chevrons pointing away from the cook, toward the customers
    for z in (0.2, -0.06):
        parts.append(prism([(-0.22, z + 0.06), (0.0, z - 0.11), (0.22, z + 0.06), (0.22, z + 0.14),
                            (0.0, z - 0.02), (-0.22, z + 0.14)], 0.925, 0.945).paint("#ffd53a", GLOW, ao=0))
    for s in (-1, 1):
        parts.append(cyl(s * 0.455, 1.25, -0.44, 0.032, 0.7, 10, 0.008).paint(WOOD_D, SATIN))
    for i in range(6):
        x = -0.4125 + i * 0.165
        c = RED if i % 2 == 0 else CREAM
        slat = rbox(0, 0, 0, 0.163, 0.035, 0.3, 0.012, 1).rot(rx=24).move(x, 1.6, -0.39)
        parts.append(slat.paint(c, ao=0))
        parts.append(ellipsoid(x, 1.54, -0.255, 0.082, 0.07, 0.014, seg=12, rings=6, lat1=0).paint(c, ao=0))
    bell = [(0.0, 0), (0.11, 0), (0.115, 0.015), (0.095, 0.02), (0.085, 0.065), (0.055, 0.1), (0.0, 0.112)]
    parts.append(lathe(bell, 20).move(0.33, 0.925, -0.27).paint("#ffc432", METAL))
    parts.append(cyl(0.33, 1.05, -0.27, 0.018, 0.035, 8, 0.006).paint("#ffc432", METAL))
    return st(*parts, tiles=(RED, "#e65a44"), top=WOOD_L, seed=11)


def dirty_return():
    parts = []
    for x, z, sx, sz in ((0, -0.36, 0.82, 0.07), (0, 0.36, 0.82, 0.07), (-0.375, 0, 0.07, 0.66),
                         (0.375, 0, 0.07, 0.66)):
        parts.append(rbox(x, 0.965, z, sx, 0.13, sz, 0.028, 2).paint("#6f8fa8", SATIN))
    parts.append(rbox(0, 0.91, 0, 0.74, 0.02, 0.7, 0.005, 1).paint("#4f6a80"))
    for x, z, r in ((-0.18, 0.1, 0.07), (0.2, -0.12, 0.055), (0.12, 0.2, 0.035), (-0.1, -0.2, 0.04)):
        parts.append(ellipsoid(x, 0.921, z, r, 0.006, r * 0.8, seg=12, rings=5).paint("#b5893f", SATIN, ao=0))
    for s in (-0.1, 0.12):
        parts.append(tube([(s - 0.14, 0.935, -0.14 + s), (s + 0.16, 0.945, 0.16 + s)], 0.012, 6).paint(WOOD_L, SATIN))
    return st(*parts, tiles=("#6f8fa8", "#7c9cb4"), seed=12)


def sink():
    hole = 0.7
    parts = []
    for x, z, sx, sz in ((0, -0.34, 0.7, 0.025), (0, 0.34, 0.7, 0.025), (-0.34, 0, 0.025, 0.7),
                         (0.34, 0, 0.025, 0.7)):
        parts.append(rbox(x, 0.82, z, sx, 0.18, sz, 0.008, 1).paint("#b7c4cc", METAL, ao=0.35))
    parts.append(rbox(0, 0.73, 0, 0.72, 0.03, 0.72, 0.005, 1).paint("#93a3ad", METAL))
    parts.append(rbox(0, 0.83, 0, 0.66, 0.015, 0.66, 0.004, 1).paint("#63c7e8", WET, ao=0))
    for x, z, r in ((-0.2, 0.18, 0.06), (-0.12, 0.22, 0.045), (-0.23, 0.08, 0.035), (0.22, 0.2, 0.04),
                    (0.17, 0.25, 0.03)):
        parts.append(ellipsoid(x, 0.845, z, r, r * 0.75, r, seg=10, rings=7).paint("#ffffff", SATIN, ao=0.05))
    parts.append(tube([(0, 0.9, -0.42), (0, 1.22, -0.42), (0, 1.3, -0.36), (0, 1.3, -0.24), (0, 1.24, -0.18)],
                      0.035, 10).paint(STEEL, METAL))
    parts.append(cyl(0, 0.93, -0.42, 0.065, 0.06, 14, 0.012).paint(STEEL, METAL))
    for s, c in ((-1, RED), (1, BLUE)):
        parts.append(cyl(s * 0.15, 0.945, -0.42, 0.035, 0.09, 10, 0.012).paint(c, SATIN))
    n = st(*parts, hole=hole, tiles=(BLUE, "#3b8bd9"), seed=13)
    water = n.child(Node("Water"))
    water.add(tube([(0, 1.23, -0.18), (0, 0.84, -0.18)], 0.02, 8, caps=False).paint("#bdeeff", WET, ao=0),
              torus(0, 0.845, -0.18, 0.06, 0.012, seg=14, sides=5).paint("#e8fbff", WET, ao=0))
    return n


def trash():
    parts = [cyl(0, 0.775, 0, 0.33, 0.04, 24, 0.004).paint("#17181b"),
             lathe([(0.33, 0.77), (0.34, 0.9), (0.35, 0.905)], 24).paint("#3d4248"),
             torus(0, 0.915, 0, 0.36, 0.04, seg=28, sides=8).paint(RED, SATIN)]
    lid = [cyl(0, 0, 0, 0.3, 0.05, 24, 0.018).paint(RED, SATIN),
           rbox(0, 0.05, 0, 0.16, 0.05, 0.05, 0.018, 1).paint(DARK, SATIN)]
    parts += [m.rot(rx=-72).move(0, 1.13, -0.42) for m in lid]
    for x, z, c, ry in ((-0.1, 0.05, "#d9c49a", 30), (0.11, -0.06, "#8fbf5a", -20), (0.04, 0.13, "#f0eee6", 70)):
        parts.append(rbox(0, 0, 0, 0.13, 0.04, 0.09, 0.015, 1).rot(ry=ry).move(x, 0.81, z).paint(c))
    return st(*parts, hole=0.66, tiles=("#4e7d46", "#588c4e"), seed=14)


def planter():
    pot_prof = [(0.0, 0), (0.22, 0), (0.33, 0.24), (0.36, 0.27), (0.35, 0.31), (0.3, 0.3), (0.0, 0.27)]
    parts = [lathe(pot_prof, 22, sharp=50).move(0, 0.9, 0).paint("#3565a8", SATIN, ao=0.3),
             torus(0, 1.02, 0, 0.275, 0.018, seg=24, sides=5).paint(CREAM, SATIN)]
    rnd = random.Random(5)
    for i in range(22):
        a, el = rnd.uniform(0, math.tau), rnd.uniform(0.25, 1.35)
        d = 0.24
        leaf = ellipsoid(0, 0, 0, 0.07, 0.025, 0.13, seg=10, rings=6).rot(rx=-math.degrees(el) * 0.6)
        leaf.rot(ry=math.degrees(a))
        parts.append(leaf.move(d * math.cos(el) * math.sin(a), 1.24 + d * math.sin(el) * 0.9,
                               d * math.cos(el) * math.cos(a))
                     .paint(("#3f9c48", "#57b552", "#2f7f41")[i % 3], SATIN, ao=0.25))
    for x, y, z in ((0.16, 1.42, 0.1), (-0.12, 1.47, 0.08), (0.02, 1.38, 0.22)):
        for k in range(5):
            a = k * math.tau / 5
            parts.append(ellipsoid(x + 0.035 * math.sin(a), y, z + 0.035 * math.cos(a), 0.032, 0.02, 0.032,
                                   seg=8, rings=5).paint("#ff7fa3", SATIN, ao=0))
        parts.append(ellipsoid(x, y + 0.012, z, 0.022, 0.018, 0.022, seg=8, rings=5).paint(YELLOW, SATIN, ao=0))
    return st(*parts, seed=15)


def patch(r, y0, outline, colour, a=0.0, mat=SATIN):
    """A flat shape (x across, y up, star-shaped round its middle) wrapped onto a cylinder of
    radius r, facing the angle `a` in degrees from +Z."""
    pts = [(0.0, sum(y for _, y in outline) / len(outline))] + list(outline)
    pos, nrm = [], []
    for x, y in pts:
        ang = math.radians(a) + x / r
        pos.append((r * math.sin(ang), y0 + y, r * math.cos(ang)))
        nrm.append((math.sin(ang), 0.0, math.cos(ang)))
    n = len(outline)
    return Mesh(pos, nrm, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]).paint(colour, mat, ao=0)


def extinguisher():
    """A red bottle, origin at its foot, nozzle towards +Z. The label is on the front and the back,
    so it shows however the stand is turned."""
    red, red_d, black = "#e3281c", "#a81a12", "#23262c"
    parts = [cyl(0, 0.022, 0, 0.142, 0.044, 24, 0.012).paint(black, SATIN),
             lathe([(0.128, 0.035), (0.14, 0.06), (0.14, 0.34), (0.128, 0.385), (0.095, 0.418),
                    (0.05, 0.432), (0.0, 0.435)], 24).paint(red, WET, ao=0.22),
             cyl(0, 0.355, 0, 0.1425, 0.016, 24, 0.004).paint(red_d, SATIN),
             cyl(0, 0.445, 0, 0.052, 0.05, 14, 0.01).paint(STEEL, METAL),
             rbox(0, 0.486, 0, 0.085, 0.05, 0.085, 0.016, 2).paint(black, SATIN),
             # the grip and the lever over it, towards the back
             rbox(0, 0.497, -0.085, 0.05, 0.022, 0.12, 0.01, 1).paint(black, SATIN),
             rbox(0, 0, -0.075, 0.05, 0.022, 0.15, 0.01, 1).rot(rx=13).move(0, 0.54, 0).paint("#f5c21f", SATIN),
             torus(-0.06, 0.49, 0.0, 0.022, 0.007, seg=12, sides=4).paint("#ffd23a", METAL)]
    # the hose runs down the right side and ends in a horn that points forward
    parts.append(tube([(0.035, 0.49, 0.0), (0.12, 0.5, 0.0), (0.175, 0.45, 0.01), (0.19, 0.34, 0.03),
                       (0.178, 0.25, 0.07), (0.14, 0.245, 0.12)], 0.022, 8).paint(black, SATIN))
    horn = cyl(0, 0, 0, 0.024, 0.1, 12, 0.006, r_top=0.048).rot(rx=90)
    parts.append(horn.move(0.135, 0.248, 0.17).paint(black, SATIN))
    for a in (0, 180):
        # in narrow strips, so that the flat pieces follow the bottle
        for k in range(6):
            x = -0.096 + k * 0.032
            parts.append(patch(0.1432, 0.232, [(x, -0.09), (x + 0.032, -0.09), (x + 0.032, 0.09), (x, 0.09)],
                               "#fdf8ea", a))
        parts.append(patch(0.1472, 0.222, [(0.0, -0.066), (0.038, -0.052), (0.052, -0.012), (0.036, 0.022),
                                          (0.03, 0.002), (0.014, 0.034), (0.006, 0.08), (-0.028, 0.036),
                                          (-0.05, -0.01), (-0.038, -0.052)], "#ef4a12", a))
        parts.append(patch(0.1498, 0.207, [(0.0, -0.046), (0.022, -0.034), (0.024, -0.008), (0.002, 0.036),
                                           (-0.022, -0.006), (-0.022, -0.034)], "#ffc21c", a))
    # a little over life size, so it reads from the game camera
    return Node("Extinguisher", parts=[m.scale(1.14) for m in parts])


def stand():
    """The extinguisher's own place: a red counter, a pale top, a striped edge and a red ring."""
    red, white = "#d8261b", "#fdf6e6"
    parts = []
    edge, deep, step = 0.497, 0.105, 1.0 / 8
    for side in range(4):
        # slanted stripes along one side of the top, and on the rim below it
        for i in range(8):
            x = -0.5 + i * step
            colour = red if i % 2 == 0 else white
            lo, hi = (x, x + step), (x + 0.06, x + step + 0.06)
            quad = [(max(-edge, min(edge, lo[0])), edge), (max(-edge, min(edge, lo[1])), edge),
                    (max(-edge + deep, min(edge - deep, hi[1])), edge - deep),
                    (max(-edge + deep, min(edge - deep, hi[0])), edge - deep)]
            quad = [q for k, q in enumerate(quad) if math.dist(q, quad[k - 1]) > 1e-4]
            parts.append(prism(quad, 0.896, 0.906).paint(colour, SATIN, ao=0).rot(ry=side * 90))
            rim = rbox(x + step / 2, 0.855, 0.499, step, 0.09, 0.012, 0.0).paint(colour, SATIN, ao=0.1)
            parts.append(rim.rot(ry=side * 90))
    disc_ = cyl(0, 0.903, 0, 0.27, 0.008, 28, 0.002).paint("#ffd9a0", SATIN, ao=0)
    ring = torus(0, 0, 0, 0.27, 0.036, seg=32, sides=8).scale(1, 0.45, 1).move(0, 0.912, 0)
    parts += [disc_, ring.paint(red, SATIN, ao=0)]
    return st(*parts, tiles=("#c92a1e", "#dc3a2a"), top="#f3eddd", seed=19)


# ingredient crates: one box, only the colours differ -> (wall, rim, inside)
CRATE_COLOURS = {
    "cold": ("#2f79c9", "#62b0f0", "#174f8f"),
    "veg": ("#6cae22", "#9bd63c", "#f7eccb"),
    "veg_dark": ("#6cae22", "#9bd63c", "#1f4f27"),
    "dry": ("#a8642f", "#d9984e", "#66381c"),
}


def crate(kind):
    """Square open box on a counter; the content is added at runtime from Visuals.item()."""
    wall, rim, inside = CRATE_COLOURS[kind]
    parts = [rbox(0, 0.93, 0, 0.76, 0.04, 0.76, 0.01, 1).paint(inside, SATIN, ao=0)]
    for x, z, sx, sz in ((0, -0.39, 0.84, 0.06), (0, 0.39, 0.84, 0.06), (-0.39, 0, 0.06, 0.72),
                         (0.39, 0, 0.06, 0.72)):
        parts.append(rbox(x, 1.01, z, sx, 0.2, sz, 0.026, 2).paint(wall, SATIN))
        parts.append(rbox(x * 1.02, 1.11, z * 1.02, sx + 0.015, 0.035, sz + 0.015, 0.014, 1).paint(rim, SATIN))
    # inner lining, so the food is seen against the inside colour
    for x, z, sx, sz in ((0, -0.355, 0.72, 0.012), (0, 0.355, 0.72, 0.012), (-0.355, 0, 0.012, 0.7),
                         (0.355, 0, 0.012, 0.7)):
        parts.append(rbox(x, 1.02, z, sx, 0.145, sz, 0.0).paint(inside, SATIN, ao=0.2))
    if kind == "cold":  # a few ice cubes along the walls
        rnd = random.Random(9)
        for x, z in ((-0.3, -0.3), (-0.19, -0.31), (0.3, -0.29), (0.31, -0.17), (-0.31, 0.06), (-0.3, 0.29),
                     (0.16, 0.31), (0.29, 0.3)):
            cube = rbox(0, 0, 0, 0.085, 0.075, 0.085, 0.018, 1)
            cube.rot(rnd.uniform(-18, 18), rnd.uniform(0, 90), rnd.uniform(-12, 12))
            parts.append(cube.move(x, 0.99, z).paint("#dff4ff", WET, ao=0.1))
    return st(*parts, seed=16)


def ice_heap():
    """The content of the ice crate: big cubes filling it (no counter)."""
    rnd = random.Random(4)
    spots = [(x, 1.035, z) for z in (-0.215, 0.0, 0.215) for x in (-0.215, 0.0, 0.215)]
    spots += [(-0.12, 1.185, -0.09), (0.13, 1.19, -0.06), (0.0, 1.18, 0.13)]
    parts = []
    for i, (x, y, z) in enumerate(spots):
        tilt = 9 if y < 1.1 else 20
        cube = rbox(0, 0, 0, 0.18, 0.16, 0.18, 0.04, 2)
        cube.rot(rnd.uniform(-tilt, tilt), rnd.uniform(-28, 28), rnd.uniform(-tilt, tilt))
        parts.append(cube.move(x + rnd.uniform(-0.012, 0.012), y, z + rnd.uniform(-0.012, 0.012))
                     .paint(("#e9f9ff", "#bfe8fb", "#d5f1ff")[i % 3], WET, ao=0.3))
    return Node("Ice", parts=parts)


# --- Xuyen Viet stations ---------------------------------------------------------------------------

def disc(x, y, z, r, colour, mat=SATIN, h=0.012):
    return cyl(x, y, z, r, h, 26, 0.002).paint(colour, mat, ao=0)


def pan():
    """Wide black pan full of golden oil on a red gas stove."""
    stove = [rbox(0, 0.93, 0, 0.84, 0.06, 0.84, 0.025, 2).paint("#c8402f", SATIN),
             torus(0, 0.962, 0, 0.27, 0.02, seg=24, sides=6).paint("#22252a", METAL)]
    for i in range(3):
        stove.append(cyl(0, 0, 0, 0.038, 0.035, 10, 0.008).rot(rx=90).move(-0.3 + i * 0.12, 0.93, 0.43)
                     .paint(CREAM, SATIN))
    prof = [(0.0, 0.985), (0.33, 0.985), (0.39, 1.015), (0.43, 1.085), (0.445, 1.095), (0.425, 1.102),
            (0.4, 1.09), (0.365, 1.045), (0.0, 1.043)]
    body = [lathe(prof, 30, sharp=50).paint("#202329", METAL, ao=0.2),
            torus(0, 1.096, 0, 0.428, 0.011, seg=30, sides=5).paint("#8a949c", METAL, ao=0),
            disc(0, 1.047, 0, 0.352, "#8c6410", WET),
            disc(0, 1.049, 0, 0.25, "#a87a14", WET)]
    # long handle toward the front right, with a wooden grip
    handle = [tube([(0.29, 1.07, 0.29), (0.37, 1.1, 0.37)], 0.03, 8).paint("#2a2e34", METAL),
              tube([(0.36, 1.098, 0.36), (0.485, 1.135, 0.485)], 0.048, 10).paint(WOOD_L, SATIN)]
    n = st(*stove, *body, *handle, seed=19)
    n.child(flames(16, 0.37, 0.985))
    n.child(bubbles(1.058, 0.34, "#fff0a8", 19, inner=0.2))
    return n


def steamer():
    """Pot of boiling water, bamboo ring, cloth stretched over it, conical lid at the back."""
    water, _ = pot("#bfe4ef", r=0.34, h=0.08, y=0.97)
    parts = [*burner(), *water,
             cyl(0, 1.09, 0, 0.395, 0.07, 30, 0.012).paint("#c99a4b", SATIN, ao=0.25),
             torus(0, 1.063, 0, 0.397, 0.014, seg=32, sides=5).paint("#8a5c22", SATIN, ao=0),
             torus(0, 1.128, 0, 0.385, 0.028, seg=32, sides=6).paint("#e6bd68", SATIN, ao=0),
             disc(0, 1.128, 0, 0.36, "#f7f5ee", MATTE, 0.014),
             torus(0, 1.137, 0, 0.325, 0.008, seg=30, sides=4).paint("#cfc9b8", ao=0)]
    for k in range(10):  # the tied cloth hanging over the bamboo
        a = math.tau * k / 10 + 0.3
        flap = ellipsoid(0, 0, 0, 0.055, 0.05, 0.014, seg=10, rings=6).rot(ry=math.degrees(a))
        parts.append(flap.move(0.41 * math.sin(a), 1.1, 0.41 * math.cos(a)).paint("#efece2", ao=0.1))
    # woven conical lid leaning against the back
    lid = [lathe([(0.0, 0.0), (0.25, 0.0), (0.255, 0.02), (0.14, 0.09), (0.03, 0.15), (0.0, 0.155)], 24)
           .paint("#d9ad57", SATIN, ao=0.2),
           torus(0, 0.012, 0, 0.25, 0.018, seg=28, sides=6).paint("#8a5c22", SATIN, ao=0),
           torus(0, 0.075, 0, 0.165, 0.008, seg=22, sides=4).paint("#8a5c22", ao=0),
           cyl(0, 0.165, 0, 0.03, 0.04, 10, 0.01).paint("#8a5c22", SATIN)]
    parts += [m.rot(rx=55).move(-0.14, 1.2, -0.41) for m in lid]
    n = st(*parts, seed=20)
    n.child(flames(14, 0.3))
    return n


def whisk():
    """Steel mixing bowl of beaten egg with a big balloon whisk, eggs beside it."""
    cloth = [rbox(0, 0.904, 0, 0.86, 0.008, 0.86, 0.0).paint("#3b78c4", ao=0)]
    for k in (-0.29, 0.0, 0.29):
        cloth.append(rbox(k, 0.906, 0, 0.09, 0.008, 0.86, 0.0).paint("#78a9e0", ao=0))
        cloth.append(rbox(0, 0.908, k, 0.86, 0.008, 0.09, 0.0).paint("#78a9e0", ao=0))
    prof = [(0.0, 0.908), (0.21, 0.908), (0.3, 0.935), (0.355, 1.02), (0.375, 1.033), (0.352, 1.042),
            (0.33, 1.025), (0.29, 0.982), (0.0, 0.975)]
    bowl = [lathe(prof, 30, sharp=55).paint("#97a7b1", METAL, ao=0.25),
            torus(0, 1.035, 0, 0.362, 0.018, seg=30, sides=6).paint("#c9d4da", METAL, ao=0),
            disc(0, 0.988, 0, 0.27, "#ffc21f", WET),
            torus(0, 0.996, 0, 0.21, 0.014, seg=24, sides=4, arc=250).paint("#ffeda0", WET, ao=0)]
    # balloon whisk lying from the foam out over the right rim, handle high at the back right
    wires = []
    for k in range(4):
        a = math.pi * k / 4
        ox, oz = math.cos(a) * 0.115, math.sin(a) * 0.115
        for s_ in (1, -1):
            wires.append(tube([(0, 0.21, 0), (s_ * ox * 0.6, 0.15, s_ * oz * 0.6), (s_ * ox, 0.06, s_ * oz),
                               (s_ * ox * 0.55, 0.008, s_ * oz * 0.55), (0, -0.008, 0)], 0.015, 6)
                         .paint("#525e68", METAL, ao=0))
    wires.append(tube([(0, 0.2, 0), (0, 0.44, 0)], 0.048, 10).paint(RED, SATIN))
    wires.append(cyl(0, 0.2, 0, 0.056, 0.045, 12, 0.006).paint("#525e68", METAL))
    wires = [m.rot(rz=-50).rot(ry=28).move(0.16, 1.025, -0.08) for m in wires]
    eggs = []
    for x, z, c in ((-0.36, 0.34, "#f3d9b4"), (-0.25, 0.4, "#c98a55"), (-0.4, 0.21, "#c98a55"),
                    (0.36, 0.36, "#f3d9b4")):
        eggs.append(ellipsoid(x, 0.958, z, 0.052, 0.062, 0.052, seg=12, rings=8).paint(c, SATIN, ao=0.2))
    eggs.append(ellipsoid(0.24, 0.93, 0.4, 0.055, 0.045, 0.055, seg=12, rings=8, lat1=10)
                .paint("#fdf3df", SATIN, ao=0))
    eggs.append(ellipsoid(0.24, 0.925, 0.4, 0.028, 0.012, 0.028, seg=10, rings=6).paint("#ffaa1f", WET, ao=0))
    return st(*cloth, *bowl, *wires, *eggs, seed=21)


def rice_station(rice, grain, shade, seed, garnish):
    """Aluminium rice pot heaped with rice, wooden paddle, lid leaning at the back."""
    body = lathe([(0.0, 0.9), (0.33, 0.9), (0.375, 0.93), (0.395, 1.11), (0.42, 1.125), (0.405, 1.145),
                  (0.37, 1.135), (0.36, 1.08), (0.0, 1.08)], 30, sharp=50).paint("#8d9aa3", METAL, ao=0.3)
    parts = [body, torus(0, 1.135, 0, 0.4, 0.02, seg=32, sides=6).paint("#4d565e", METAL, ao=0),
             torus(0, 0.99, 0, 0.392, 0.012, seg=32, sides=5).paint("#4d565e", METAL, ao=0),
             ellipsoid(0, 1.11, 0, 0.365, 0.11, 0.365, seg=22, rings=8, lat0=0).paint(rice, ao=0)]
    rnd = random.Random(seed)
    for i in range(90):
        a, d = rnd.uniform(0, math.tau), 0.34 * math.sqrt(rnd.random())
        y = 1.11 + 0.11 * math.sqrt(max(1.0 - (d / 0.365) ** 2, 0.0))
        g = rbox(0, 0, 0, 0.045, 0.018, 0.022, 0.0).rot(rnd.uniform(-25, 25), rnd.uniform(0, 180), 0)
        parts.append(g.move(d * math.sin(a), y, d * math.cos(a)).paint(grain if i % 3 else shade, ao=0))
    paddle = [ellipsoid(0, 0, 0, 0.085, 0.022, 0.12, seg=14, rings=7).paint(WOOD_L, SATIN, ao=0),
              tube([(0, 0, 0.09), (0, 0, 0.36)], 0.028, 8).paint(WOOD, SATIN)]
    parts += [m.rot(rx=-32).rot(ry=55).move(0.13, 1.23, 0.07) for m in paddle]
    lid = [cyl(0, 0, 0, 0.27, 0.04, 26, 0.012).paint("#aab5bc", METAL),
           cyl(0, 0.04, 0, 0.05, 0.05, 10, 0.012).paint("#2a2e34", SATIN)]
    parts += [m.rot(rx=68).move(-0.12, 1.14, -0.42) for m in lid]
    return st(*parts, *garnish(), seed=seed)


def pandan():
    out = []
    for i, (ry, ln) in enumerate(((25, 0.26), (50, 0.21), (72, 0.17))):
        leaf = ellipsoid(0, 0, 0, 0.028, 0.008, ln / 2, seg=10, rings=5).rot(ry=ry)
        out.append(leaf.move(-0.33 + i * 0.015, 0.91 + i * 0.008, 0.36).paint("#2f9447", SATIN, ao=0))
    return out


def turmeric():
    out = []
    for x, z, ry in ((-0.38, 0.33, 20), (-0.3, 0.41, -45), (0.37, 0.39, 65), (-0.24, 0.35, 80)):
        root = tube([(-0.06, 0, 0), (0.0, 0.004, 0.012), (0.06, 0, 0)], [0.026, 0.035, 0.022], 7)
        out.append(root.rot(ry=ry).move(x, 0.93, z).paint("#e8820c", SATIN, ao=0.1))
    leaf = ellipsoid(0, 0, 0, 0.065, 0.008, 0.16, seg=12, rings=5).rot(ry=-55).move(0.3, 0.91, 0.38)
    out.append(leaf.paint("#2f9447", SATIN, ao=0))
    return out


def chili(x, y, z, ry, colour="#e2231a"):
    c = tube([(-0.065, 0, 0), (0.0, 0.006, 0.014), (0.065, 0, 0)], [0.022, 0.026, 0.006], 8)
    return c.rot(ry=ry).move(x, y, z).paint(colour, SATIN, ao=0)


def sauce_cham():
    """Round-bellied amber glass jar of fish sauce with chilli and carrot flowers, red lid behind."""
    belly = [(0.0, 0.93), (0.25, 0.93), (0.33, 0.97), (0.37, 1.04), (0.345, 1.11), (0.27, 1.16),
             (0.255, 1.215), (0.285, 1.228), (0.275, 1.242), (0.238, 1.232), (0.232, 1.14), (0.0, 1.14)]
    parts = [rbox(0, 0.915, 0, 0.8, 0.03, 0.8, 0.012, 1).paint(WOOD, SATIN),
             lathe(belly, 30, sharp=50).paint("#a84a08", WET, ao=0.3),
             torus(0, 1.232, 0, 0.262, 0.016, seg=32, sides=6).paint("#d8f2f4", WET, ao=0),
             disc(0, 1.142, 0, 0.233, "#d9700f", WET, 0.01)]
    for k in (-38, -24):  # light catching the glass
        shine = ellipsoid(0, 0, 0.368, 0.012 if k < -30 else 0.022, 0.05, 0.006, seg=8, rings=5)
        parts.append(shine.rot(ry=k).move(0, 1.045, 0).paint("#ffe2a8", GLOW, ao=0))
    lid = [cyl(0, 0, 0, 0.19, 0.045, 26, 0.014).paint(RED, SATIN),
           cyl(0, 0.045, 0, 0.05, 0.05, 10, 0.012).paint(WOOD_L, SATIN)]
    parts += [m.rot(rx=62).move(-0.22, 1.11, -0.41) for m in lid]
    for x, z in ((-0.11, -0.06), (0.02, 0.13), (-0.12, 0.09), (0.05, -0.13)):
        for k in range(5):  # carrot flowers
            a = math.tau * k / 5
            parts.append(ellipsoid(x + 0.026 * math.sin(a), 1.152, z + 0.026 * math.cos(a), 0.027, 0.01, 0.027,
                                   seg=8, rings=5).paint("#ff5f0e", SATIN, ao=0))
        parts.append(ellipsoid(x, 1.158, z, 0.016, 0.009, 0.016, seg=8, rings=5).paint("#ffd34a", SATIN, ao=0))
    for x, z, ry in ((-0.02, 0.01, 40), (0.11, 0.07, -30), (-0.15, 0.0, 100), (0.0, -0.07, 160)):
        parts.append(chili(x, 1.154, z, ry))
    for x, z in ((0.09, -0.04), (-0.06, 0.06), (0.09, 0.14), (-0.06, -0.15)):  # garlic
        parts.append(ellipsoid(x, 1.15, z, 0.028, 0.012, 0.02, seg=8, rings=5).paint("#fff3d6", SATIN, ao=0))
    parts += [tube([(0.12, 1.16, -0.04), (0.33, 1.34, -0.2), (0.39, 1.37, -0.25)], 0.019, 8).paint(WOOD_D, SATIN),
              torus(0.11, 1.158, -0.03, 0.052, 0.014, seg=16, sides=5).paint(WOOD_D, SATIN)]
    parts += [lathe([(0.0, 0.93), (0.07, 0.93), (0.11, 0.985), (0.095, 0.99), (0.0, 0.955)], 18)
              .move(-0.29, 0, 0.3).paint("#fbf7ee", SATIN)]
    parts += [chili(-0.29, 0.985, 0.3, 30), chili(-0.3, 0.975, 0.33, -50), chili(-0.28, 0.995, 0.27, 80),
              ellipsoid(0.31, 0.975, 0.32, 0.07, 0.055, 0.07, seg=14, rings=8).paint("#8fc43c", SATIN, ao=0.2),
              ellipsoid(0.33, 0.955, 0.19, 0.06, 0.028, 0.06, seg=12, rings=6).paint("#e6f08a", WET, ao=0)]
    return st(*parts, seed=22)


def quang_extras(level):
    parts = ladle(level)
    for x, z, ry in ((-0.17, -0.1, 20), (-0.05, 0.19, 140), (0.18, 0.13, 250), (-0.21, 0.09, 80)):  # shrimp
        shr = torus(0, 0, 0, 0.055, 0.025, seg=14, sides=6, arc=240).rot(ry=ry).move(x, level + 0.016, z)
        parts.append(shr.paint("#ff5a36", SATIN, ao=0))
    for x, z in ((-0.06, -0.19), (0.07, -0.21), (0.02, 0.05)):  # quail eggs
        parts.append(ellipsoid(x, level + 0.012, z, 0.052, 0.04, 0.045, seg=12, rings=7).paint("#fff6df", SATIN))
    rnd = random.Random(31)
    for i in range(16):
        a, d = rnd.uniform(0, math.tau), 0.3 * math.sqrt(rnd.random())
        parts.append(rbox(0, 0, 0, 0.03, 0.012, 0.03, 0.0).rot(ry=rnd.uniform(0, 90))
                     .move(d * math.sin(a), level + 0.008, d * math.cos(a)).paint("#2f9447", ao=0))
    return parts


def hutieu_extras(level):
    parts = ladle(level)
    for x, z in ((-0.17, -0.08), (-0.03, 0.19), (0.19, 0.12)):  # white radish rounds
        parts.append(cyl(x, level + 0.01, z, 0.085, 0.03, 18, 0.006).paint("#fdfbf0", SATIN, ao=0))
        parts.append(torus(x, level + 0.026, z, 0.048, 0.006, seg=14, sides=4).paint("#dcd9c0", ao=0))
    for x, z, ry in ((-0.14, 0.13, 30), (0.02, -0.2, -40)):  # pork bones
        parts.append(tube([(-0.075, 0, 0), (0.075, 0, 0)], 0.028, 8).rot(ry=ry).move(x, level + 0.012, z)
                     .paint("#d9b48f", SATIN))
        for s_ in (-0.085, 0.085):
            c, sn = math.cos(math.radians(ry)), math.sin(math.radians(ry))
            parts.append(ellipsoid(x + s_ * c, level + 0.016, z - s_ * sn, 0.038, 0.032, 0.038, seg=10, rings=6)
                         .paint("#f3e0c4", SATIN, ao=0))
    rnd = random.Random(33)
    for i in range(9):
        a, d = rnd.uniform(0, math.tau), 0.3 * math.sqrt(rnd.random())
        parts.append(torus(d * math.sin(a), level + 0.01, d * math.cos(a), 0.022, 0.008, seg=12, sides=4)
                     .paint("#6dbb3a", ao=0))
    return parts


def coconut_half(x, y, z, r, tilt, ry):
    shell = [ellipsoid(0, 0, 0, r, r * 0.82, r, seg=20, rings=10, lat1=0).paint("#7a4a24", ao=0.25),
             disc(0, 0.0, 0, r * 0.97, "#fdfcf6", SATIN, 0.012),
             disc(0, 0.009, 0, r * 0.6, "#cfe6ea", WET, 0.006),
             torus(0, 0.002, 0, r * 0.98, 0.024, seg=24, sides=6).paint("#6b3d1c", ao=0)]
    return [m.rot(rx=tilt).rot(ry=ry).move(x, y, z) for m in shell]


def coconut():
    """Green enamel pot of white coconut milk with cracked coconuts around it."""
    body, level = pot("#fffdf4", "#2f8a57", "#f4e6c8", r=0.29, h=0.24, y=0.93)
    parts = [rbox(0, 0.915, 0, 0.82, 0.03, 0.82, 0.012, 1).paint(WOOD_L, SATIN), *body,
             torus(0.02, level + 0.004, 0.0, 0.14, 0.012, seg=22, sides=4, arc=250).paint("#e6e0cc", WET, ao=0),
             tube([(0.08, level + 0.02, 0.02), (0.27, level + 0.2, -0.14), (0.33, level + 0.24, -0.2)],
                  0.019, 8).paint(WOOD_D, SATIN),
             ellipsoid(0.08, level + 0.012, 0.02, 0.07, 0.025, 0.07, seg=12, rings=6).paint(WOOD_D, SATIN)]
    parts += coconut_half(-0.3, 1.035, 0.3, 0.155, 32, -30)
    parts += coconut_half(0.32, 1.025, 0.31, 0.14, 28, 35)
    parts.append(ellipsoid(-0.32, 1.05, -0.32, 0.13, 0.13, 0.13, seg=16, rings=10).paint("#6b9a2f", SATIN, ao=0.3))
    parts.append(ellipsoid(-0.32, 1.175, -0.32, 0.04, 0.02, 0.04, seg=10, rings=6).paint("#c9b46a", ao=0))
    return st(*parts, seed=23)


def peanuts_pile(x, y, z, r, n, seed):
    rnd = random.Random(seed)
    out = []
    for i in range(n):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
        out.append(ellipsoid(x + d * math.sin(a), y + (1 - d / r) * 0.05 + rnd.uniform(0, 0.012),
                             z + d * math.cos(a), 0.027, 0.022, 0.024, seg=8, rings=5)
                   .paint(("#f0cd86", "#d9a558", "#f7dca0")[i % 3], SATIN, ao=0))
    return out


def peanut():
    """Navy pot of thick brown peanut sauce, crushed peanuts and pods beside it."""
    body, level = pot("#a85a1e", "#2c4c7c", "#e8d9b0", r=0.3, h=0.24, y=0.93)
    parts = [rbox(0, 0.915, 0, 0.82, 0.03, 0.82, 0.012, 1).paint(WOOD_D, SATIN), *body,
             torus(0, level + 0.006, 0, 0.17, 0.018, seg=24, sides=5, arc=270).paint("#c9772e", WET, ao=0),
             torus(0.01, level + 0.01, 0.01, 0.08, 0.015, seg=18, sides=5, arc=250).paint("#7d3c10", WET, ao=0),
             chili(-0.09, level + 0.018, 0.1, 25), chili(0.08, level + 0.018, -0.12, -55),
             tube([(0.1, level + 0.02, 0.02), (0.28, level + 0.2, -0.15), (0.34, level + 0.24, -0.21)],
                  0.019, 8).paint(STEEL, METAL),
             torus(0.09, level + 0.014, 0.03, 0.055, 0.015, seg=16, sides=5).paint(STEEL, METAL)]
    parts += peanuts_pile(-0.08, level + 0.004, -0.06, 0.08, 14, 40)
    parts.append(lathe([(0.0, 0.93), (0.1, 0.93), (0.165, 0.995), (0.148, 1.0), (0.0, 0.962)], 22)
                 .move(-0.28, 0, 0.3).paint("#fbf7ee", SATIN))
    parts += peanuts_pile(-0.28, 0.975, 0.3, 0.12, 34, 41)
    for x, z, ry in ((0.3, 0.37, 15), (0.38, 0.26, 70), (0.2, 0.41, -40)):  # pods in the shell
        c, s_ = math.cos(math.radians(ry)), math.sin(math.radians(ry))
        for k in (-0.035, 0.035):
            parts.append(ellipsoid(x + k * c, 0.962, z - k * s_, 0.048, 0.036, 0.04, seg=10, rings=7)
                         .paint("#d3a468", ao=0.2))
    return st(*parts, seed=24)


# --- counter decorations: origin at the counter top, back edge at -Z, centre disc r 0.3 kept free ----

def deco_cloth():
    """Checked cloth draped over one side edge."""
    parts = [rbox(-0.415, 0.006, 0.02, 0.19, 0.012, 0.66, 0.0).paint("#d8483a", ao=0),
             rbox(-0.505, -0.085, 0.02, 0.016, 0.19, 0.66, 0.0).paint("#c23c30", ao=0.2)]
    for x in (-0.46, -0.37):
        parts.append(rbox(x, 0.008, 0.02, 0.025, 0.012, 0.66, 0.0).paint(CREAM, ao=0))
    for z in (-0.22, -0.02, 0.18):
        parts.append(rbox(-0.415, 0.009, z, 0.19, 0.012, 0.04, 0.0).paint(CREAM, ao=0))
        parts.append(rbox(-0.508, -0.085, z, 0.016, 0.19, 0.04, 0.0).paint(CREAM, ao=0.2))
    return Node("Deco", parts=parts)


def deco_chopsticks():
    """Blue cup of chopsticks and spoons in the back corner, a toothpick pot."""
    cup = lathe([(0.0, 0.0), (0.076, 0.0), (0.09, 0.13), (0.076, 0.132), (0.07, 0.02), (0.0, 0.02)], 18)
    parts = [cup.move(0.34, 0, -0.36).paint("#2f6fc0", SATIN),
             torus(0.34, 0.09, -0.36, 0.087, 0.009, seg=18, sides=4).paint("#fbf7ee", SATIN, ao=0)]
    for i in range(7):
        a = math.tau * i / 7
        x, z = 0.34 + 0.03 * math.sin(a), -0.36 + 0.03 * math.cos(a)
        parts.append(tube([(x, 0.03, z), (x + 0.05 * math.sin(a), 0.23, z + 0.05 * math.cos(a))], 0.012, 5)
                     .paint(("#e8c178", "#b8742f", "#d94a3a")[i % 3], SATIN, ao=0))
    parts.append(cyl(0.17, 0.035, -0.4, 0.036, 0.07, 10, 0.008).paint(RED, SATIN))
    for dx, dz in ((-0.012, 0), (0.012, 0.006), (0.0, -0.012)):
        parts.append(tube([(0.17, 0.05, -0.4), (0.17 + dx * 2, 0.115, -0.4 + dz * 2)], 0.005, 4)
                     .paint("#f0d9a0", ao=0))
    return Node("Deco", parts=parts)


def deco_sauces():
    """Chilli, hoisin and fish sauce bottles along the back edge."""
    parts = [rbox(-0.29, 0.008, -0.385, 0.31, 0.016, 0.13, 0.006, 1).paint(STEEL, METAL)]
    for x, body, cap, h in ((-0.385, "#d92f1e", GREEN, 0.15), (-0.29, "#5a2614", RED, 0.17),
                            (-0.195, "#d98a1a", "#f4e6c8", 0.13)):
        parts.append(cyl(x, 0.016 + h / 2, -0.385, 0.045, h, 12, 0.015).paint(body, SATIN))
        parts.append(cyl(x, 0.016 + h * 0.5, -0.385, 0.048, h * 0.35, 12, 0.003).paint("#fbf0d0", SATIN, ao=0))
        parts.append(cyl(x, 0.016 + h + 0.025, -0.385, 0.012, 0.055, 8, 0.004, r_top=0.008).paint(cap, SATIN))
    return Node("Deco", parts=parts)


def deco_napkins():
    """A stack of folded napkins in one corner, a saucer with lime wedges in the other."""
    parts = []
    for i, c in enumerate(("#f6f2e8", "#e9e4d6", "#f6f2e8", "#e9e4d6", "#fbf8f0")):
        parts.append(rbox(0, 0, 0, 0.17, 0.018, 0.17, 0.006, 1).rot(ry=i * 4).move(-0.34, 0.012 + i * 0.019, -0.34)
                     .paint(c, ao=0))
    parts.append(rbox(0, 0, 0, 0.17, 0.006, 0.03, 0.0).rot(ry=16).move(-0.34, 0.106, -0.34).paint("#d8483a", ao=0))
    saucer = lathe([(0.0, 0.0), (0.06, 0.0), (0.1, 0.028), (0.088, 0.032), (0.0, 0.014)], 18)
    parts.append(saucer.move(0.34, 0, -0.34).paint("#fbf7ee", SATIN))
    for x, z, ry in ((0.31, -0.34, 0), (0.37, -0.36, 120), (0.35, -0.31, 240)):
        wedge = ellipsoid(0, 0, 0, 0.042, 0.028, 0.026, seg=10, rings=6).rot(ry=ry)
        parts.append(wedge.move(x, 0.042, z).paint("#8fc43c", SATIN, ao=0))
    return Node("Deco", parts=parts)


ALL = {
    "table": table, "chop": chopping, "boil": boiler, "grill": grill, "coffee": coffee, "roll": rolling,
    "broth_pho": lambda: broth_station("#f2b035", STEEL, "#f0c257", pho_extras, 17),
    "broth_hue": lambda: broth_station("#e0431f", "#c9483a", "#8f2f27", hue_extras, 18),
    "tray": tray, "serve": serve, "return": dirty_return,
    "sink": sink, "trash": trash, "planter": planter,
    "crate_cold": lambda: crate("cold"), "crate_veg": lambda: crate("veg"),
    "crate_veg_dark": lambda: crate("veg_dark"), "crate_dry": lambda: crate("dry"), "ice_heap": ice_heap,
    "pan": pan, "steamer": steamer, "whisk": whisk,
    "rice_white": lambda: rice_station("#e9e6da", "#ffffff", "#cfccc0", 25, pandan),
    "rice_yellow": lambda: rice_station("#f2b30f", "#ffcb22", "#d9920a", 26, turmeric),
    "sauce_cham": sauce_cham,
    "broth_quang": lambda: broth_station("#ff9d0a", "#7a4228", "#4f2a1a", quang_extras, 27),
    "broth_hutieu": lambda: broth_station("#f4e79a", "#f1f0ea", "#2f6fc0", hutieu_extras, 28),
    "coconut": coconut, "peanut": peanut,
    "deco_cloth": deco_cloth, "deco_chopsticks": deco_chopsticks, "deco_sauces": deco_sauces,
    "deco_napkins": deco_napkins,
    "stand": stand, "extinguisher": extinguisher,
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ALL:  # optional: only the named models
        fn = ALL[name]
        print(name, write_glb(f"{OUT}/{name}.glb", fn()), "tris")
