"""Builds assets/models/stations/*.glb. Run: python3 tools/art/gen_stations.py

One 1x1 m tile each, counter top at 0.9 m, front toward +Z. Nodes named Bubbles, Glow, Drip,
Water and Glass are animated or given special materials by scripts/visual/station_art.gd.
"""
import math
import os
import random

from artkit import (GLOW, MATTE, METAL, SATIN, WET, Node, cyl, ellipsoid, lathe, prism, rbox, torus,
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


def bubbles(y, r, colour, seed=3):
    rnd = random.Random(seed)
    out = Node("Bubbles", (0, y, 0))
    for i in range(9):
        a, d = rnd.uniform(0, math.tau), r * math.sqrt(rnd.random())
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


def bowl_mesh(y, x=0.0, z=0.0):
    prof = [(0.0, 0), (0.1, 0), (0.11, 0.025), (0.2, 0.09), (0.245, 0.17), (0.232, 0.182), (0.215, 0.168),
            (0.18, 0.1), (0.09, 0.05), (0.0, 0.045)]
    return [lathe(prof, 22, sharp=55).move(x, y, z).paint("#fbf7ee", SATIN, ao=0.18),
            lathe([(0.212, 0.11), (0.232, 0.135)], 22).move(x, y, z).paint(BLUE, SATIN, ao=0)]


def plate_mesh(y, x=0.0, z=0.0):
    prof = [(0.0, 0), (0.17, 0), (0.29, 0.035), (0.3, 0.048), (0.27, 0.05), (0.18, 0.024), (0.0, 0.022)]
    return [lathe(prof, 26, sharp=55).move(x, y, z).paint("#fbf7ee", SATIN, ao=0.15),
            torus(x, y + 0.048, z, 0.278, 0.007, seg=28, sides=4).paint(GREEN, SATIN, ao=0)]


def bowls():
    parts = [rbox(0, 0.915, 0, 0.62, 0.03, 0.62, 0.012, 1).paint(WOOD, SATIN)]
    for i in range(4):
        parts += bowl_mesh(0.93 + i * 0.075)
    return st(*parts, seed=8)


def plates():
    parts = [rbox(0, 0.915, 0, 0.66, 0.03, 0.66, 0.012, 1).paint(WOOD, SATIN)]
    for i in range(6):
        parts += plate_mesh(0.93 + i * 0.045)
    return st(*parts, seed=9)


def glasses():
    n = st(rbox(0, 0.92, 0, 0.74, 0.04, 0.62, 0.016, 1).paint(RED, SATIN), seed=10)
    glass = n.child(Node("Glass"))
    for x, z in ((-0.2, -0.13), (0.03, -0.13), (0.26, -0.13), (-0.2, 0.13), (0.03, 0.13), (0.26, 0.13)):
        prof = [(0.0, 0), (0.07, 0), (0.095, 0.24), (0.102, 0.245), (0.088, 0.248), (0.066, 0.02), (0.0, 0.018)]
        glass.add(lathe(prof, 16).move(x - 0.03, 0.942, z).paint("#cdeef5", WET, ao=0))
        n.add(torus(x - 0.03, 1.188, z, 0.095, 0.008, seg=18, sides=4).paint("#eefcff", WET, ao=0),
              cyl(x - 0.03, 0.95, z, 0.068, 0.014, 14, 0.003).paint("#a9d8e6", WET, ao=0))
    return n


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


def crate(kind):
    """Container on a counter; the content is added at runtime from Visuals.item()."""
    parts = []
    if kind == "wood":
        parts.append(rbox(0, 0.93, 0, 0.8, 0.03, 0.8, 0.008, 1).paint(WOOD_D))
        for y in (0.975, 1.08):
            for x, z, sx, sz in ((0, -0.4, 0.84, 0.05), (0, 0.4, 0.84, 0.05), (-0.4, 0, 0.05, 0.76),
                                 (0.4, 0, 0.05, 0.76)):
                parts.append(rbox(x, y, z, sx, 0.082, sz, 0.016, 1).paint(WOOD_L, ao=0.2))
        for x in (-0.405, 0.405):
            for z in (-0.405, 0.405):
                parts.append(rbox(x, 1.035, z, 0.08, 0.24, 0.08, 0.02, 1).paint(WOOD))
    elif kind == "basket":
        prof = [(0.0, 0), (0.32, 0), (0.4, 0.08), (0.445, 0.2), (0.42, 0.21), (0.38, 0.09), (0.0, 0.05)]
        parts.append(lathe(prof, 26).move(0, 0.9, 0).paint("#cf9a4e", ao=0.3))
        for y, r in ((0.945, 0.385), (1.0, 0.425)):
            parts.append(torus(0, y, 0, r, 0.014, seg=30, sides=5).paint("#a8732f"))
        parts.append(torus(0, 1.11, 0, 0.432, 0.026, seg=30, sides=7).paint("#b98341", SATIN))
        parts.append(cyl(0, 0.96, 0, 0.37, 0.02, 24, 0.004).paint("#5fa64e"))
    else:  # blue plastic tub on crushed ice
        for x, z, sx, sz in ((0, -0.39, 0.84, 0.06), (0, 0.39, 0.84, 0.06), (-0.39, 0, 0.06, 0.72),
                             (0.39, 0, 0.06, 0.72)):
            parts.append(rbox(x, 1.01, z, sx, 0.2, sz, 0.026, 2).paint(BLUE, SATIN))
            parts.append(rbox(x * 1.02, 1.11, z * 1.02, sx + 0.015, 0.035, sz + 0.015, 0.014, 1).paint("#55a2e8", SATIN))
        parts.append(rbox(0, 0.93, 0, 0.76, 0.04, 0.76, 0.01, 1).paint("#cfeaf6", WET))
        rnd = random.Random(9)
        for _ in range(30):
            parts.append(rbox(0, 0, 0, 0.09, 0.06, 0.08, 0.018, 1).rot(rnd.uniform(-20, 20), rnd.uniform(0, 90), 0)
                         .move(rnd.uniform(-0.31, 0.31), 0.96, rnd.uniform(-0.31, 0.31)).paint("#e8f8ff", WET, ao=0))
    return st(*parts, seed=16)


ALL = {
    "table": table, "chop": chopping, "boil": boiler, "grill": grill, "coffee": coffee, "roll": rolling,
    "broth_pho": lambda: broth_station("#f2b035", STEEL, "#f0c257", pho_extras, 17),
    "broth_hue": lambda: broth_station("#e0431f", "#c9483a", "#8f2f27", hue_extras, 18),
    "bowls": bowls, "plates": plates, "glasses": glasses, "serve": serve, "return": dirty_return,
    "sink": sink, "trash": trash, "planter": planter,
    "crate_wood": lambda: crate("wood"), "crate_basket": lambda: crate("basket"), "crate_tub": lambda: crate("tub"),
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in ALL.items():
        print(name, write_glb(f"{OUT}/{name}.glb", fn()), "tris")
