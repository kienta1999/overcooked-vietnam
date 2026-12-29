"""Builds assets/models/boss/ogre.glb and fist.glb. Run: python3 tools/art/gen_ogre.py

Chằn Tinh of the Thạch Sanh tale, as the big brother of the cooks: same eyes, same flat toon
colours. Origin on the floor under his middle, front +Z. UV.y is 1 on the skin, which the game
reddens course by course (assets/shaders/ogre_toon.gdshader).
"""
import math
import os

import numpy as np

from artkit import MATTE, METAL, SATIN, WET, Mesh, Node, _grid, ellipsoid, rgb, torus, tube, write_glb

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/boss")

SKIN, SKIN_D, SKIN_L = "#9aab4e", "#7d8a3c", "#b9c46a"
LIP, MOUTH, TONGUE = "#a9533f", "#3f101c", "#e4636d"
TUSK, TOOTH = "#fff1cc", "#fbf4dd"
HAIR, HAIR_L = "#221a24", "#4c3b50"
GOLD, GOLD_D = "#ffc633", "#d9981c"
RED, RED_D = "#d5382c", "#99241f"
CLOTH, CLOTH_D = "#fff5e0", "#e8d9bd"

# the neck pivot, and the middle of the head above it
NECK = np.array([0.0, 1.18, -0.02])
HEAD = np.array([0.0, 0.74, 0.14])
HR = np.array([1.18, 0.98, 0.90])


def skin(m, colour=SKIN, mat=MATTE, ao=0.12):
    m.paint(colour, mat, ao)
    m.tint = 1.0
    return m


def big(cx, cy, cz, rx, ry, rz, seg=40, rings=26, lat0=-90, lat1=90):
    """An ellipsoid with more faces than ellipsoid() gives: these fill a good part of the screen."""
    pos, nrm = [], []
    for i in range(rings + 1):
        la = math.radians(lat0 + (lat1 - lat0) * i / rings)
        for k in range(seg):
            lo = math.tau * k / seg
            u = np.array([math.cos(la) * math.sin(lo), math.sin(la), math.cos(la) * math.cos(lo)])
            pos.append(u * (rx, ry, rz))
            n = u / (rx, ry, rz)
            nrm.append(n / np.linalg.norm(n))
    return Mesh(pos, nrm, _grid(rings + 1, seg, wrap=True)).move(cx, cy, cz)


def jowl(y):
    """How much wider the head is at height y: heavy below, narrower on top."""
    t = np.clip(y / HR[1], -1.0, 1.0)
    return 1.0 + 0.16 * np.sin(np.clip(-t, 0, 1) * math.pi * 0.8) - 0.07 * np.clip(t, 0, 1) ** 2


def pear(m, centre):
    y = m.pos[:, 1] - centre[1]
    k = jowl(y)
    m.pos[:, 0] = centre[0] + (m.pos[:, 0] - centre[0]) * k
    m.nrm[:, 0] /= k
    m.nrm /= np.linalg.norm(m.nrm, axis=1)[:, None]
    return m


def front(x, y):
    """z of the face at (x, y), measured from the middle of the head."""
    u = (x / jowl(y) / HR[0]) ** 2 + (y / HR[1]) ** 2
    return HR[2] * math.sqrt(max(1.0 - u, 0.0))


def on(x, y, lift=0.0):
    """A point of the face in head node coordinates."""
    return HEAD + np.array([x, y, front(x, y) + lift])


def blob(at, rx, ry, rz, colour, mat=MATTE, ao=0.0, seg=16, rings=10):
    return big(*at, rx, ry, rz, seg, rings).paint(colour, mat, ao)


def turned(m, at, rx=0.0, ry=0.0, rz=0.0):
    return m.rot(rx, ry, rz).move(*at)


# ---- head --------------------------------------------------------------------

def head_node():
    h = Node("Head", tuple(NECK))
    h.add(skin(pear(big(*HEAD, *HR, 56, 36), HEAD), ao=0.16))
    # the heavy brow ridge
    for s in (-1, 1):
        h.add(skin(turned(big(0, 0, 0, 0.42, 0.14, 0.20, 24, 14), on(s * 0.40, 0.49, -0.13), rz=-s * 6), ao=0.0))
    nose(h)
    # the wide upper lip, curled up at the corners, with two square teeth under it
    grin = [on(x, -0.50 + 0.19 * (abs(x) / 0.68) ** 2.4, 0.012) for x in np.linspace(-0.68, 0.68, 15)]
    h.add(tube(grin, [0.022] + [0.042] * 13 + [0.022], 10).paint(LIP, SATIN, ao=0))
    # a shadow under the upper lip, so a closed mouth still reads as a grin
    h.add(tube([p + (0, -0.052, 0.004) for p in grin], [0.012] + [0.026] * 13 + [0.012], 8).paint(MOUTH, ao=0))
    for s in (-1, 1):
        # dimples at the ends of the mouth
        h.add(skin(tube([on(s * 0.74, -0.28, -0.015), on(s * 0.70, -0.37, 0.0), on(s * 0.66, -0.43, -0.015)],
                        [0.012, 0.03, 0.012], 8), SKIN_D, ao=0))
    ears(h)
    hair(h)
    # warts and freckles
    for x, y, r in ((0.78, 0.22, 0.05), (-0.62, 0.66, 0.042), (-0.86, -0.04, 0.035)):
        h.add(skin(blob(on(x, y, -0.015), r, r, r * 0.8, "#ffffff"), SKIN_D))
    for x, y in ((-0.20, 0.72), (-0.08, 0.78), (0.02, 0.70)):
        h.add(skin(blob(on(x, y, -0.012), 0.028, 0.024, 0.02, "#ffffff"), SKIN_D))
    mouth_nodes(h)
    eyes(h)
    brows(h)
    for name, s in (("CheekL", -1), ("CheekR", 1)):
        at = on(s * 0.77, -0.17, -0.09)
        c = h.child(Node(name, tuple(at)))
        yaw = s * 38
        c.add(skin(big(0, 0, 0, 0.27, 0.22, 0.17, 24, 16).rot(ry=yaw), ao=0.0))
        c.add(turned(big(0, 0, 0, 0.17, 0.105, 0.035, 20, 10), (math.sin(math.radians(yaw)) * 0.15, -0.005,
              math.cos(math.radians(yaw)) * 0.155), ry=yaw).paint("#e8805f", ao=0))
    return h


def box_mesh(w, h, d):
    """Soft box as (pos, nrm, idx) for Mesh()."""
    from artkit import rbox
    m = rbox(0, 0, 0, w, h, d, 0.03, 2)
    return m.pos, m.nrm, m.idx


def nose(h):
    z = front(0, -0.08)
    h.add(skin(big(*(HEAD + (0, -0.09, z + 0.03)), 0.27, 0.215, 0.22, 30, 20), SKIN, SATIN, 0.2))
    for s in (-1, 1):
        h.add(skin(big(*(HEAD + (s * 0.23, -0.16, z - 0.01)), 0.16, 0.135, 0.15, 20, 14), ao=0.15))
        h.add(turned(big(0, 0, 0, 0.072, 0.04, 0.03, 14, 8), HEAD + (s * 0.19, -0.265, z + 0.085), rx=22, rz=s * 16)
              .paint("#4a3320", ao=0))
    # bridge of the nose
    h.add(skin(tube([on(0, 0.30, -0.05), HEAD + (0, 0.10, z + 0.02), HEAD + (0, -0.02, z + 0.07)],
                    [0.07, 0.11, 0.13], 14), ao=0))


def ears(h):
    for s in (-1, 1):
        at = HEAD + (s * 1.17, -0.02, -0.08)
        h.add(skin(turned(big(0, 0, 0, 0.17, 0.30, 0.13, 22, 16), at, ry=s * 18, rz=-s * 12), ao=0.14))
        h.add(skin(turned(big(0, 0, 0, 0.085, 0.17, 0.05, 16, 10), at + (s * 0.02, 0.01, 0.11), ry=s * 18,
                          rz=-s * 12), SKIN_D, ao=0.0))
        # a fat gold hoop
        ring = at + (s * 0.04, -0.42, 0.10)
        h.add(torus(0, 0, 0, 0.175, 0.052, seg=28, sides=10).rot(rx=90).rot(ry=s * 16).move(*ring)
              .paint(GOLD, METAL, ao=0.1))
        h.add(blob(ring + (0, 0.165, 0.0), 0.062, 0.062, 0.062, GOLD_D, METAL))


def cap(seg=72, rings=20):
    """The hair: everything above a smooth hairline that is high over the brows, dips into two
    rounded corners at the temples and runs low round the back."""
    radii = HR * (1.035, 1.05, 1.05)
    pos, nrm = [], []
    for i in range(rings + 1):
        for k in range(seg):
            lo = math.tau * k / seg
            f = (1.0 + math.cos(lo)) / 2.0  # 1 at the front
            line = -18.0 + 76.0 * f ** 1.6 - 9.0 * math.exp(-((abs(math.sin(lo)) - 0.62) / 0.16) ** 2) * f
            line -= 4.0 * math.exp(-(math.sin(lo) / 0.14) ** 2) * f
            la = math.radians(line + (90.0 - line) * i / rings)
            u = np.array([math.cos(la) * math.sin(lo), math.sin(la), math.cos(la) * math.cos(lo)])
            # the rim is tucked in a little so that the edge is round
            swell = 0.975 + 0.025 * min(i / 2.0, 1.0)
            pos.append(HEAD + u * radii * swell + (0, 0.01, -0.035))
            n = u / radii
            nrm.append(n / np.linalg.norm(n))
    return Mesh(pos, nrm, _grid(rings + 1, seg, wrap=True))


def hair(h):
    h.add(pear(cap(), HEAD).paint(HAIR, SATIN, ao=0.06))
    # one jaunty curl on the forehead
    h.add(tube([on(-0.02, 0.87, -0.02), on(0.08, 0.80, 0.07), on(0.02, 0.71, 0.08), on(-0.09, 0.73, 0.08),
                on(-0.07, 0.79, 0.09)], [0.10, 0.075, 0.05, 0.035, 0.012], 10).paint(HAIR, SATIN, ao=0))
    # sideburns that sweep down in front of the ears into a point
    for s in (-1, 1):
        h.add(tube([HEAD + (s * 0.92, 0.56, 0.20), HEAD + (s * 1.09, 0.30, 0.22), HEAD + (s * 1.09, 0.04, 0.27),
                    HEAD + (s * 0.99, -0.13, 0.42)], [0.17, 0.14, 0.085, 0.012], 14).paint(HAIR, SATIN, ao=0.1))
    # the topknot: a red tie, a fat bun and a gold pin through it
    top = HEAD + (0, HR[1] - 0.01, -0.12)
    h.add(tube([top + (0, -0.08, 0), top + (0, 0.10, 0.0)], [0.22, 0.17], 18, caps=False).paint(RED, SATIN, ao=0.2))
    h.add(torus(*(top + (0, 0.07, 0)), 0.19, 0.045, seg=24, sides=8).paint(GOLD, METAL, ao=0))
    h.add(blob(top + (0, 0.30, 0), 0.29, 0.25, 0.27, HAIR, SATIN, 0.15, 30, 20))
    h.add(tube([top + (-0.16, 0.40, 0.19), top + (0.0, 0.47, 0.18), top + (0.15, 0.43, 0.16)],
               [0.01, 0.03, 0.01], 8).paint(HAIR_L, SATIN, ao=0))
    h.add(tube([top + (-0.47, 0.22, 0.06), top + (0.47, 0.40, 0.06)], 0.034, 10).paint(GOLD, METAL, ao=0))
    for p, r in (((-0.50, 0.214, 0.06), 0.075), ((0.50, 0.406, 0.06), 0.055)):
        h.add(blob(top + p, r, r, r, GOLD, METAL))
    # two ribbon tails from the tie
    for s in (-1, 1):
        h.add(tube([top + (s * 0.14, 0.05, 0.12), top + (s * 0.40, -0.02, 0.20), top + (s * 0.55, -0.17, 0.22)],
                   [0.05, 0.075, 0.02], 8).paint(RED, SATIN, ao=0))


def mouth_nodes(h):
    # the inside, a flat dark oval that the game stretches as the jaw drops; origin at its top edge
    at = on(0, -0.52, -0.085)
    m = h.child(Node("Mouth", tuple(at)))
    m.add(big(0, -0.20, 0, 0.52, 0.215, 0.11, 30, 18).paint(MOUTH, ao=0))
    m.add(big(0, -0.305, 0.045, 0.30, 0.095, 0.095, 24, 12).paint(TONGUE, SATIN, ao=0.2))
    m.add(tube([(0, -0.27, 0.137), (0, -0.34, 0.135)], 0.012, 6).paint("#b8424f", ao=0))
    jaw = h.child(Node("Jaw", tuple(on(0, -0.62, -0.30))))
    base = np.array(on(0, -0.62, -0.30))
    chin = on(0, -0.72, -0.20) - base
    jaw.add(skin(big(chin[0], chin[1], chin[2], 0.66, 0.245, 0.30, 36, 22), ao=0.22))
    lip = []
    for x in np.linspace(-0.60, 0.60, 13):
        y = -0.625 + 0.20 * (abs(x) / 0.60) ** 2.2
        lip.append(on(x, y, 0.025) - base)
    jaw.add(tube(lip, [0.025] + [0.048] * 11 + [0.025], 10).paint(LIP, SATIN, ao=0))
    for s in (-1, 1):
        # short blunt tusks standing up from the lower lip
        a = on(s * 0.42, -0.60, 0.05) - base
        jaw.add(tube([a, a + (s * 0.04, 0.17, 0.075), a + (s * 0.09, 0.35, 0.06)], [0.125, 0.094, 0.026], 16)
                .paint(TUSK, SATIN, ao=0.25))
        jaw.add(torus(0, 0, 0, 0.12, 0.024, seg=18, sides=6).move(*(a + (s * 0.004, 0.025, 0.012))).paint(LIP, ao=0))
    # a little goatee
    a = on(0.0, -0.82, 0.0) - base
    jaw.add(tube([a, a + (0.0, -0.09, 0.05), a + (0.03, -0.17, 0.04), a + (0.09, -0.19, 0.04)],
                 [0.11, 0.085, 0.045, 0.012], 12).paint(HAIR, SATIN, ao=0))
    d = h.child(Node("Drool", tuple(on(-0.27, -0.66, 0.11))))
    d.add(tube([(0, 0, 0), (-0.005, -0.10, 0.015), (-0.008, -0.20, 0.022)], [0.024, 0.015, 0.02], 10)
          .paint("#bfeaff", WET, ao=0))
    d.add(blob((-0.01, -0.25, 0.025), 0.058, 0.072, 0.052, "#bfeaff", WET))
    d.add(blob((-0.028, -0.235, 0.072), 0.018, 0.022, 0.01, "#ffffff", SATIN))


def eyes(h):
    for name, pupil, s in (("EyeL", "PupilL", -1), ("EyeR", "PupilR", 1)):
        at = on(s * 0.40, 0.17, -0.035)
        e = h.child(Node(name, tuple(at)))
        e.add(big(0, 0, 0, 0.245, 0.255, 0.095, 30, 18).paint("#fffaf0", SATIN, ao=0.08))
        e.add(torus(0, 0, 0, 0.245, 0.028, seg=36, sides=8).rot(rx=90).scale(1.0, 1.04, 1.0).paint("#4d4a24", ao=0))
        p = e.child(Node(pupil, (-s * 0.02, -0.015, 0.085)))
        # the cooks' eyes: a dark oval with one bright fleck
        p.add(big(0, 0, 0, 0.125, 0.165, 0.045, 24, 16).paint("#2a1b17", SATIN, ao=0))
        p.add(blob((0.038, 0.062, 0.042), 0.043, 0.048, 0.02, "#ffffff", SATIN))
        p.add(blob((-0.040, -0.060, 0.042), 0.019, 0.02, 0.01, "#ffffff", SATIN))


    # shut tight with pleasure: an arch in place of each eye
    for name, s in (("LidL", -1), ("LidR", 1)):
        at = on(s * 0.40, 0.17, 0.0)
        lid = h.child(Node(name, tuple(at)))
        arc = [on(s * 0.40 + x, 0.14 + 0.13 * (1.0 - (x / 0.22) ** 2), 0.035) - at for x in np.linspace(-0.22, 0.22, 9)]
        lid.add(tube(arc, [0.022] + [0.046] * 7 + [0.022], 10).paint("#2a1b17", SATIN, ao=0))


def brows(h):
    for name, s in (("BrowL", -1), ("BrowR", 1)):
        at = on(s * 0.42, 0.57, 0.04)
        b = h.child(Node(name, tuple(at)))
        pts = [on(s * x, y, 0.07) - at for x, y in ((0.17, 0.53), (0.32, 0.605), (0.52, 0.615), (0.70, 0.52))]
        b.add(tube(pts, [0.07, 0.105, 0.095, 0.04], 14).paint(HAIR, SATIN, ao=0))
        # tufts that make them bushy
        for k, t in enumerate((0.1, 0.35, 0.6, 0.85, 1.05)):
            i = min(int(t * 2.9), 2)
            f = min(t * 2.9 - i, 1.0)
            p = pts[i] * (1 - f) + pts[i + 1] * f
            b.add(tube([p, p + (s * 0.06, 0.08 + 0.02 * (k % 2), 0.0), p + (s * 0.13, 0.10 + 0.02 * (k % 2), -0.03)],
                       [0.06, 0.038, 0.006], 8).paint(HAIR, SATIN, ao=0))


# ---- body --------------------------------------------------------------------

BODY_C, BODY_R = np.array([0.0, 0.72, -0.30]), np.array([1.38, 0.98, 0.80])


def body_front(x, y, lift=0.0):
    u = ((x - BODY_C[0]) / BODY_R[0]) ** 2 + ((y - BODY_C[1]) / BODY_R[1]) ** 2
    return np.array([x, y, BODY_C[2] + BODY_R[2] * math.sqrt(max(1.0 - u, 0.0)) + lift])


def ribbon(path, width, colour, mat=MATTE, lift=0.03, rows=3):
    """A flat band lying on the front of the body. path: [(x, y)]."""
    pts = np.array(path, float)
    n = 24
    at = np.linspace(0, len(pts) - 1, n)
    xs, ys = np.interp(at, range(len(pts)), pts[:, 0]), np.interp(at, range(len(pts)), pts[:, 1])
    pos, nrm = [], []
    for i in range(n):
        tx = xs[min(i + 1, n - 1)] - xs[max(i - 1, 0)]
        ty = ys[min(i + 1, n - 1)] - ys[max(i - 1, 0)]
        ln = math.hypot(tx, ty)
        sx, sy = -ty / ln, tx / ln
        for k in range(rows):
            o = (k / (rows - 1) - 0.5) * width
            p = body_front(xs[i] + sx * o, ys[i] + sy * o, lift * (1.0 if 0 < k < rows - 1 else 0.6))
            pos.append(p)
            d = (p - BODY_C) / BODY_R ** 2
            nrm.append(d / np.linalg.norm(d))
    return Mesh(pos, nrm, _grid(n, rows)).paint(colour, mat, ao=0.1)


def torso_node():
    t = Node("Torso")
    t.add(skin(big(*BODY_C, *BODY_R, 48, 30), ao=0.3))
    for s in (-1, 1):
        t.add(skin(big(s * 1.10, 1.22, -0.30, 0.56, 0.50, 0.52, 30, 20), ao=0.25))
    # the red sash over his right shoulder, with gold edges and a knot
    path = [(-1.08, 1.52), (-0.80, 1.20), (-0.35, 0.82), (0.25, 0.48), (0.90, 0.28), (1.30, 0.20)]
    t.add(ribbon(path, 0.44, RED, lift=0.05, rows=5))
    for o in (-0.19, 0.19):
        t.add(ribbon([(x + o * 0.6, y + o * 0.8) for x, y in path], 0.05, GOLD, SATIN, lift=0.075))
    t.add(tube([(-1.08, 1.52, -0.05), (-1.12, 1.74, -0.30), (-1.02, 1.62, -0.66)], [0.15, 0.2, 0.15], 12)
          .paint(RED, ao=0.1))
    t.add(blob((-0.98, 1.47, 0.20), 0.17, 0.15, 0.14, RED_D, ao=0.2))
    t.add(tube([(-1.03, 1.45, 0.28), (-1.27, 1.18, 0.34), (-1.36, 0.88, 0.28)], [0.09, 0.14, 0.05], 10)
          .paint(RED, ao=0.15))
    # loincloth waist
    for y, w, c in ((0.10, 0.22, RED_D), (0.24, 0.06, GOLD)):
        t.add(ribbon([(x, y) for x in (-1.15, -0.5, 0.0, 0.5, 1.15)], w, c, lift=0.04 if c == RED_D else 0.07))
    return t


def belly_node():
    at = np.array([0.0, 0.42, 0.20])
    b = Node("Belly", tuple(at))
    b.add(skin(big(0, 0, 0, 0.90, 0.56, 0.48, 40, 24), SKIN_L, ao=0.2))
    b.add(skin(blob((0.0, -0.10, 0.475), 0.075, 0.055, 0.03, "#ffffff"), "#6d7433"))
    b.add(skin(torus(0, 0, 0, 0.095, 0.022, seg=18, sides=6, arc=180).rot(rx=90, rz=180).move(0.0, -0.075, 0.478),
               SKIN_L, ao=0))
    return b


def napkin_node():
    """A bib tucked round the neck: cream cloth with a red border and a knot under each ear."""
    n = Node("Napkin", (0.0, 1.20, 0.60))
    base = np.array([0.0, 1.20, 0.60])
    rows, cols = 9, 15

    def point(u, v, lift=0.0):
        # u -1..1 across, v 0..1 down to the point
        half = 0.88 * (1.0 - 0.80 * v ** 1.5)
        x = u * half
        y = 1.26 - 0.80 * v + 0.10 * u * u * (1 - v)
        z = 0.66 + 0.20 * math.sin(min(v * 1.5, 1.0) * math.pi / 2) - 0.34 * u * u * (1 - v * 0.6)
        z += 0.028 * math.sin(u * 9.0) * v
        return np.array([x, y, z + lift]) - base

    def sheet(us, vs, colour, lift):
        pos = [point(u, v, lift) for v in vs for u in us]
        g = np.array(pos).reshape(len(vs), len(us), 3)
        nrm = np.cross(np.gradient(g, axis=1), np.gradient(g, axis=0)).reshape(-1, 3)
        nrm /= np.maximum(np.linalg.norm(nrm, axis=1), 1e-9)[:, None]
        nrm[nrm[:, 2] < 0] *= -1
        return Mesh(g.reshape(-1, 3), nrm, _grid(len(vs), len(us))).paint(colour, ao=0.12)

    n.add(sheet(np.linspace(-1, 1, cols), np.linspace(0, 1, rows), CLOTH, 0.0))
    for u0, u1 in ((-1.0, -0.84), (0.84, 1.0)):
        n.add(sheet(np.linspace(u0, u1, 3), np.linspace(0, 1, rows), RED, 0.012))
    n.add(sheet(np.linspace(-1, 1, cols), np.linspace(0.86, 1.0, 3), RED, 0.012))
    n.add(tube([point(u, 0.0, 0.01) for u in np.linspace(-1, 1, 11)], 0.045, 8).paint(CLOTH_D, ao=0))
    for s in (-1, 1):
        k = point(s, 0.0, 0.02)
        n.add(blob(k + (-s * 0.03, 0.0, -0.06), 0.085, 0.075, 0.07, CLOTH_D))
    return n


# ---- arms --------------------------------------------------------------------

def hand_parts(s, palm):
    """A great mitt, knuckles forward and fingers hooked down over the wall."""
    parts = [skin(big(*palm, 0.36, 0.215, 0.32, 28, 18), ao=0.2)]
    for k, x in enumerate((-0.235, -0.078, 0.078, 0.235)):
        a = palm + (x, 0.075, 0.13)
        parts.append(skin(tube([a, palm + (x * 1.08, 0.055, 0.34), palm + (x * 1.1, -0.13, 0.415),
                                palm + (x * 1.1, -0.27, 0.40)], [0.092, 0.095, 0.085, 0.066], 14), ao=0.1))
        nail = palm + (x * 1.1, -0.255, 0.458)
        parts.append(blob(nail, 0.045, 0.058, 0.022, "#e9dfae", SATIN))
    t = palm + (-s * 0.30, -0.02, 0.02)
    parts.append(skin(tube([t, t + (-s * 0.14, -0.03, 0.17), t + (-s * 0.12, -0.12, 0.31)], [0.13, 0.10, 0.072], 12),
                      ao=0.1))
    return parts


def arm_node(name, fore, s):
    shoulder = np.array([s * 1.28, 1.30, -0.22])
    a = Node(name, tuple(shoulder))
    elbow = np.array([s * 0.68, -0.34, 0.42])
    a.add(skin(tube([(0, 0, 0), elbow * 0.5 + (s * 0.06, 0.04, 0), elbow], [0.37, 0.34, 0.28], 20), ao=0.2))
    a.add(torus(0, 0, 0, 0.34, 0.05, seg=28, sides=8).rot(rz=-s * 63).move(*(elbow * 0.42 + (s * 0.02, 0.03, 0)))
          .paint(GOLD, METAL, ao=0))
    f = a.child(Node(fore, tuple(elbow)))
    wrist = np.array([-s * 0.22, 0.06, 0.66])
    f.add(skin(tube([(0, 0, 0), wrist * 0.5 + (s * 0.05, 0.02, 0), wrist], [0.29, 0.30, 0.215], 20), ao=0.2))
    d = wrist / np.linalg.norm(wrist)
    yaw = math.degrees(math.atan2(d[0], d[2]))
    for k, c in ((0.72, GOLD), (0.90, RED)):
        r = 0.255 if c == GOLD else 0.235
        f.add(torus(0, 0, 0, r, 0.052 if c == GOLD else 0.04, seg=28, sides=8).rot(rx=90).rot(ry=yaw)
              .move(*(wrist * k + (s * 0.02, 0.01, 0))).paint(c, METAL if c == GOLD else SATIN, ao=0))
    palm = wrist + (-s * 0.06, 0.0, 0.19)
    f.add(*hand_parts(s, palm))
    return a


def ogre():
    root = Node("Ogre")
    root.child(torso_node())
    root.child(belly_node())
    root.child(napkin_node())
    root.child(head_node())
    root.child(arm_node("ArmL", "ForeL", -1))
    root.child(arm_node("ArmR", "ForeR", 1))
    return root


# ---- the fist that comes down on the floor -----------------------------------

def fist():
    """Clenched, knuckles down, origin where they touch the floor. The camera looks down on it, so
    the fingers are four fat rolls over the top with deep folds between them, and only a stub of
    wrist leaves backwards towards the ogre."""
    root = Node("Fist")
    n = root.child(Node("Hand"))
    n.add(skin(big(0, 0.46, -0.14, 0.82, 0.42, 0.56, 36, 24), SKIN_D, ao=0.25))
    for x in (-0.57, -0.19, 0.19, 0.57):
        n.add(skin(tube([(x, 0.78, -0.30), (x * 1.03, 0.92, 0.18), (x * 1.06, 0.66, 0.60), (x * 1.04, 0.28, 0.58),
                         (x, 0.20, 0.24)], [0.17, 0.195, 0.19, 0.17, 0.14], 18), SKIN, ao=0.25))
        n.add(skin(blob((x * 1.04, 0.96, 0.24), 0.14, 0.11, 0.16, "#ffffff", seg=18, rings=12), SKIN_L))
    # the thumb, folded across the fingers
    n.add(skin(tube([(-0.86, 0.60, -0.20), (-0.86, 0.56, 0.42), (-0.56, 0.44, 0.76), (-0.12, 0.40, 0.82)],
                    [0.24, 0.22, 0.17, 0.13], 16), ao=0.2))
    n.add(blob((-0.10, 0.45, 0.91), 0.085, 0.075, 0.05, "#e9dfae", SATIN))
    wrist, end = np.array([0.0, 0.62, -0.52]), np.array([0.08, 1.02, -1.20])
    n.add(skin(tube([wrist, (wrist + end) / 2, end], [0.44, 0.38, 0.24], 24), ao=0.15))
    d = end - wrist
    tilt = math.degrees(math.atan2(d[2], d[1]))
    n.add(torus(0, 0, 0, 0.43, 0.10, seg=36, sides=10).rot(rx=tilt).move(*(wrist + d * 0.22)).paint(GOLD, METAL, ao=0))
    n.add(torus(0, 0, 0, 0.38, 0.065, seg=36, sides=10).rot(rx=tilt).move(*(wrist + d * 0.56)).paint(RED, SATIN, ao=0))
    return root


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    print("ogre", write_glb(f"{OUT}/ogre.glb", ogre()), "tris")
    print("fist", write_glb(f"{OUT}/fist.glb", fist()), "tris")
