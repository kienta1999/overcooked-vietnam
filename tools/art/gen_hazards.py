"""Moving obstacles and their furniture: the Hà Nội train, Sài Gòn scooters, the Hội An boat.

    python3 tools/art/gen_hazards.py [names]      (writes assets/models/hazards/)

Vehicles face +Z with the origin on the ground at their middle.
"""
import math
import os
import random
import sys

from artkit import GLOW, MATTE, METAL, SATIN, WET, Node, cyl, ellipsoid, lathe, prism, rbox, torus, tube, write_glb

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/hazards")

TAU = math.tau
RED, WHITE, BLUE = "#d92f2a", "#f4f0e6", "#2257b0"
YELLOW, DARK, STEEL, TYRE = "#ffc41f", "#2c2f37", "#aab2ba", "#23242a"
GLASS, LAMP = "#9fd4ea", "#fff6c4"


def wheel_y(x, y, z, r, h, colour, seg=12, mat=METAL):
    return lathe([(0, -h / 2), (r, -h / 2), (r, h / 2), (0, h / 2)], seg, sharp=60).move(x, y, z).paint(colour, mat, ao=0)


def box(x, y, z, sx, sy, sz, colour, mat=MATTE, ao=0.14, r=0.012):
    return rbox(x, y, z, sx, sy, sz, r, 1).paint(colour, mat, ao)


def ball(x, y, z, rx, ry, rz, colour, mat=MATTE, ao=0.2, seg=6, rings=4):
    return ellipsoid(x, y, z, rx, ry, rz, seg=seg, rings=rings).paint(colour, mat, ao)


def wheel_x(x, y, z, r, w, colour=TYRE, seg=10, mat=METAL):
    """Cylinder with its axle along X."""
    h = w / 2
    return lathe([(0, -h), (r, -h), (r, h), (0, h)], seg, sharp=60).rot(rz=90).move(x, y, z).paint(colour, mat, ao=0)


# ---- train --------------------------------------------------------------------

def _underframe(z, length):
    parts = [box(0, 0.3, z, 1.5, 0.16, length, DARK, SATIN, r=0.03)]
    for end in (-1, 1):
        bz = z + end * (length / 2 - 0.55)
        parts.append(box(0, 0.17, bz, 1.2, 0.12, 0.82, "#1d1f25"))
        for s in (-1, 1):
            for dz in (-0.25, 0.25):
                parts.append(wheel_x(s * 0.6, 0.17, bz + dz, 0.15, 0.09, "#4a4d55"))
                parts.append(wheel_x(s * 0.655, 0.17, bz + dz, 0.055, 0.04, STEEL, 6))
    return parts


def loco():
    """Vietnamese diesel locomotive, red over white over blue. About 4.3 long, centred on z=0."""
    parts = _underframe(0, 4.1)
    # long hood and cab at the leading end
    parts += [rbox(0, 0.62, -0.05, 1.62, 0.5, 3.9, 0.1, 1).paint(BLUE, SATIN, ao=0.25),
              box(0, 0.91, -0.05, 1.64, 0.14, 3.92, WHITE, SATIN, r=0.02),
              rbox(0, 1.19, -0.55, 1.56, 0.44, 2.9, 0.12, 1).paint(RED, SATIN, ao=0.15),
              rbox(0, 1.26, 1.42, 1.62, 0.6, 1.02, 0.18, 1).paint(RED, SATIN, ao=0.15),
              rbox(0, 1.59, 1.34, 1.4, 0.1, 0.82, 0.05, 1).paint(BLUE, SATIN),
              box(0, 1.65, 1.34, 1.42, 0.02, 0.16, WHITE, SATIN, r=0),
              # roof spine, fans and exhaust
              box(0, 1.45, -0.6, 0.62, 0.08, 2.6, WHITE, SATIN, r=0.03)]
    for z in (-1.55, -0.85, -0.15):
        parts.append(wheel_y(0, 1.51, z, 0.24, 0.07, DARK, 12))
        parts.append(box(0, 1.55, z, 0.38, 0.02, 0.06, STEEL, METAL, r=0))
        parts.append(box(0, 1.55, z, 0.06, 0.02, 0.38, STEEL, METAL, r=0))
    parts.append(cyl(0, 1.54, 0.45, 0.13, 0.16, 12, 0.02).paint("#3a3d45", METAL))
    # front face: windscreens, headlights, yellow nose stripe, buffers
    for s in (-1, 1):
        parts.append(box(s * 0.36, 1.35, 1.93, 0.56, 0.27, 0.04, GLASS, WET, 0.25, 0.02))
        parts.append(box(s * 0.815, 1.34, 1.42, 0.02, 0.26, 0.6, GLASS, WET, 0.2))
        parts.append(ball(s * 0.55, 0.91, 1.98, 0.11, 0.1, 0.05, LAMP, GLOW, 0, 10, 6))
        parts.append(ball(s * 0.55, 0.62, 1.95, 0.06, 0.06, 0.04, "#ff4b3a", GLOW, 0))
        parts.append(cyl(0, 0, 0, 0.1, 0.16, 10, 0.02).rot(rx=90).move(s * 0.5, 0.33, 2.08).paint(STEEL, METAL))
        # grilles and handrails along the hood
        for k in range(6):
            parts.append(box(s * 0.785, 1.17, -1.75 + k * 0.42, 0.015, 0.24, 0.24, "#8e201d", SATIN, r=0))
        parts.append(tube([(s * 0.82, 1.02, -1.95), (s * 0.82, 1.02, 0.85)], 0.016, 4).paint(YELLOW, SATIN))
    parts.append(ball(0, 1.6, 1.78, 0.14, 0.1, 0.09, LAMP, GLOW, 0, 10, 6))
    parts.append(box(0, 0.91, 1.93, 1.2, 0.15, 0.03, YELLOW, SATIN))
    parts.append(box(0, 0.36, 2.02, 1.55, 0.17, 0.1, YELLOW, SATIN, r=0.025))
    for k in range(5):
        parts.append(box(-0.6 + k * 0.3, 0.36, 2.075, 0.11, 0.17, 0.008, DARK, r=0).paint(DARK))
    return parts


def carriage():
    """Passenger carriage, about 3.4 long, centred on z=0."""
    parts = _underframe(0, 3.2)
    parts += [rbox(0, 0.67, 0, 1.6, 0.6, 3.36, 0.08, 1).paint(BLUE, SATIN, ao=0.25),
              box(0, 1.14, 0, 1.6, 0.42, 3.34, WHITE, SATIN, r=0.04),
              box(0, 0.93, 0, 1.63, 0.07, 3.38, RED, SATIN, r=0.01),
              rbox(0, 1.42, 0, 1.64, 0.2, 3.4, 0.1, 1).paint(RED, SATIN, ao=0.2),
              rbox(0, 1.54, 0, 1.1, 0.1, 3.2, 0.05, 1).paint(BLUE, SATIN)]
    for z in (-1.05, -0.35, 0.35, 1.05):
        parts.append(box(0, 1.61, z, 0.56, 0.07, 0.34, "#e8ebee", SATIN, r=0.025))
        for s in (-1, 1):
            parts.append(box(s * 0.806, 1.17, z, 0.02, 0.26, 0.46, GLASS, WET, 0.2))
    for x in (-0.38, 0.38):
        parts.append(box(x, 1.16, 1.68, 0.4, 0.28, 0.02, GLASS, WET, 0.2))
        parts.append(ball(x * 1.5, 0.62, 1.69, 0.06, 0.06, 0.03, "#ff4b3a", GLOW, 0))
    return parts


def train():
    """Locomotive leading one carriage, 8 long in all."""
    root = Node("train")
    root.child(Node("Loco", (0, 0, 1.85), loco()))
    root.child(Node("Carriage", (0, 0, -2.25), carriage()))
    root.add(box(0, 0.42, -0.38, 0.5, 0.14, 0.62, DARK, METAL),
             box(0, 0.95, -0.42, 0.9, 0.85, 0.34, "#3c4049", MATTE, 0.3, 0.06))
    return root


# ---- scooters -------------------------------------------------------------------

def _scooter_body(body):
    parts = []
    for z in (-0.64, 0.64):
        parts.append(torus(0, 0, 0, 0.17, 0.075, seg=14, sides=5).rot(rz=90).move(0, 0.245, z).paint(TYRE))
        parts.append(wheel_x(0, 0.245, z, 0.095, 0.1, STEEL, 8))
        parts.append(rbox(0, 0.47, z, 0.19, 0.09, 0.42, 0.04, 1).paint(body, SATIN))
    parts += [ellipsoid(0, 0.5, -0.4, 0.21, 0.2, 0.46, seg=10, rings=6).paint(body, SATIN, ao=0.3),
              box(0, 0.33, 0.08, 0.34, 0.09, 0.52, DARK, r=0.035),
              rbox(0, 0.72, -0.36, 0.26, 0.11, 0.66, 0.05, 1).paint("#3a2620", SATIN),
              rbox(0, 0.6, 0.43, 0.38, 0.56, 0.13, 0.06, 1).rot(rx=0).paint(body, SATIN, ao=0.2),
              tube([(0, 0.32, 0.66), (0, 0.95, 0.46)], 0.05, 8).paint(STEEL, METAL),
              ellipsoid(0, 0.97, 0.47, 0.16, 0.12, 0.13, seg=8, rings=6).paint(body, SATIN),
              ball(0, 0.96, 0.59, 0.115, 0.095, 0.05, LAMP, GLOW, 0, 12, 7),
              tube([(-0.32, 1.02, 0.43), (0.32, 1.02, 0.43)], 0.024, 6).paint(DARK, METAL),
              box(0, 0.62, -0.87, 0.18, 0.09, 0.05, "#ff3d2e", GLOW, 0),
              tube([(0.18, 0.3, -0.25), (0.2, 0.28, -0.85)], 0.045, 7).paint(STEEL, METAL)]
    for s in (-1, 1):
        parts.append(ball(s * 0.34, 1.12, 0.43, 0.05, 0.045, 0.03, STEEL, METAL))
        parts.append(tube([(s * 0.25, 1.02, 0.43), (s * 0.34, 1.11, 0.43)], 0.009, 4).paint(DARK, METAL))
    return parts


def _rider(shirt, trousers, head):
    skin = "#f3bf90"
    parts = [ellipsoid(0, 1.0, -0.19, 0.2, 0.25, 0.16, seg=10, rings=7).paint(shirt, ao=0.2),
             ellipsoid(0, 0.83, -0.24, 0.18, 0.12, 0.16, seg=8, rings=5).paint(trousers),
             ellipsoid(0, 1.39, -0.11, 0.205, 0.195, 0.19, seg=14, rings=9).paint(skin, ao=0.08),
             ellipsoid(0, 1.405, -0.145, 0.214, 0.2, 0.19, seg=10, rings=6, lat0=-10).paint("#2d1d15", SATIN)]
    for s in (-1, 1):
        parts.append(ball(s * 0.07, 1.4, 0.075, 0.028, 0.038, 0.016, "#231815", SATIN, 0))
        parts.append(ball(s * 0.12, 1.34, 0.055, 0.035, 0.022, 0.016, "#f4877a", MATTE, 0, 6, 4))
        parts.append(tube([(s * 0.18, 1.12, -0.17), (s * 0.27, 0.99, 0.1), (s * 0.25, 1.03, 0.41)],
                          [0.07, 0.055, 0.042], 7).paint(shirt))
        parts.append(ball(s * 0.25, 1.03, 0.42, 0.055, 0.052, 0.052, skin))
        parts.append(tube([(s * 0.1, 0.82, -0.22), (s * 0.17, 0.76, 0.1), (s * 0.14, 0.43, 0.2)],
                          [0.09, 0.075, 0.055], 7).paint(trousers))
        parts.append(box(s * 0.14, 0.4, 0.25, 0.11, 0.08, 0.19, "#5b3a2a", SATIN, r=0.03))
    if head[0] == "non":
        y = 1.54
        parts.append(lathe([(0, -0.1), (0.36, -0.1), (0.012, 0.1), (0, 0.1)], 18, sharp=40).move(0, y + 0.06, -0.14).paint("#f4d98e", ao=0.15))
        parts.append(torus(0, y - 0.035, -0.14, 0.35, 0.012, seg=16, sides=3).paint("#b9843c", ao=0))
        parts.append(torus(0, y + 0.06, -0.14, 0.19, 0.008, seg=12, sides=3).paint("#c99d52", ao=0))
    else:
        colour = head[1]
        parts.append(ellipsoid(0, 1.45, -0.13, 0.235, 0.2, 0.225, seg=12, rings=7, lat0=2).paint(colour, SATIN, ao=0))
        parts.append(torus(0, 1.465, -0.13, 0.225, 0.02, seg=14, sides=4).paint(WHITE, SATIN, ao=0))
        parts.append(box(0, 1.475, 0.1, 0.26, 0.025, 0.09, DARK, SATIN, r=0))
        parts.append(tube([(0, 1.63, -0.34), (0, 1.66, -0.13), (0, 1.62, 0.07)], 0.028, 5).paint(WHITE, SATIN))
    return parts


def _rack():
    return [box(0, 0.79, -0.72, 0.44, 0.035, 0.4, DARK, METAL),
            tube([(0, 0.55, -0.6), (0, 0.79, -0.72)], 0.025, 5).paint(DARK, METAL)]


def _basket(y, r=0.29):
    parts = [lathe([(0, -0.09), (r * 0.82, -0.09), (r, 0.09), (0, 0.09)], 12, sharp=40).move(0, y + 0.09, -0.74).paint("#b8884a", ao=0.35)]
    parts.append(torus(0, y + 0.18, -0.74, r, 0.026, seg=14, sides=4).paint("#8a6030"))
    return parts


def cargo_flowers():
    parts = _basket(0.8, 0.31)
    rnd = random.Random(5)
    for i in range(22):
        a, d = rnd.uniform(0, TAU), rnd.random() ** 0.5 * 0.27
        x, z = math.cos(a) * d, -0.74 + math.sin(a) * d
        y = 1.02 + (0.3 - d) * 0.55 + rnd.uniform(-0.03, 0.03)
        c = ("#ff5a7a", "#ffd23a", "#ff8a2a", "#f4f0ff", "#e83a44")[i % 5]
        parts.append(ball(x, y, z, 0.085, 0.058, 0.085, c, SATIN, 0.1, 6, 3))
        parts.append(ball(x, y + 0.045, z, 0.028, 0.02, 0.028, "#fff0a0", SATIN, 0, 4, 2))
    for i in range(9):
        a = i * TAU / 9
        parts.append(ball(math.cos(a) * 0.3, 1.0, -0.74 + math.sin(a) * 0.3, 0.085, 0.035, 0.085, "#3f9a46", MATTE, 0.3, 7, 4))
    return parts


def cargo_boxes():
    parts = []
    y = 0.81
    for i, (w, h, c, off) in enumerate([(0.54, 0.3, "#c8935a", 0.0), (0.5, 0.28, "#d8a86a", 0.04),
                                        (0.42, 0.25, "#b9824c", -0.05)]):
        parts.append(rbox(off, y + h / 2, -0.76, w, h, 0.42, 0.02, 1).paint(c, MATTE, ao=0.22))
        parts.append(box(off, y + h + 0.002, -0.76, 0.09, 0.006, 0.43, "#f2e6c4", SATIN, 0, 0))
        parts.append(box(off, y + h / 2, -0.548, 0.2, 0.09, 0.006, (RED, BLUE, WHITE)[i], SATIN, 0, 0))
        y += h + 0.006
    for s in (-1, 1):
        parts.append(tube([(s * 0.29, 0.8, -0.73), (s * 0.26, y + 0.01, -0.73), (0, y + 0.03, -0.73)], 0.012, 4)
                     .paint("#2f9e6e", SATIN))
    return parts


def cargo_chickens():
    parts = _basket(0.8, 0.33)
    for x, z, turn in ((-0.14, -0.66, -30), (0.15, -0.72, 35), (-0.02, -0.92, 175)):
        hen = [ball(0, 1.07, 0, 0.13, 0.11, 0.16, WHITE, MATTE, 0.18, 8, 5),
               ball(0, 1.2, 0.11, 0.075, 0.08, 0.075, WHITE, MATTE, 0.1, 6, 4),
               ball(0, 1.29, 0.11, 0.022, 0.035, 0.055, "#e0332a", SATIN, 0),
               ball(0, 1.19, 0.19, 0.025, 0.02, 0.04, "#ffae1c", SATIN, 0),
               ball(0, 1.15, -0.15, 0.04, 0.09, 0.05, "#e8e2d4", MATTE, 0.1)]
        for s in (-1, 1):
            hen.append(ball(s * 0.04, 1.215, 0.17, 0.012, 0.015, 0.01, "#231815", SATIN, 0, 5, 3))
        parts += [m.rot(ry=turn).move(x, 0, z) for m in hen]
    # the woven lid left open as a half cage
    for k in range(5):
        a = math.pi * k / 4
        parts.append(tube([(math.cos(a) * 0.33, 0.98, -0.74 - math.sin(a) * 0.33), (0, 1.36, -0.92)], 0.009, 4)
                     .paint("#8a6030"))
    return parts


def cargo_greens():
    """Blue crates of herbs and vegetables off to market."""
    parts = []
    rnd = random.Random(8)
    for y in (0.81, 1.03):
        parts.append(rbox(0, y + 0.1, -0.76, 0.62, 0.19, 0.42, 0.025, 1).paint("#2f86d8", SATIN, ao=0.25))
        parts.append(box(0, y + 0.11, -0.548, 0.5, 0.06, 0.006, "#1c5c9c", r=0))
    for i in range(22):
        c = ("#4fb548", "#7ac943", "#2f8a3e", "#e8483a", "#f29a2e")[i % 5 if i % 3 else 0]
        parts.append(ball(rnd.uniform(-0.25, 0.25), 1.25 + rnd.uniform(-0.02, 0.07), -0.76 + rnd.uniform(-0.16, 0.16),
                          0.09, 0.06, 0.075, c, SATIN, 0.2, 6, 4))
    return parts


SCOOTERS = [  # body, shirt, trousers, headgear, cargo
    ("#1fb3a3", "#e8453c", "#3d4a63", ("non",), cargo_flowers),
    ("#e2392f", "#2f7de1", "#3b3f46", ("helmet", "#ffc41f"), cargo_boxes),
    ("#f2a81d", "#8c52c8", "#4a3b52", ("non",), cargo_chickens),
    ("#2f6fd6", "#3faa55", "#54423a", ("helmet", "#ff5a8a"), cargo_greens),
]


def scooter(i):
    body, shirt, trousers, head, cargo = SCOOTERS[i]
    return Node("scooter%d" % i, parts=_scooter_body(body) + _rider(shirt, trousers, head) + _rack() + cargo())


# ---- boat -------------------------------------------------------------------------

def boat():
    """Small sampan along Z with a flat board amidships for one plate."""
    wood, dark, trim = "#b9692f", "#7a3f20", "#ffc83a"
    outline = [(0, 0.66), (0.12, 0.52), (0.27, 0.3), (0.33, 0), (0.27, -0.3), (0.12, -0.52), (0, -0.66),
               (-0.12, -0.52), (-0.27, -0.3), (-0.33, 0), (-0.27, 0.3), (-0.12, 0.52)]
    low = [(x * 0.74, z * 0.86) for x, z in outline]
    parts = [prism(low, 0.0, 0.09).paint(dark, SATIN, ao=0.2), prism(outline, 0.085, 0.19).paint(wood, SATIN, ao=0.3)]
    rim = [(x * 0.98, 0.2 + 0.11 * (abs(z) / 0.66) ** 3, z * 0.98) for x, z in outline]
    parts.append(tube(rim + [rim[0], rim[1]], 0.033, 6, caps=False).paint(trim, SATIN, ao=0))
    for end in (-1, 1):
        parts.append(tube([(0, 0.22, end * 0.56), (0, 0.34, end * 0.66), (0, 0.45, end * 0.69)], [0.05, 0.036, 0.022], 6).paint(RED, SATIN))
        for s in (-1, 1):
            parts.append(ball(s * 0.165, 0.155, end * 0.455, 0.038, 0.038, 0.038, WHITE, SATIN, 0, 8, 5))
            parts.append(ball(s * 0.188, 0.155, end * 0.472, 0.019, 0.019, 0.019, "#1d1e22", SATIN, 0, 6, 4))
    # the board: pale planks, clearly a place to put things
    parts.append(box(0, 0.245, 0, 0.6, 0.05, 0.56, "#f0d9a4", MATTE, 0.08, 0.018))
    for x in (-0.16, 0.0, 0.16):
        parts.append(box(x, 0.2715, 0, 0.012, 0.004, 0.57, "#c9a86a", r=0))
    for z in (-0.28, 0.28):
        parts.append(box(0, 0.265, z, 0.62, 0.035, 0.04, "#e2572f", SATIN, 0.08, 0.012))
    return Node("boat", parts=parts)


# ---- furniture --------------------------------------------------------------------

def signal():
    """Level crossing light: post, saltire board and two lamps (LampA, LampB) that the game blinks."""
    root = Node("signal")
    root.add(cyl(0, 0.04, 0, 0.14, 0.08, 14, 0.02).paint(DARK, METAL))
    for i in range(8):
        root.add(cyl(0, 0.13 + i * 0.13, 0, 0.042, 0.132, 8, 0.004).paint(WHITE if i % 2 else RED, SATIN))
    for a in (38, -38):
        root.add(rbox(0, 0, 0, 0.56, 0.1, 0.035, 0.012, 1).rot(rz=a).move(0, 1.3, 0.04).paint(WHITE, SATIN, ao=0))
        for s in (-1, 1):
            root.add(rbox(s * 0.22, 0, 0.012, 0.12, 0.102, 0.03, 0.01, 1).rot(rz=a).move(0, 1.3, 0.04)
                     .paint(RED, SATIN, ao=0))
    root.add(box(0, 1.02, 0.03, 0.44, 0.19, 0.08, DARK, SATIN, r=0.04))
    for name, s in (("LampA", -1), ("LampB", 1)):
        lamp = root.child(Node(name, (s * 0.12, 1.02, 0.08)))
        lamp.add(ball(0, 0, 0, 0.08, 0.08, 0.045, "#ff3020", GLOW, 0, 10, 6))
    return root


def barrier():
    """Lifting arm along -Z from its pivot (node Arm). Turn Arm.rotation.x to raise it."""
    root = Node("barrier")
    root.add(box(0, 0.39, 0, 0.2, 0.78, 0.2, DARK, SATIN, r=0.04), box(0, 0.8, 0, 0.23, 0.07, 0.23, YELLOW, SATIN))
    arm = root.child(Node("Arm", (0, 0.74, 0)))
    for i in range(6):
        arm.add(box(0, 0, -0.14 - i * 0.22, 0.09, 0.11, 0.222, RED if i % 2 == 0 else WHITE, SATIN, 0, 0.012))
    arm.add(ball(0, 0, -1.41, 0.06, 0.06, 0.06, "#ff3020", GLOW, 0))
    arm.add(box(0, 0, 0.16, 0.12, 0.14, 0.14, "#4a4e58", METAL))
    return root


def bridge():
    """Plank bridge, 3.2 wide (X) by one tile (Z), deck at floor height, low rails on both sides."""
    root = Node("bridge")
    rnd = random.Random(4)
    for i in range(13):
        x = -1.5 + i * 0.25
        root.add(box(x, -0.012, 0, 0.232, 0.04, 0.96,
                     rnd.choice(("#c98f54", "#bd824a", "#d49a5e")), MATTE, 0.05, 0.008))
    for z, h in ((-0.47, 0.3), (0.47, 0.13)):
        root.add(box(0, 0.0, z, 3.24, 0.07, 0.09, "#7a3f20", SATIN))
        for x in (-1.5, -0.75, 0.0, 0.75, 1.5):
            root.add(box(x, h / 2, z, 0.08, h, 0.08, "#8f2f27", SATIN),
                     ball(x, h + 0.035, z, 0.055, 0.045, 0.055, YELLOW, SATIN, 0))
        root.add(tube([(-1.5, h - 0.02, z), (1.5, h - 0.02, z)], 0.028, 6).paint("#b8402e", SATIN))
    return root


def mooring():
    """Short post with a rope collar where the boat ties up."""
    root = Node("mooring")
    root.add(cyl(0, 0.13, 0, 0.065, 0.26, 10, 0.015).paint("#7a4a2c", SATIN),
             cyl(0, 0.285, 0, 0.078, 0.06, 10, 0.02).paint(YELLOW, SATIN),
             torus(0, 0.17, 0, 0.074, 0.022, seg=14, sides=5).paint("#f0e2bc"))
    return root


ALL = {"train": train, "boat": boat, "signal": signal, "barrier": barrier, "bridge": bridge, "mooring": mooring,
       "scooter0": lambda: scooter(0), "scooter1": lambda: scooter(1),
       "scooter2": lambda: scooter(2), "scooter3": lambda: scooter(3)}


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or ALL:
        print(name, write_glb(f"{OUT}/{name}.glb", ALL[name]()), "tris")
