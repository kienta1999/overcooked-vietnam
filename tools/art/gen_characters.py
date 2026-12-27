"""Builds assets/models/characters/char_0..7.glb. Run: python3 tools/art/gen_characters.py

0-3 the first four cooks, 4 Cô Ba, 5 Ông Sáu, 6 the tabby cat, 7 the water buffalo. All share one rig.
Shirts are not coloured here: the game gives them the colour of the seat (Mesh.seat)."""
import math
import os

from artkit import (MATTE, SATIN, METAL, Mesh, Node, _grid, cyl, rgb, ellipsoid, lathe, rbox, torus, tube, write_glb)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/characters")

LOOKS = [  # apron, apron trim, trousers, skin (or fur), hair (or stripes)
    ("#fff3dc", "#f0b429", "#3d4a63", "#f7c59a", "#3a2418"),
    ("#ffd76a", "#e8453c", "#4a3b52", "#eeb287", "#241712"),
    ("#4f8f5b", "#fff3dc", "#54423a", "#f9cda6", "#5a331d"),
    ("#f4e2c4", "#c2452d", "#3b3f46", "#e3a577", "#1d1512"),
    ("#8c5391", "#ffe0a3", "#33283f", "#f6c29c", "#241720"),  # Cô Ba
    ("#d9c7a0", "#7b5134", "#565a52", "#e9ae86", "#f6f3ec"),  # Ông Sáu
    ("#fff3dc", "#267a80", "#37505c", "#c29462", "#6b4327"),  # Mèo Mướp
    ("#8a5a3b", "#f3dcaa", "#453a35", "#8e93a3", "#4a4a57"),  # Trâu
]
CAT, BUFFALO = 6, 7
SEAT_APRONS = {1: 3, 2: 4}  # look -> part; their colours are in ArtLib, not in LOOKS
CREAM = "#fff0d8"
HOOF = "#3b3034"
HEAD_Y = 0.30  # head centre above the neck pivot
HR = (0.325, 0.30, 0.30)


def head_parts(i, skin, hair):
    h = Node("Head", (0, 0.44, 0))
    cy = HEAD_Y
    if i == CAT:
        cat_head(h, cy, skin, hair)
    elif i == BUFFALO:
        buffalo_head(h, cy, skin, hair)
    else:
        human_head(h, i, cy, skin, hair)
    return h


def human_head(h, i, cy, skin, hair):
    h.add(ellipsoid(0, cy, 0, *HR, seg=24, rings=14).paint(skin, ao=0.10))
    if i != 5:
        # Hair: a cap over the back and top, plus a soft fringe.
        h.add(ellipsoid(0, cy + 0.015, -0.035, 0.335, 0.31, 0.305, seg=22, rings=10, lat0=8).rot()
              .paint(hair, SATIN, ao=0.05))
        h.add(ellipsoid(0, cy - 0.02, -0.075, 0.325, 0.29, 0.27, seg=20, rings=10).paint(hair, SATIN))
    if i < 4:
        for x, y, z, r in ((-0.11, 0.212, 0.195, 0.14), (0.07, 0.222, 0.195, 0.13), (0.19, 0.165, 0.185, 0.085)):
            if i != 2:  # the scarf covers the fringe
                h.add(ellipsoid(x, cy + y, z, r, r * 0.42, r * 0.55, seg=14, rings=8).paint(hair, ao=0.0))
    brow = "#d8d2c8" if i == 5 else hair
    for s in (-1, 1):  # ears
        h.add(ellipsoid(s * 0.318, cy - 0.03, 0.0, 0.045, 0.072, 0.055, seg=14, rings=10).paint(skin))
        # cheeks and brows
        h.add(ellipsoid(s * 0.185, cy - 0.085, 0.234, 0.062, 0.036, 0.028, seg=14, rings=8).paint("#f4877a", ao=0))
        lift = 0.012 if i == 5 else 0.0  # clear of the glasses
        h.add(tube([(s * 0.075, cy + 0.115 + lift, 0.288), (s * 0.115, cy + 0.132 + lift, 0.280),
                    (s * 0.160, cy + 0.118 + lift, 0.262)], 0.024 if i == 5 else 0.012, 6).paint(brow, ao=0))
    nose = 1.3 if i == 5 else 1.0
    h.add(ellipsoid(0, cy - 0.055, 0.298, 0.040 * nose, 0.033 * nose, 0.035 * nose, seg=14, rings=10)
          .paint(skin, ao=0.04))
    # smile
    drop = 0.022 if i == 5 else 0.0  # under the moustache
    h.add(tube([(-0.062, cy - 0.122 - drop, 0.275 - drop * 0.4), (-0.028, cy - 0.147 - drop, 0.279 - drop * 0.4),
                (0.0, cy - 0.152 - drop, 0.280 - drop * 0.4), (0.028, cy - 0.147 - drop, 0.279 - drop * 0.4),
                (0.062, cy - 0.122 - drop, 0.275 - drop * 0.4)], 0.012, 8).paint("#8a2f2a", ao=0))
    for name, s in (("EyeL", -1), ("EyeR", 1)):
        e = h.child(Node(name, (s * 0.112, cy + 0.025, 0.272)))
        e.add(ellipsoid(0, 0, 0, 0.046, 0.064, 0.030, seg=16, rings=12).paint("#2a1b17", SATIN, ao=0))
        e.add(ellipsoid(0.013, 0.024, 0.027, 0.015, 0.017, 0.008, seg=10, rings=8).paint("#ffffff", SATIN, ao=0))
        if i == 4:  # lashes, which close with the eye
            e.add(tube([(s * 0.012, 0.060, 0.022), (s * 0.044, 0.050, 0.014), (s * 0.070, 0.066, -0.004)],
                       [0.012, 0.012, 0.006], 6).paint(hair, ao=0))
    if i == 4:
        co_ba(h, cy, hair)
    elif i == 5:
        ong_sau(h, cy, hair)
    else:
        h.add(*hat(i, cy))


def flower(x, y, z, size, petal, rx=0.0, ry=0.0, rz=0.0):
    """Five round petals facing +Z, then turned."""
    parts = []
    for k in range(5):
        a = math.radians(72 * k + 10)
        parts.append(ellipsoid(0, size * 0.62, 0, size * 0.46, size * 0.58, size * 0.22, seg=12, rings=7)
                     .rot(rz=math.degrees(a)).paint(petal, SATIN, ao=0.04))
    parts.append(ellipsoid(0, 0, size * 0.2, size * 0.34, size * 0.34, size * 0.22, seg=12, rings=7)
                 .paint("#ffd23f", SATIN, ao=0))
    return [p.rot(rx, ry, rz).move(x, y, z) for p in parts]


def co_ba(h, cy, hair):
    # a middle parting: two sweeps of hair down to the temples
    for s in (-1, 1):
        h.add(ellipsoid(0, 0, 0, 0.165, 0.062, 0.085, seg=18, rings=9).rot(rz=-s * 24)
              .move(s * 0.135, cy + 0.205, 0.185).paint(hair, SATIN, ao=0.0))
        h.add(ellipsoid(s * 0.272, cy + 0.060, 0.090, 0.048, 0.125, 0.085).paint(hair, SATIN, ao=0))
        # gold drop earrings with a jade bead
        h.add(torus(0, 0, 0, 0.032, 0.010, seg=14, sides=6).rot(rx=90)
              .move(s * 0.345, cy - 0.120, 0.035).paint("#ffc93c", METAL, ao=0))
        h.add(ellipsoid(s * 0.345, cy - 0.176, 0.035, 0.030, 0.034, 0.030).paint("#35c2a0", SATIN, ao=0.1))
    # the big bun, its gold band and the flower
    h.add(ellipsoid(0, cy + 0.368, -0.085, 0.192, 0.148, 0.175, seg=22, rings=12).paint(hair, SATIN, ao=0.12))
    h.add(torus(0, cy + 0.275, -0.078, 0.142, 0.028, seg=24).paint("#ffc93c", SATIN, ao=0.1))
    # a shine that shows the bun as hair and not a hat
    h.add(tube([(-0.115, cy + 0.438, 0.028), (-0.038, cy + 0.484, 0.032), (0.050, cy + 0.488, 0.028)],
               [0.006, 0.014, 0.006], 6).paint("#6a4a5c", SATIN, ao=0))
    h.add(*flower(0.190, cy + 0.335, 0.055, 0.105, "#ff86b0", rx=-30, ry=26))
    h.add(ellipsoid(0.262, cy + 0.268, 0.030, 0.068, 0.022, 0.038).rot().paint("#5cb85c", SATIN, ao=0))


def ong_sau(h, cy, hair):
    white = hair
    # white hair: a fringe round the back and fluffy tufts over the ears
    h.add(ellipsoid(0, cy - 0.01, -0.062, 0.338, 0.285, 0.285, seg=22, rings=12, lat0=-40, lat1=75)
          .paint(white, SATIN, ao=0.14))
    for s in (-1, 1):
        for x, y, z, r in ((0.315, 0.075, 0.035, 0.088), (0.345, 0.000, -0.055, 0.092),
                           (0.300, 0.145, -0.020, 0.080)):
            h.add(ellipsoid(s * x, cy + y, z, r, r * 0.9, r, seg=14, rings=8).paint(white, ao=0.14))
        # the moustache, thick in the middle and curling out
        h.add(tube([(s * 0.008, cy - 0.096, 0.312), (s * 0.070, cy - 0.106, 0.318),
                    (s * 0.135, cy - 0.130, 0.288), (s * 0.180, cy - 0.108, 0.250)],
                   [0.040, 0.046, 0.027, 0.010], 10).paint(white, ao=0.10))
        # round glasses: rim and side arm
        ring = [(s * 0.112 + 0.082 * math.cos(math.radians(k * 18)),
                 cy + 0.025 + 0.082 * math.sin(math.radians(k * 18)), 0.322) for k in range(21)]
        h.add(tube(ring, 0.0135, 6, caps=False).paint("#4a3428", SATIN, ao=0))
        h.add(tube([(s * 0.194, cy + 0.035, 0.318), (s * 0.290, cy + 0.035, 0.195),
                    (s * 0.345, cy + 0.015, 0.02)], 0.016, 6).paint("#4a3428", SATIN, ao=0))
    h.add(tube([(-0.032, cy + 0.045, 0.325), (0.0, cy + 0.058, 0.332), (0.032, cy + 0.045, 0.325)],
               0.0135, 6).paint("#4a3428", SATIN, ao=0))
    h.add(*beret(cy))


def beret(cy):
    prof = [(0.245, -0.012), (0.300, -0.005), (0.388, 0.040), (0.400, 0.075), (0.350, 0.125),
            (0.215, 0.160), (0.0, 0.168)]
    parts = [lathe(prof, 26, sharp=60).paint("#7d3f62", ao=0.24),
             torus(0, -0.008, 0, 0.268, 0.024, seg=28).paint("#512640", ao=0),
             tube([(0, 0.155, 0), (0.012, 0.215, -0.008)], 0.022, 8).paint("#512640", ao=0)]
    return [p.scale(0.93).rot(rx=-17, rz=-15).move(0.045, cy + 0.232, -0.045) for p in parts]


def decal(centre, radii, path, widths, colour, lift=0.006, steps=12):
    """A tapered stripe lying on an ellipsoid. path: [(longitude, latitude)] in degrees, 0 0 = front."""
    import numpy as np
    pts = np.array(path, float)
    at = np.linspace(0, len(pts) - 1, steps + 1)
    lon = np.interp(at, range(len(pts)), pts[:, 0])
    lat = np.interp(at, range(len(pts)), pts[:, 1])
    wid = np.interp(np.linspace(0, len(widths) - 1, steps + 1), range(len(widths)), widths)
    lo, la = np.radians(lon), np.radians(lat)
    unit = np.stack([np.cos(la) * np.sin(lo), np.sin(la), np.cos(la) * np.cos(lo)], axis=1)
    on = unit * radii
    nrm = unit / radii
    nrm /= np.linalg.norm(nrm, axis=1)[:, None]
    pos, out = [], []
    for i in range(steps + 1):
        t = on[min(i + 1, steps)] - on[max(i - 1, 0)]
        side = np.cross(nrm[i], t)
        side /= np.linalg.norm(side)
        for k, up in ((-1, lift * 0.3), (0, lift), (1, lift * 0.3)):
            pos.append(on[i] + side * wid[i] * 0.5 * k + nrm[i] * up + centre)
            out.append(nrm[i])
    return Mesh(pos, out, _grid(steps + 1, 3)).paint(colour, ao=0)


def animal_eyes(h, cy, x, y, z, iris, size=1.0):
    for name, s in (("EyeL", -1), ("EyeR", 1)):
        e = h.child(Node(name, (s * x, cy + y, z)))
        e.add(ellipsoid(0, 0, 0, 0.058 * size, 0.070 * size, 0.030, seg=18, rings=12).paint(iris, SATIN, ao=0))
        e.add(ellipsoid(0, -0.002, 0.018, 0.036 * size, 0.056 * size, 0.018, seg=14, rings=10)
              .paint("#24140f", SATIN, ao=0))
        e.add(ellipsoid(0.014, 0.024, 0.034, 0.016, 0.018, 0.008, seg=10, rings=8).paint("#ffffff", SATIN, ao=0))


def cat_head(h, cy, fur, stripe):
    import numpy as np
    radii = np.array([0.338, 0.292, 0.300])
    c = np.array([0.0, cy, 0.0])
    h.add(ellipsoid(0, cy, 0, *radii, seg=28, rings=16).paint(fur, ao=0.10))
    # fluffy cheek tufts, which widen the face
    for s in (-1, 1):
        for y, z, ln, tilt in ((-0.060, 0.050, 0.092, 8), (-0.130, 0.040, 0.078, 30)):
            h.add(ellipsoid(0, 0, 0, ln, ln * 0.48, ln * 0.55, seg=14, rings=8).rot(rz=-tilt)
                  .move(s * 0.305, cy + y, z).paint(fur, ao=0.06))
    # the tabby marks: an M on the brow, stripes over the crown and on the cheeks
    for path, w in (([(0, 24), (0, 50), (0, 85)], [0.020, 0.048, 0.040]),
                    ([(12, 30), (19, 52), (38, 72)], [0.014, 0.044, 0.020]),
                    ([(-12, 30), (-19, 52), (-38, 72)], [0.014, 0.044, 0.020]),
                    ([(180, 62), (180, 30), (180, -5)], [0.040, 0.055, 0.012]),
                    ([(145, 68), (140, 35), (142, 8)], [0.035, 0.052, 0.010]),
                    ([(-145, 68), (-140, 35), (-142, 8)], [0.035, 0.052, 0.010])):
        h.add(decal(c, radii, path, w, stripe))
    for s in (-1, 1):
        for path, w in (([(s * 100, 28), (s * 80, 22), (s * 52, 19)], [0.040, 0.034, 0.006]),
                        ([(s * 108, 4), (s * 86, -1), (s * 61, -4)], [0.038, 0.032, 0.006]),
                        ([(s * 112, 52), (s * 80, 50), (s * 55, 43)], [0.040, 0.030, 0.006])):
            h.add(decal(c, radii, path, w, stripe))
    # ears, upright and pink inside
    for s in (-1, 1):
        ear = [lathe([(0.0, -0.02), (0.128, -0.015), (0.098, 0.075), (0.040, 0.170), (0.012, 0.202),
                      (0.0, 0.208)], 20, sharp=70).scale(1.0, 1.0, 0.56).paint(fur, ao=0.06),
               lathe([(0.0, 0.0), (0.078, 0.002), (0.056, 0.064), (0.020, 0.128), (0.0, 0.140)], 16, sharp=70)
               .scale(1.0, 1.0, 0.34).move(0, 0.010, 0.050).paint("#ff9f9a", ao=0.15),
               ellipsoid(0, 0.186, 0, 0.022, 0.032, 0.016).paint(stripe, ao=0)]
        h.add(*[p.rot(rx=-6, rz=-s * 25).move(s * 0.198, cy + 0.215, 0.010) for p in ear])
    # muzzle: two cream pads, a pink nose and the little w of a mouth
    for s in (-1, 1):
        h.add(ellipsoid(s * 0.058, cy - 0.102, 0.262, 0.078, 0.060, 0.064, seg=18, rings=12).paint(CREAM, ao=0.08))
        h.add(ellipsoid(s * 0.198, cy - 0.066, 0.226, 0.055, 0.032, 0.028, seg=14, rings=8).paint("#f4877a", ao=0))
        h.add(tube([(0.0, cy - 0.096, 0.336), (s * 0.030, cy - 0.128, 0.326), (s * 0.072, cy - 0.110, 0.313)],
                   0.010, 6).paint("#7a2f2a", ao=0))
        for y0, y1, y2 in ((-0.075, -0.052, -0.040), (-0.100, -0.102, -0.108), (-0.124, -0.150, -0.176)):
            h.add(tube([(s * 0.105, cy + y0, 0.305), (s * 0.270, cy + y1, 0.265), (s * 0.455, cy + y2, 0.170)],
                       [0.0085, 0.0075, 0.004], 4).paint("#fffaf0", SATIN, ao=0))
    h.add(ellipsoid(0, cy - 0.147, 0.268, 0.048, 0.040, 0.040).paint(CREAM, ao=0.1))
    h.add(ellipsoid(0, cy - 0.070, 0.326, 0.040, 0.028, 0.024).paint("#ff7d87", SATIN, ao=0.1))
    animal_eyes(h, cy, 0.122, 0.030, 0.270, "#9ccf3a", 1.04)


def buffalo_head(h, cy, hide, dark):
    h.add(ellipsoid(0, cy + 0.005, -0.005, 0.322, 0.296, 0.295, seg=26, rings=14).paint(hide, ao=0.14))
    # the broad muzzle
    h.add(ellipsoid(0, cy - 0.108, 0.238, 0.205, 0.122, 0.128, seg=26, rings=14).paint("#e3c8c0", ao=0.18))
    for s in (-1, 1):
        h.add(ellipsoid(s * 0.082, cy - 0.072, 0.357, 0.033, 0.026, 0.014).rot().paint("#5a3f44", ao=0))
        h.add(ellipsoid(s * 0.215, cy - 0.045, 0.215, 0.050, 0.032, 0.026, seg=14, rings=8).paint("#e98a8e", ao=0))
        h.add(tube([(s * 0.070, cy + 0.138, 0.270), (s * 0.118, cy + 0.150, 0.262),
                    (s * 0.170, cy + 0.130, 0.240)], 0.015, 6).paint(dark, ao=0))
        # leaf shaped ears that stick out sideways
        ear = [ellipsoid(0, 0, 0, 0.125, 0.062, 0.038, seg=18, rings=10).paint(hide, ao=0.1),
               ellipsoid(0.012, 0, 0.024, 0.088, 0.038, 0.022, seg=14, rings=8).paint("#e8a7a4", ao=0.05)]
        for p in ear:
            if s < 0:
                p.pos[:, 0] = -p.pos[:, 0]
                p.nrm[:, 0] = -p.nrm[:, 0]
                p._orient()
        h.add(*[p.rot(rz=-s * 14).move(s * 0.405, cy + 0.015, -0.020) for p in ear])
        # the horns: out, then up and in, with a dark tip
        h.add(tube([(s * 0.180, cy + 0.205, -0.020), (s * 0.320, cy + 0.245, -0.030),
                    (s * 0.430, cy + 0.325, -0.040), (s * 0.462, cy + 0.440, -0.045)],
                   [0.078, 0.066, 0.052, 0.034], 12).paint("#f4e6c4", SATIN, ao=0.2))
        h.add(tube([(s * 0.461, cy + 0.432, -0.045), (s * 0.438, cy + 0.512, -0.048)],
                   [0.033, 0.011], 10).paint("#7a6248", SATIN, ao=0))
        h.add(torus(0, 0, 0, 0.067, 0.012, seg=18, sides=6).rot(rz=-s * 66)
              .move(s * 0.300, cy + 0.238, -0.028).paint("#c9b48c", ao=0))
    h.add(tube([(-0.075, cy - 0.166, 0.334), (-0.035, cy - 0.188, 0.343), (0.0, cy - 0.193, 0.345),
                (0.035, cy - 0.188, 0.343), (0.075, cy - 0.166, 0.334)], 0.012, 8).paint("#7a2f2a", ao=0))
    animal_eyes(h, cy, 0.122, 0.052, 0.268, "#ffffff")
    # a tuft on the brow and a little conical hat between the horns
    for x, y, z, r in ((-0.045, 0.262, 0.170, 0.052), (0.020, 0.268, 0.178, 0.060), (0.070, 0.250, 0.170, 0.042)):
        h.add(ellipsoid(x, cy + y, z, r, r * 0.55, r * 0.7, seg=12, rings=8).paint(dark, ao=0))
    prof = [(0.02, -0.010), (0.150, -0.008), (0.232, -0.016), (0.240, -0.004), (0.215, 0.010),
            (0.150, 0.052), (0.085, 0.102), (0.020, 0.146), (0.0, 0.150)]
    parts = [lathe(prof, 24, sharp=55).paint("#f1d48a", ao=0.2)]
    for r, y in ((0.160, 0.050), (0.092, 0.101)):
        parts.append(torus(0, y, 0, r, 0.006, seg=22, sides=4).paint("#c99d52", ao=0))
    parts.append(torus(0, -0.008, 0, 0.234, 0.010, seg=24, sides=4).paint("#b9843c", ao=0))
    h.add(*[p.rot(rx=-12).move(0, cy + 0.305, -0.035) for p in parts])


def hat(i, cy):
    if i == 0:  # non la: conical leaf hat with concentric ribs
        y = cy + 0.20
        prof = [(0.02, -0.02), (0.30, -0.015), (0.50, -0.035), (0.515, -0.015), (0.47, 0.015),
                (0.34, 0.095), (0.19, 0.19), (0.05, 0.27), (0.0, 0.28)]
        parts = [lathe(prof, 26, sharp=55).move(0, y, -0.02).paint("#f1d48a", ao=0.2)]
        for r, h in ((0.42, 0.047), (0.31, 0.116), (0.20, 0.186), (0.10, 0.247)):
            parts.append(torus(0, y + h, -0.02, r, 0.007, seg=26, sides=4).paint("#c99d52", ao=0))
        parts.append(torus(0, y - 0.018, -0.02, 0.505, 0.014, seg=28, sides=4).paint("#b9843c", ao=0))
        for p in parts:
            p.move(0, -y, 0.02).scale(0.9).rot(rx=-24).move(0, y, -0.085)
        return parts
    if i == 1:  # bucket hat
        y = cy + 0.19
        prof = [(0.335, 0.0), (0.425, -0.075), (0.445, -0.055), (0.35, 0.045), (0.325, 0.07),
                (0.29, 0.21), (0.25, 0.245), (0.0, 0.262)]
        parts = [lathe(prof, 24, sharp=60).paint("#ece0c2", ao=0.2),
                 lathe([(0.328, 0.062), (0.336, 0.07), (0.312, 0.135), (0.302, 0.135)], 24).seat(ao=0),
                 ellipsoid(0.16, 0.10, 0.275, 0.032, 0.032, 0.014).paint("#ffc93c", SATIN)]
        return [p.scale(0.94).rot(rx=-22).move(0, y + 0.01, -0.055) for p in parts]
    if i == 2:  # khan ran: black and white checkered scarf tied over the head
        dome = ellipsoid(0, cy + 0.035, -0.02, 0.35, 0.315, 0.325, seg=36, rings=16, lat0=20)
        parts = [checker(dome, 9)]
        parts.append(checker(torus(0, cy + 0.145, -0.02, 0.322, 0.034, seg=56, sides=5), 9, flip=True))
        knot = checker(ellipsoid(0.33, cy + 0.12, 0.02, 0.085, 0.075, 0.08), 9)
        tail1 = checker(tube([(0.34, cy + 0.11, 0.0), (0.42, cy + 0.0, -0.02), (0.44, cy - 0.13, 0.0)],
                             [0.05, 0.06, 0.025], 10), 14)
        tail2 = checker(tube([(0.33, cy + 0.14, -0.03), (0.42, cy + 0.10, -0.12), (0.47, cy + 0.02, -0.18)],
                             [0.045, 0.05, 0.02], 10), 14, flip=True)
        return parts + [knot, tail1, tail2]
    # mu coi: green pith helmet with brim, band and red star-free badge
    y = cy + 0.17
    prof = [(0.33, 0.0), (0.43, -0.045), (0.445, -0.025), (0.365, 0.035), (0.345, 0.06),
            (0.335, 0.14), (0.28, 0.235), (0.17, 0.295), (0.0, 0.315)]
    parts = [lathe(prof, 24, sharp=60).paint("#6f8a3a", SATIN, ao=0.22),
             lathe([(0.347, 0.05), (0.356, 0.065), (0.343, 0.105), (0.333, 0.11)], 24).paint("#4c6128", ao=0),
             cyl(0, 0.318, 0, 0.038, 0.035).paint("#4c6128", SATIN),
             ellipsoid(0, 0.125, 0.338, 0.05, 0.05, 0.02).paint("#f2c230", METAL)]
    return [p.scale(0.93).rot(rx=-22).move(0, y + 0.01, -0.05) for p in parts]


def checker(mesh, n=0, flip=False):
    """Gingham: split into flat-shaded-colour quads (triangle pairs keep their smooth normals)."""
    import numpy as np
    tri = mesh.idx.reshape(-1)
    mesh.pos, mesh.nrm = mesh.pos[tri], mesh.nrm[tri]
    mesh.idx = np.arange(len(tri)).reshape(-1, 3)
    centre = mesh.pos[mesh.idx].mean(axis=1)
    quad = centre.reshape(-1, 2, 3).mean(axis=1) if len(centre) % 2 == 0 else centre
    cell = np.floor(quad * 17.0 + 0.31).astype(int)
    odd = (cell % 2).sum(axis=1) + (1 if flip else 0)
    shades = np.array([rgb("#e4dfd6"), rgb("#7d7674"), rgb("#2f2a2c"), rgb("#7d7674"), rgb("#e4dfd6")])
    col = shades[odd]
    if len(centre) % 2 == 0:
        col = np.repeat(col, 6, axis=0)
    else:
        col = np.repeat(col, 3, axis=0)
    mesh.col = col
    mesh.mat = np.zeros(len(mesh.pos))
    return mesh


def foot(leg, i, skin):
    if i == CAT:  # a soft cream paw with three toes
        leg.add(rbox(0, -0.245, 0.04, 0.175, 0.11, 0.255, 0.052).paint(CREAM, ao=0.22))
        leg.add(rbox(0, -0.292, 0.04, 0.180, 0.028, 0.262, 0.012).paint("#e8cfa6"))
        for x in (-0.048, 0.0, 0.048):
            leg.add(ellipsoid(x, -0.252, 0.158, 0.033, 0.040, 0.030).paint(CREAM, ao=0.1))
    elif i == BUFFALO:  # a cloven hoof
        leg.add(rbox(0, -0.230, 0.035, 0.165, 0.08, 0.215, 0.040).paint(skin, ao=0.15))
        for s in (-1, 1):
            leg.add(rbox(s * 0.047, -0.277, 0.047, 0.084, 0.058, 0.250, 0.024).paint(HOOF, SATIN, ao=0.1))
    else:
        leg.add(rbox(0, -0.245, 0.04, 0.175, 0.11, 0.255, 0.052).paint("#5b3a2a", SATIN, ao=0.25))
        leg.add(rbox(0, -0.292, 0.04, 0.180, 0.028, 0.262, 0.012).paint("#f3e5cb"))


def forearm_and_hand(arm, i, s, end, skin, hair):
    """Below the elbow. The hand is the same size for everybody: a hand, a paw or a hoof."""
    elbow = (s * 0.045, -0.12, 0.005)
    arm.add(tube([elbow, end], [0.062, 0.055], 9).paint(skin, ao=0.05))
    hx, hy, hz = end[0] * 1.08, end[1] - 0.04, end[2] + 0.01
    if i == CAT:
        arm.add(tube([(s * 0.060, -0.172, 0.009), (s * 0.064, -0.198, 0.011)], 0.063, 10, caps=False)
                .paint(hair, ao=0))
        arm.add(ellipsoid(hx, hy, hz, 0.082, 0.085, 0.082).paint(CREAM, ao=0.1))
        for x in (-0.036, 0.0, 0.036):
            arm.add(ellipsoid(hx + x, hy - 0.052, hz + 0.052, 0.027, 0.032, 0.027).paint(CREAM, ao=0))
        arm.add(ellipsoid(hx - s * 0.055, end[1] - 0.02, 0.065, 0.034, 0.038, 0.034).paint(CREAM))
    elif i == BUFFALO:
        arm.add(ellipsoid(hx, hy, hz, 0.080, 0.083, 0.080).paint(skin, ao=0.1))
        arm.add(ellipsoid(hx, hy, hz, 0.086, 0.089, 0.086, lat0=-90, lat1=-4).paint(HOOF, SATIN, ao=0.1))
        arm.add(torus(hx, hy - 0.006, hz, 0.082, 0.010, seg=20).paint("#6a5c60", ao=0))
    else:
        arm.add(ellipsoid(hx, hy, hz, 0.082, 0.085, 0.082).paint(skin, ao=0.1))
        arm.add(ellipsoid(hx - s * 0.055, end[1] - 0.02, 0.065, 0.034, 0.038, 0.034).paint(skin))


def tail(body, i, fur, stripe):
    """Behind and out to the left, so that it shows from the front and stays clear of the throwing arm."""
    import numpy as np
    if i == CAT:
        path = np.array([(-0.02, 0.07, -0.21), (-0.17, 0.05, -0.34), (-0.34, 0.11, -0.36), (-0.46, 0.25, -0.33),
                         (-0.50, 0.42, -0.29), (-0.46, 0.56, -0.26), (-0.38, 0.62, -0.25)])
        fine = []
        for a, b in zip(path, path[1:]):
            fine += [a + (b - a) * k / 3 for k in range(3)]
        fine.append(path[-1])
        # one smooth tube, ringed by colouring whole bands of it
        whole = tube([tuple(p) for p in fine], 0.060, 10, caps=False).paint(fur, ao=0.04)
        for k in range(len(fine)):
            colour = CREAM if k >= len(fine) - 3 else (stripe if k % 4 in (2, 3) and k > 3 else None)
            if colour:
                whole.col[k * 10:(k + 1) * 10] = rgb(colour)
        body.add(whole)
        body.add(ellipsoid(*fine[-1], 0.060, 0.060, 0.060).paint(CREAM, ao=0))
    elif i == BUFFALO:
        body.add(tube([(-0.02, 0.09, -0.21), (-0.18, 0.11, -0.33), (-0.33, 0.07, -0.33), (-0.41, -0.04, -0.28)],
                      [0.040, 0.034, 0.028, 0.024], 8).paint(fur, ao=0.05))
        body.add(ellipsoid(0, 0, 0, 0.062, 0.095, 0.062).rot(rz=-24).move(-0.445, -0.105, -0.265)
                 .paint(stripe, ao=0.1))


def character(i):
    apron, trim, trousers, skin, hair = LOOKS[i]
    root = Node("Rig")
    for name, s in (("LegL", -1), ("LegR", 1)):
        leg = root.child(Node(name, (s * 0.115, 0.30, 0.0)))
        leg.add(tube([(0, 0.02, 0), (0, -0.19, 0)], [0.098, 0.082], 10).paint(trousers))
        foot(leg, i, skin)
    body = root.child(Node("Body", (0, 0.30, 0)))
    torso = [(0.0, -0.05), (0.17, -0.04), (0.25, 0.01), (0.285, 0.11), (0.28, 0.22), (0.245, 0.34),
             (0.18, 0.43), (0.10, 0.47), (0.0, 0.48)]
    body.add(lathe(torso, 24, sharp=65).scale(1, 1, 0.86).seat(ao=0.2))
    body.add(lathe([(0.262, 0.0), (0.272, 0.015), (0.291, 0.09), (0.284, 0.095)], 24).scale(1, 1, 0.86)
             .paint(trousers, ao=0))
    # apron: a curved panel hugging the front of the torso
    for panel, ao in ((apron_panel(torso, -0.02, 0.265, 58), 0.12), (apron_panel(torso, 0.255, 0.355, 30), 0.0)):
        # the yellow and the green apron take their colour from the seat (ArtLib.seat_material)
        body.add(panel.seat(SEAT_APRONS[i], ao=ao) if i in SEAT_APRONS else panel.paint(apron, ao=ao))
    body.add(apron_panel(torso, 0.235, 0.265, 66, lift=0.022).paint(trim, ao=0))
    if i == CAT:  # the pocket is a fish
        body.add(ellipsoid(-0.018, 0.105, 0.264, 0.062, 0.042, 0.020).paint(trim, ao=0))
        body.add(tube([(0.030, 0.105, 0.262), (0.082, 0.105, 0.252)], [0.008, 0.036], 8).paint(trim, ao=0))
        body.add(ellipsoid(-0.042, 0.115, 0.283, 0.010, 0.010, 0.006).paint("#ffffff", SATIN, ao=0))
    else:
        body.add(apron_panel(torso, 0.06, 0.145, 24, lift=0.026).paint(trim, ao=0))
    if i == 4:  # a small flower on the bib
        body.add(*flower(0.0, 0.315, 0.232, 0.045, "#ff86b0", rx=-30))
    for s in (-1, 1):
        body.add(tube([(s * 0.125, 0.345, 0.205), (s * 0.13, 0.43, 0.14), (s * 0.085, 0.475, 0.02)],
                      0.017, 6).paint(trim, ao=0))
    body.add(torus(0, 0.46, 0.0, 0.105, 0.032).seat(2))
    tail(body, i, skin, hair)
    body.child(head_parts(i, skin, hair))
    for name, s in (("ArmL", -1), ("ArmR", 1)):
        arm = body.child(Node(name, (s * 0.255, 0.35, 0.0)))
        end = (s * 0.075, -0.245, 0.015)
        arm.add(ellipsoid(0, -0.008, 0, 0.087, 0.087, 0.087).seat(ao=0.08))
        arm.add(tube([(0, 0, 0), (s * 0.045, -0.12, 0.005)], [0.088, 0.078], 10).seat(ao=0.05))
        forearm_and_hand(arm, i, s, end, skin, hair)
        arm.add(torus(s * 0.047, -0.12, 0.005, 0.066, 0.02, seg=18).seat(2, ao=0))
    # hand tools, shown only while an action plays (parented to the right arm in code)
    knife = root.child(Node("Knife", (0, -10, 0)))
    knife.add(rbox(0, 0, 0, 0.055, 0.05, 0.13, 0.022).paint("#7a4a2b", SATIN))
    knife.add(rbox(0, -0.035, 0.17, 0.022, 0.13, 0.22, 0.008).paint("#dfe6ec", METAL))
    sponge = root.child(Node("Sponge", (0, -10, 0)))
    sponge.add(rbox(0, 0, 0, 0.15, 0.075, 0.11, 0.03).paint("#ffd23f"))
    sponge.add(rbox(0, -0.045, 0, 0.145, 0.03, 0.105, 0.012).paint("#2f9e6e"))
    for x, y, z, r in ((0.05, 0.05, 0.02, 0.035), (-0.035, 0.055, -0.02, 0.028), (0.0, 0.06, 0.045, 0.022)):
        sponge.add(ellipsoid(x, y, z, r, r, r).paint("#f4fbff", SATIN, ao=0))
    return root


def apron_panel(torso, y0, y1, half_deg, lift=0.012, rows=6, cols=10):
    """Band of the torso surface pushed slightly outward, spanning +-half_deg around the front."""
    import numpy as np
    from artkit import Mesh, _grid
    ys = [p[1] for p in torso]
    rs = [p[0] for p in torso]
    pos, nrm = [], []
    for i in range(rows + 1):
        t = i / rows
        y = y0 + (y1 - y0) * t
        r = float(np.interp(y, ys, rs)) + lift
        slope = float(np.interp(y + 0.02, ys, rs) - np.interp(y - 0.02, ys, rs)) / 0.04
        for k in range(cols + 1):
            a = math.radians(-half_deg + 2 * half_deg * k / cols)
            pos.append((r * math.sin(a), y, r * math.cos(a) * 0.86))
            n = np.array([math.sin(a), -slope, math.cos(a) / 0.86])
            nrm.append(n / np.linalg.norm(n))
    return Mesh(pos, nrm, _grid(rows + 1, cols + 1))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for i in range(len(LOOKS)):
        print(i, write_glb(f"{OUT}/char_{i}.glb", character(i)), "tris")
