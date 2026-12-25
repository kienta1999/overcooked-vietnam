"""Builds assets/models/decor/*.glb (street props and signs). Run: python3 tools/art/gen_env.py

Props stand on y=0 with their front toward +Z. All shapes are original.
"""
import math
import os
import random

from artkit import (GLOW, MATTE, METAL, SATIN, WET, Node, cyl, ellipsoid, lathe, rbox, text, torus, tube,
                    write_glb)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/decor")
FONT = os.path.join(ROOT, "assets/fonts/world/Baloo2-wght.ttf")

RED, YELLOW, GREEN, BLUE, TEAL = "#d94a3a", "#f7bb2b", "#3f9d55", "#2f79c9", "#2e9c90"
CREAM, WOOD, WOOD_L, WOOD_D, DARK, STEEL = "#f4e6c8", "#a9693a", "#d29b5c", "#70432a", "#353a42", "#cfd6da"


def prop(*parts):
    n = Node("Prop")
    n.add(*parts)
    return n


def stool(colour=RED):
    parts = [rbox(0, 0.42, 0, 0.36, 0.06, 0.36, 0.028, 2).paint(colour, SATIN),
             cyl(0, 0.453, 0, 0.055, 0.008, 12, 0.002).paint("#9c2d22", SATIN)]
    for x in (-1, 1):
        for z in (-1, 1):
            parts.append(tube([(x * 0.13, 0.41, z * 0.13), (x * 0.18, 0.0, z * 0.18)], [0.038, 0.028], 7)
                         .paint(colour, SATIN, ao=0.25))
    for x, z, sx, sz in ((0, -0.15, 0.3, 0.025), (0, 0.15, 0.3, 0.025), (-0.15, 0, 0.025, 0.3), (0.15, 0, 0.025, 0.3)):
        parts.append(rbox(x, 0.17, z, sx, 0.035, sz, 0.01, 1).paint(colour, SATIN))
    return parts


def table_set():
    """Low steel table with bowls, chopsticks and a condiment tray."""
    parts = [cyl(0, 0.6, 0, 0.46, 0.05, 28, 0.02).paint(STEEL, METAL),
             torus(0, 0.6, 0, 0.455, 0.014, seg=30, sides=5).paint("#aab4bb", METAL)]
    for a in range(4):
        x, z = math.sin(a * math.pi / 2 + 0.78), math.cos(a * math.pi / 2 + 0.78)
        parts.append(tube([(x * 0.25, 0.58, z * 0.25), (x * 0.34, 0.0, z * 0.34)], 0.025, 7).paint("#8e99a0", METAL))
    for x, z in ((-0.2, 0.12), (0.2, -0.1)):
        parts.append(lathe([(0, 0), (0.06, 0), (0.12, 0.08), (0.108, 0.088), (0.05, 0.03), (0, 0.028)], 16)
                     .move(x, 0.625, z).paint("#fbf6ea", SATIN))
        parts.append(cyl(x, 0.68, z, 0.095, 0.01, 16, 0.002).paint("#eea83a", WET, ao=0))
        for s in (0, 0.035):
            parts.append(tube([(x - 0.1, 0.72, z + 0.1 + s), (x + 0.14, 0.7, z - 0.02 + s)], 0.007, 5).paint(WOOD_L))
    parts.append(rbox(0.05, 0.645, 0.24, 0.24, 0.035, 0.13, 0.012, 1).paint(WOOD_D, SATIN))
    for k, c in enumerate(("#d8281c", "#7a3514", "#8fbf3c")):
        parts.append(cyl(-0.02 + k * 0.07, 0.705, 0.24, 0.028, 0.09, 10, 0.01).paint(c, SATIN))
    return parts


def scooter(body="#3fb2a6"):
    """A generic step-through scooter, facing +X."""
    parts = []
    for x in (-0.52, 0.55):
        parts.append(torus(0, 0, 0, 0.2, 0.072, seg=24, sides=8).rot(rx=90).move(x, 0.272, 0).paint("#24252a"))
        parts.append(cyl(0, 0, 0, 0.11, 0.09, 16, 0.02).rot(rx=90).move(x, 0.272, 0).paint(STEEL, METAL))
    parts += [ellipsoid(-0.36, 0.55, 0, 0.42, 0.21, 0.18).paint(body, SATIN, ao=0.3),
              rbox(0.02, 0.35, 0, 0.5, 0.09, 0.28, 0.04, 2).paint(DARK),
              rbox(-0.36, 0.75, 0, 0.6, 0.11, 0.23, 0.05, 2).paint("#47302a", SATIN),
              rbox(0.35, 0.55, 0, 0.14, 0.55, 0.3, 0.06, 2).rot().paint(body, SATIN, ao=0.25),
              tube([(0.55, 0.3, 0), (0.42, 0.9, 0)], 0.05, 9).paint(STEEL, METAL),
              ellipsoid(0.42, 0.92, 0, 0.12, 0.11, 0.15).paint(body, SATIN),
              ellipsoid(0.52, 0.93, 0, 0.04, 0.065, 0.075).paint("#fff1b8", GLOW, ao=0),
              tube([(0.4, 0.99, -0.3), (0.38, 0.99, 0.3)], 0.022, 7).paint(DARK, METAL),
              ellipsoid(0.55, 0.47, 0, 0.23, 0.07, 0.11).paint(body, SATIN),
              rbox(-0.76, 0.6, 0, 0.05, 0.08, 0.14, 0.02, 1).paint("#ff4a3a", GLOW, ao=0)]
    for z in (-0.26, 0.26):
        parts.append(ellipsoid(0.37, 1.1, z, 0.035, 0.05, 0.05, seg=10, rings=6).paint(STEEL, METAL))
        parts.append(tube([(0.39, 0.99, z * 0.95), (0.37, 1.08, z)], 0.01, 5).paint(DARK, METAL))
    return parts


def leaf(length, width, colour, droop=0.3):
    pts = [(0, 0, 0), (0, length * 0.3, length * 0.35), (0, length * (0.45 - droop), length * 0.75),
           (0, length * (0.45 - droop * 1.8), length)]
    m = tube(pts, [width * 0.15, width, width * 0.7, width * 0.08], 8, caps=False)
    m.pos[:, 1] = m.pos[:, 1]
    return m.paint(colour, SATIN, ao=0.2)


def plant_bush(seed=1, flowers=None):
    rnd = random.Random(seed)
    pot = [(0, 0), (0.16, 0), (0.23, 0.3), (0.26, 0.32), (0.24, 0.36), (0.2, 0.34), (0, 0.3)]
    parts = [lathe(pot, 18, sharp=50).paint("#bd643f", ao=0.3)]
    greens = ("#2f8a43", "#47a64e", "#6fbf4a")
    for _ in range(11):
        x, y, z = rnd.uniform(-0.16, 0.16), rnd.uniform(0.42, 0.66), rnd.uniform(-0.16, 0.16)
        r = rnd.uniform(0.11, 0.18)
        parts.append(ellipsoid(x, y, z, r, r * 0.85, r, seg=10, rings=7).paint(rnd.choice(greens), ao=0.35))
    if flowers:
        for _ in range(12):
            a, b = rnd.uniform(0, math.tau), rnd.uniform(0.1, 1.2)
            parts.append(ellipsoid(0.27 * math.cos(b) * math.sin(a), 0.56 + 0.22 * math.sin(b),
                                   0.27 * math.cos(b) * math.cos(a), 0.045, 0.035, 0.045, seg=8, rings=5)
                         .paint(flowers, SATIN, ao=0))
    return parts


def plant_banana(seed=2):
    rnd = random.Random(seed)
    parts = [lathe([(0, 0), (0.24, 0), (0.33, 0.38), (0.35, 0.42), (0.29, 0.42), (0, 0.36)], 18, sharp=50)
             .paint("#3565a8", SATIN, ao=0.3),
             tube([(0, 0.35, 0), (0.02, 0.85, 0.0), (0.0, 1.25, 0.02)], [0.07, 0.055, 0.035], 9).paint("#7a9a3c")]
    for i in range(9):
        ly = leaf(rnd.uniform(0.65, 0.95), rnd.uniform(0.11, 0.15), ("#3c9a46", "#5cb54c", "#2f8440")[i % 3],
                  rnd.uniform(0.15, 0.4))
        parts.append(ly.scale(1.0, 1.0, 1.0).rot(ry=i * 40 + rnd.uniform(-15, 15))
                     .move(0, rnd.uniform(0.85, 1.25), 0))
    return parts


def bamboo(seed=3):
    rnd = random.Random(seed)
    parts = [rbox(0, 0.17, 0, 0.8, 0.34, 0.34, 0.05, 2).paint("#8a5a3a", ao=0.3)]
    for i in range(6):
        x, z = -0.3 + i * 0.12, rnd.uniform(-0.07, 0.07)
        h = rnd.uniform(1.0, 1.5)
        parts.append(tube([(x, 0.3, z), (x + rnd.uniform(-0.05, 0.05), h, z)], 0.022, 6).paint("#8fb43e", SATIN))
        for k in range(6):
            ly = leaf(0.24, 0.028, "#4f9e3f" if k % 2 else "#73b84a", 0.35)
            parts.append(ly.rot(ry=rnd.uniform(0, 360)).move(x, h - k * 0.12, z))
    return parts


def pole():
    """Utility pole with cross arms and a transformer."""
    parts = [cyl(0, 1.7, 0, 0.11, 3.4, 10, 0.02, r_top=0.085).paint("#9b948a", ao=0.3),
             rbox(0, 3.25, 0, 1.1, 0.09, 0.09, 0.02, 1).paint(DARK),
             rbox(0, 2.95, 0, 0.8, 0.08, 0.08, 0.02, 1).paint(DARK),
             cyl(0.2, 2.45, 0, 0.17, 0.4, 12, 0.04).paint("#7f8b92", METAL)]
    for x in (-0.48, -0.25, 0.25, 0.48):
        parts.append(cyl(x, 3.34, 0, 0.035, 0.09, 8, 0.015).paint("#eef2f2", SATIN))
    for i in range(3):
        parts.append(torus(0, 1.9 + i * 0.07, 0, 0.14, 0.012, seg=14, sides=4).paint("#1d1e22"))
    return parts


def parasol(c1=RED, c2=CREAM, r=1.0, h=1.9):
    parts = [cyl(0, h / 2, 0, 0.035, h, 8, 0.008).paint(STEEL, METAL),
             cyl(0, 0.05, 0, 0.26, 0.1, 16, 0.03).paint(DARK),
             ellipsoid(0, h + 0.36, 0, 0.06, 0.06, 0.06, seg=8, rings=5).paint(YELLOW, SATIN)]
    for i in range(8):
        a0, a1 = math.tau * i / 8, math.tau * (i + 1) / 8
        import numpy as np
        from artkit import Mesh
        top = np.array((0, h + 0.33, 0))
        p0 = np.array((r * math.sin(a0), h, r * math.cos(a0)))
        p1 = np.array((r * math.sin(a1), h, r * math.cos(a1)))
        mid = (p0 + p1) / 2 + np.array((0, -0.03, 0))
        n = np.cross(p0 - top, p1 - top)
        n /= np.linalg.norm(n)
        if n[1] < 0:
            n = -n
        col = c1 if i % 2 == 0 else c2
        parts.append(Mesh([top, p0, mid, p1], [n] * 4, [(0, 1, 2), (0, 2, 3)]).paint(col, SATIN, ao=0.05))
        parts.append(Mesh([top, p0, mid, p1], [-n] * 4, [(0, 1, 2), (0, 2, 3)]).move(0, -0.012, 0).paint(col, ao=0.3))
        am = (a0 + a1) / 2
        parts.append(ellipsoid(0, 0, 0, r * 0.36, 0.09, 0.02, seg=10, rings=6, lat1=0).rot(ry=math.degrees(am))
                     .move(r * 0.91 * math.sin(am), h - 0.012, r * 0.91 * math.cos(am)).paint(col, ao=0))
        parts.append(tube([top, p0], 0.012, 4, caps=False).paint(WOOD_D))
    return parts


def lantern(colour, shape=0):
    """Silk lantern, hanging point at y=0."""
    r, h = [(0.22, 0.36), (0.17, 0.46), (0.27, 0.26)][shape]
    cy = -0.12 - h / 2
    parts = [ellipsoid(0, cy, 0, r, h / 2, r, seg=12, rings=8).paint(colour, GLOW if shape == 0 else SATIN, ao=0.1)]
    for k in range(8):
        a = math.tau * k / 8
        pts = [(math.sin(a) * r * math.cos(t) * 1.015, cy + h / 2 * math.sin(t), math.cos(a) * r * math.cos(t) * 1.015)
               for t in [math.radians(v) for v in range(-78, 79, 39)]]
        parts.append(tube(pts, 0.008, 4, caps=False).paint("#ffd98a", GLOW, ao=0))
    for y in (cy + h / 2, cy - h / 2):
        parts.append(cyl(0, y, 0, r * 0.38, 0.05, 12, 0.012).paint(WOOD_D, SATIN))
    parts.append(tube([(0, 0, 0), (0, cy + h / 2, 0)], 0.008, 4).paint(DARK))
    parts.append(tube([(0, cy - h / 2, 0), (0, cy - h / 2 - 0.16, 0)], [0.02, 0.04], 7).paint("#e8b12e", SATIN))
    return parts


def bulb():
    return [cyl(0, -0.035, 0, 0.035, 0.07, 8, 0.01).paint(DARK),
            ellipsoid(0, -0.12, 0, 0.065, 0.075, 0.065, seg=10, rings=7).paint("#ffd27a", GLOW, ao=0)]


def shutter_window(frame="#2f7f6c"):
    """Window with open wooden shutters, centred at y=0, front +Z."""
    parts = [rbox(0, 0, 0.0, 0.82, 0.92, 0.06, 0.015, 1).paint("#3a2b26"),
             rbox(0, 0, 0.035, 0.72, 0.82, 0.02, 0.004, 1).paint("#ffd98e", GLOW, ao=0.4),
             rbox(0, 0.48, 0.05, 0.94, 0.09, 0.12, 0.025, 1).paint(frame, SATIN),
             rbox(0, -0.48, 0.07, 0.96, 0.09, 0.18, 0.025, 1).paint(frame, SATIN)]
    for x in (-0.17, 0.17):
        parts.append(rbox(x, 0, 0.055, 0.03, 0.84, 0.03, 0.008, 1).paint(frame, SATIN))
    for s in (-1, 1):
        parts.append(rbox(s * 0.62, 0, 0.045, 0.36, 0.88, 0.05, 0.015, 1).paint(frame, SATIN))
        for i in range(6):
            parts.append(rbox(s * 0.62, -0.32 + i * 0.128, 0.075, 0.27, 0.07, 0.025, 0.01, 1).rot().paint("#3d9a83", SATIN))
    return parts


def door(colour="#2f7f6c"):
    parts = [rbox(0, 0.85, 0, 1.3, 1.7, 0.08, 0.02, 1).paint("#4b2f22"),
             rbox(0, 1.74, 0.04, 1.44, 0.12, 0.14, 0.03, 1).paint(WOOD_D, SATIN)]
    for s in (-1, 1):
        parts.append(rbox(s * 0.31, 0.83, 0.05, 0.58, 1.62, 0.05, 0.018, 1).paint(colour, SATIN))
        for y in (0.45, 1.2):
            parts.append(rbox(s * 0.31, y, 0.085, 0.4, 0.55, 0.025, 0.012, 1).paint("#3d9a83", SATIN))
        parts.append(ellipsoid(s * 0.08, 0.82, 0.11, 0.035, 0.035, 0.035, seg=8, rings=5).paint(YELLOW, METAL))
    return parts


def awning(width, c1, c2=CREAM, depth=0.75):
    """Striped sloped canopy hanging from a wall at z=0, top edge at y=0."""
    n = max(int(width / 0.3), 2)
    w = width / n
    parts = [tube([(-width / 2, 0.02, 0.02), (width / 2, 0.02, 0.02)], 0.03, 6).paint(WOOD_D)]
    for i in range(n):
        x = -width / 2 + w * (i + 0.5)
        c = c1 if i % 2 == 0 else c2
        parts.append(rbox(0, 0, depth / 2, w * 1.01, 0.035, depth, 0.012, 1).rot(rx=22).move(x, 0, 0).paint(c, SATIN, ao=0))
        parts.append(ellipsoid(x, -depth * 0.37, depth * 0.93, w / 2, 0.11, 0.016, seg=8, rings=3, lat1=0).paint(c, ao=0))
    return parts


def sign(string, board, ink, width, height=0.52, size=None, trim=YELLOW):
    """Painted sign board centred on the origin, front +Z."""
    size = size or height * 0.72
    parts = [rbox(0, 0, 0, width + 0.12, height + 0.12, 0.08, 0.035, 2).paint(trim, SATIN, ao=0),
             rbox(0, 0, 0.022, width, height, 0.06, 0.02, 1).paint(board, SATIN, ao=0.25)]
    t = text(string, size, 0.035, FONT, bold=0.018)
    span = t.pos[:, 0].max() - t.pos[:, 0].min()
    fit = min(1.0, width * 0.9 / span)
    mid = (t.pos[:, 1].max() + t.pos[:, 1].min()) / 2
    t.move(0, -mid, 0).scale(fit, fit, 1).move(0, 0, 0.065)
    parts.append(t.paint(ink, GLOW if board in (RED, "#1f4f8f") else SATIN, ao=0))
    for s in (-1, 1):
        parts.append(ellipsoid(s * (width / 2 + 0.02), height / 2 + 0.02, 0.05, 0.028, 0.028, 0.02, seg=8, rings=5)
                     .paint(CREAM, GLOW, ao=0))
    return parts


def stall(c1, c2, goods, seed=4):
    """Night market stall: counter, goods, four posts and a striped roof. About 1.8 m wide."""
    rnd = random.Random(seed)
    parts = [rbox(0, 0.38, 0, 1.7, 0.76, 0.7, 0.04, 2).paint(WOOD, ao=0.3),
             rbox(0, 0.8, 0.03, 1.82, 0.08, 0.82, 0.025, 1).paint(WOOD_L, SATIN),
             rbox(0, 0.45, 0.365, 1.6, 0.5, 0.02, 0.008, 1).paint(c1, SATIN)]
    for i in range(5):
        parts.append(ellipsoid(-0.64 + i * 0.32, 0.45, 0.375, 0.09, 0.09, 0.012, seg=8, rings=3).paint(c2, ao=0))
    for x in (-0.86, 0.86):
        for z in (-0.34, 0.34):
            parts.append(cyl(x, 0.95, z, 0.03, 1.9, 7, 0.008).paint(WOOD_D))
    parts += [m.move(0, 1.99, -0.45) for m in awning(1.96, c1, c2, 1.05)]
    for i in range(20):
        x, z = -0.72 + (i % 10) * 0.16, -0.08 + (i // 10) * 0.2
        r = rnd.uniform(0.065, 0.085)
        parts.append(ellipsoid(x, 0.84 + r * 0.7, z, r, r * 0.85, r, seg=6, rings=4)
                     .paint(goods[(i // 4) % len(goods)], SATIN, ao=0.25))
    return parts


def crate_stack():
    parts = []
    for x, y, z, c, ry in ((-0.22, 0, 0.0, "#2f79c9", 5), (0.28, 0, 0.05, "#d94a3a", -8), (-0.14, 0.3, 0.0, "#f0b02e", -4)):
        box = [rbox(0, 0.14, 0, 0.44, 0.28, 0.36, 0.035, 2).paint(c, SATIN, ao=0.3),
               rbox(0, 0.285, 0, 0.37, 0.012, 0.29, 0.004, 1).paint("#2a2421")]
        for k in range(-1, 2):
            box.append(rbox(k * 0.11, 0.14, 0.183, 0.055, 0.17, 0.008, 0.003, 1).paint("#2a2421"))
        for k in range(6):
            box.append(cyl(-0.12 + (k % 3) * 0.12, 0.31, -0.06 + (k // 3) * 0.12, 0.033, 0.08, 8, 0.012)
                       .paint("#3f8f55", SATIN))
        parts += [m.rot(ry=ry).move(x, y, z) for m in box]
    return parts


def jar_shelf():
    parts = [rbox(0, 0.45, 0, 1.2, 0.9, 0.42, 0.035, 2).paint(WOOD, ao=0.3),
             rbox(0, 0.92, 0, 1.3, 0.06, 0.5, 0.02, 1).paint(WOOD_L, SATIN)]
    for i, c in enumerate(("#e5862b", "#c33a28", "#8aa83c", "#e7c14a")):
        x = -0.42 + i * 0.28
        parts += [lathe([(0, 0), (0.09, 0), (0.11, 0.05), (0.11, 0.2), (0.06, 0.25), (0, 0.25)], 14)
                  .move(x, 0.95, 0).paint(c, WET, ao=0.1),
                  cyl(x, 1.225, 0, 0.07, 0.05, 12, 0.012).paint(RED, SATIN)]
    return parts


def cart_wheel():
    """Big spoked wheel in the YZ plane, centre at y=0.42."""
    parts = [torus(0, 0, 0, 0.36, 0.055, seg=30, sides=8).rot(rz=90).move(0, 0.42, 0).paint("#2b2c31"),
             torus(0, 0, 0, 0.3, 0.03, seg=30, sides=6).rot(rz=90).move(0, 0.42, 0).paint(YELLOW, SATIN),
             cyl(0, 0, 0, 0.08, 0.12, 14, 0.025).rot(rz=90).move(0, 0.42, 0).paint(RED, SATIN)]
    for k in range(8):
        a = math.tau * k / 8
        parts.append(tube([(0, 0.42, 0), (0, 0.42 + 0.3 * math.cos(a), 0.3 * math.sin(a))], 0.018, 6).paint(YELLOW, SATIN))
    return parts


def glass_case():
    """Bread display cabinet that stands on the far side of the cart."""
    parts = [rbox(0, 0.45, 0, 2.6, 0.9, 0.55, 0.05, 2).paint(RED, SATIN, ao=0.3),
             rbox(0, 0.94, 0, 2.72, 0.08, 0.64, 0.025, 1).paint(YELLOW, SATIN)]
    for x in (-1.25, 0, 1.25):
        parts.append(rbox(x, 1.21, 0.22, 0.05, 0.46, 0.05, 0.015, 1).paint(STEEL, METAL))
        parts.append(rbox(x, 1.21, -0.22, 0.05, 0.46, 0.05, 0.015, 1).paint(STEEL, METAL))
    parts.append(rbox(0, 1.47, 0, 2.62, 0.06, 0.56, 0.02, 1).paint(RED, SATIN))
    rnd = random.Random(8)
    for i in range(18):
        x = -1.08 + (i % 9) * 0.27
        y = 1.05 + (i // 9) * 0.11
        loaf = ellipsoid(0, 0, 0, 0.075, 0.062, 0.2, seg=10, rings=7).paint("#e8a449", SATIN, ao=0.3)
        parts.append(loaf.rot(ry=rnd.uniform(-12, 12)).move(x, y, 0.0))
    for i in range(6):
        parts.append(ellipsoid(-1.0 + i * 0.4, 0.5, 0.285, 0.13, 0.13, 0.014, seg=14, rings=7).paint(CREAM, ao=0))
    return parts


ALL = {
    "stool_red": lambda: stool(RED), "stool_blue": lambda: stool(BLUE), "table_set": table_set,
    "scooter": scooter, "scooter_red": lambda: scooter("#d9503f"), "plant_bush": plant_bush,
    "plant_flower": lambda: plant_bush(6, "#ff7fa3"), "plant_yellow": lambda: plant_bush(7, "#ffd23a"),
    "plant_banana": plant_banana, "bamboo": bamboo, "pole": pole, "parasol": parasol,
    "parasol_blue": lambda: parasol("#2f8fd0", "#f7c33a"), "bulb": bulb, "window": shutter_window,
    "door": door, "awning_red": lambda: awning(3.0, RED), "awning_green": lambda: awning(3.0, "#2f9e76"),
    "crates": crate_stack, "jars": jar_shelf, "wheel": cart_wheel, "glass_case": glass_case,
    "stall_red": lambda: stall(RED, CREAM, ("#ff8a2a", "#e8352a", "#ffd23a"), 4),
    "stall_blue": lambda: stall("#2f79c9", CREAM, ("#8fc043", "#f2e2b0", "#c9497a"), 5),
    "stall_green": lambda: stall("#2f9e76", "#ffe08a", ("#f0a23c", "#e86a5a", "#9ccf5a"), 6),
    "sign_pho": lambda: sign("PHỞ", RED, "#fff1c0", 1.7, 0.7),
    "sign_pho_long": lambda: sign("PHỞ BÒ GIA TRUYỀN", "#2f7f6c", "#fff1c0", 3.4, 0.44),
    "sign_banhmi": lambda: sign("BÁNH MÌ", RED, "#ffe27a", 2.3, 0.6),
    "sign_caphe": lambda: sign("CÀ PHÊ", "#5a3424", "#ffe9c2", 1.5, 0.46),
    "sign_chodem": lambda: sign("CHỢ ĐÊM", "#1f4f8f", "#ffe27a", 2.4, 0.64),
    "sign_bunbo": lambda: sign("BÚN BÒ HUẾ", "#8f2f27", "#ffe27a", 2.4, 0.5),
    "sign_hoian": lambda: sign("PHỐ CỔ", "#70432a", "#ffdf8a", 1.7, 0.5),
    "sign_goicuon": lambda: sign("GỎI CUỐN", "#2f7f6c", "#fff1c0", 1.7, 0.46),
    "sign_quan": lambda: sign("QUÁN ĂN MƯA", "#1f4f8f", "#fff1c0", 2.6, 0.48),
}
for _i, _c in enumerate(("#e8352a", "#ffb81f", "#2fb07a", "#3a7be0", "#d64a9a", "#ff7a1f")):
    ALL["lantern%d" % _i] = (lambda c=_c, s=_i % 3: lantern(c, s))

if __name__ == "__main__":
    import sys

    from gen_env_xv import MODELS

    ALL.update(MODELS)
    os.makedirs(OUT, exist_ok=True)
    # names on the command line rebuild only those props
    for name in sys.argv[1:] or ALL:
        print(name, write_glb(f"{OUT}/{name}.glb", prop(*ALL[name]())), end="; ")
