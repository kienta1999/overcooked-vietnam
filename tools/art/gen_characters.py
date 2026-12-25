"""Builds assets/models/characters/char_0..3.glb. Run: python3 tools/art/gen_characters.py"""
import math
import os

from artkit import (MATTE, SATIN, METAL, Node, cyl, ellipsoid, lathe, rbox, torus, tube, write_glb)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/characters")

LOOKS = [  # shirt, shirt dark, apron, apron trim, trousers, skin, hair
    ("#e8453c", "#b82f2c", "#fff3dc", "#f0b429", "#3d4a63", "#f7c59a", "#3a2418"),
    ("#2f7de1", "#1f5cb0", "#ffd76a", "#e8453c", "#4a3b52", "#eeb287", "#241712"),
    ("#f7bd1f", "#cf9410", "#4f8f5b", "#fff3dc", "#54423a", "#f9cda6", "#5a331d"),
    ("#3faa55", "#2c8040", "#f4e2c4", "#c2452d", "#3b3f46", "#e3a577", "#1d1512"),
]
HEAD_Y = 0.30  # head centre above the neck pivot
HR = (0.325, 0.30, 0.30)


def head_parts(i, skin, hair, shirt):
    h = Node("Head", (0, 0.44, 0))
    cy = HEAD_Y
    h.add(ellipsoid(0, cy, 0, *HR, seg=24, rings=14).paint(skin, ao=0.10))
    # Hair: a cap over the back and top, plus a soft fringe.
    h.add(ellipsoid(0, cy + 0.015, -0.035, 0.335, 0.31, 0.305, seg=22, rings=10, lat0=8).rot()
          .paint(hair, SATIN, ao=0.05))
    h.add(ellipsoid(0, cy - 0.02, -0.075, 0.325, 0.29, 0.27, seg=20, rings=10).paint(hair, SATIN))
    for x, y, z, r in ((-0.11, 0.212, 0.195, 0.14), (0.07, 0.222, 0.195, 0.13), (0.19, 0.165, 0.185, 0.085)):
        if i != 2:  # the scarf covers the fringe
            h.add(ellipsoid(x, cy + y, z, r, r * 0.42, r * 0.55, seg=14, rings=8).paint(hair, ao=0.0))
    for s in (-1, 1):  # ears
        h.add(ellipsoid(s * 0.318, cy - 0.03, 0.0, 0.045, 0.072, 0.055, seg=14, rings=10).paint(skin))
        # cheeks and brows
        h.add(ellipsoid(s * 0.185, cy - 0.085, 0.234, 0.062, 0.036, 0.028, seg=14, rings=8).paint("#f4877a", ao=0))
        h.add(tube([(s * 0.075, cy + 0.115, 0.288), (s * 0.115, cy + 0.132, 0.280),
                    (s * 0.160, cy + 0.118, 0.262)], 0.012, 6).paint(hair, ao=0))
    h.add(ellipsoid(0, cy - 0.055, 0.298, 0.040, 0.033, 0.035, seg=14, rings=10).paint(skin, ao=0.04))
    # smile
    h.add(tube([(-0.062, cy - 0.122, 0.275), (-0.028, cy - 0.147, 0.279), (0.0, cy - 0.152, 0.280),
                (0.028, cy - 0.147, 0.279), (0.062, cy - 0.122, 0.275)], 0.012, 8).paint("#8a2f2a", ao=0))
    for name, s in (("EyeL", -1), ("EyeR", 1)):
        e = h.child(Node(name, (s * 0.112, cy + 0.025, 0.272)))
        e.add(ellipsoid(0, 0, 0, 0.046, 0.064, 0.030, seg=16, rings=12).paint("#2a1b17", SATIN, ao=0))
        e.add(ellipsoid(0.013, 0.024, 0.027, 0.015, 0.017, 0.008, seg=10, rings=8).paint("#ffffff", SATIN, ao=0))
    h.add(*hat(i, cy, shirt))
    return h


def hat(i, cy, shirt):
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
                 lathe([(0.328, 0.062), (0.336, 0.07), (0.312, 0.135), (0.302, 0.135)], 24).paint("#2f7de1", ao=0),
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
    from artkit import rgb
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


def character(i):
    shirt, shirt_d, apron, trim, trousers, skin, hair = LOOKS[i]
    root = Node("Rig")
    for name, s in (("LegL", -1), ("LegR", 1)):
        leg = root.child(Node(name, (s * 0.115, 0.30, 0.0)))
        leg.add(tube([(0, 0.02, 0), (0, -0.19, 0)], [0.098, 0.082], 10).paint(trousers))
        leg.add(rbox(0, -0.245, 0.04, 0.175, 0.11, 0.255, 0.052).paint("#5b3a2a", SATIN, ao=0.25))
        leg.add(rbox(0, -0.292, 0.04, 0.180, 0.028, 0.262, 0.012).paint("#f3e5cb"))
    body = root.child(Node("Body", (0, 0.30, 0)))
    torso = [(0.0, -0.05), (0.17, -0.04), (0.25, 0.01), (0.285, 0.11), (0.28, 0.22), (0.245, 0.34),
             (0.18, 0.43), (0.10, 0.47), (0.0, 0.48)]
    body.add(lathe(torso, 24, sharp=65).scale(1, 1, 0.86).paint(shirt, ao=0.2))
    body.add(lathe([(0.262, 0.0), (0.272, 0.015), (0.291, 0.09), (0.284, 0.095)], 24).scale(1, 1, 0.86)
             .paint(trousers, ao=0))
    # apron: a curved panel hugging the front of the torso
    body.add(apron_panel(torso, -0.02, 0.265, 58).paint(apron, ao=0.12))
    body.add(apron_panel(torso, 0.255, 0.355, 30).paint(apron, ao=0))
    body.add(apron_panel(torso, 0.235, 0.265, 66, lift=0.022).paint(trim, ao=0))
    body.add(apron_panel(torso, 0.06, 0.145, 24, lift=0.026).paint(trim, ao=0))
    for s in (-1, 1):
        body.add(tube([(s * 0.125, 0.345, 0.205), (s * 0.13, 0.43, 0.14), (s * 0.085, 0.475, 0.02)],
                      0.017, 6).paint(trim, ao=0))
    body.add(torus(0, 0.46, 0.0, 0.105, 0.032).paint(shirt_d))
    body.child(head_parts(i, skin, hair, shirt))
    for name, s in (("ArmL", -1), ("ArmR", 1)):
        arm = body.child(Node(name, (s * 0.255, 0.35, 0.0)))
        end = (s * 0.075, -0.245, 0.015)
        arm.add(ellipsoid(0, -0.008, 0, 0.087, 0.087, 0.087).paint(shirt, ao=0.08))
        arm.add(tube([(0, 0, 0), (s * 0.045, -0.12, 0.005)], [0.088, 0.078], 10).paint(shirt, ao=0.05))
        arm.add(tube([(s * 0.045, -0.12, 0.005), end], [0.062, 0.055], 9).paint(skin, ao=0.05))
        arm.add(torus(s * 0.047, -0.12, 0.005, 0.066, 0.02, seg=18).paint(shirt_d, ao=0))
        arm.add(ellipsoid(end[0] * 1.08, end[1] - 0.04, end[2] + 0.01, 0.082, 0.085, 0.082).paint(skin, ao=0.1))
        arm.add(ellipsoid(end[0] * 1.08 - s * 0.055, end[1] - 0.02, 0.065, 0.034, 0.038, 0.034).paint(skin))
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
    for i in range(4):
        print(i, write_glb(f"{OUT}/char_{i}.glb", character(i)), "tris")
