"""Xuyen Viet plate dishes: com tam, com ga, banh xeo, nem lui, banh cuon (and the vegetarian goi cuon).
Item models sit on z = 0; pl_* pieces share the plate's origin; roll_* pieces share the mat's origin."""
import math

from mathutils import Vector

import dishes as D
import models as M
from geo import (CLEAR, GLOSS, MATTE, Mesh, blob, catmull, decal, grid, lathe, leaf, mix, noise, oval, rgb, rnd,
                 shade, slab, tube)

TAU = math.tau
Z = D.PLATE_Z
BOTTOM = Z - 0.001


def _ground(me):
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


def _soft(me, ao=0.24):
    """Pale food turns grey with the normal occlusion."""
    me.ao = ao
    return me


def _quad(me, a, b, c, d, mat=GLOSS):
    """Two sided quad (thin sheets are seen from both sides). The back gets its own vertices."""
    me.face([a, b, c, d], mat)
    me.face([me.vert(me.v[i] - Vector((0, 0, 0.0012)), me.c[i]) for i in (d, c, b, a)], mat)


def crumb(r, col, squash=1.0):
    """Octahedron: a rice grain, a bit of peanut, a fried shallot flake (8 triangles)."""
    me = Mesh()
    p = [me.vert(v, col) for v in ((r, 0, 0), (0, r * 0.55, 0), (-r, 0, 0), (0, -r * 0.55, 0),
                                   (0, 0, r * 0.45 * squash), (0, 0, -r * 0.45 * squash))]
    for i in range(4):
        me.face([p[i], p[(i + 1) % 4], p[4]], GLOSS)
        me.face([p[(i + 1) % 4], p[i], p[5]], GLOSS)
    return me


def sprinkle(count, radius, z, cols, size, seed, flat=1.0):
    me = Mesh()
    r = rnd(seed)
    for i in range(count):
        a, d = r.random() * TAU, math.sqrt(r.random()) * radius
        me.add(crumb(size * r.uniform(0.7, 1.25), cols[i % len(cols)]),
               pos=(math.cos(a) * d, math.sin(a) * d * flat, z + r.uniform(0, size * 0.4)),
               rot=(r.uniform(-20, 20), r.uniform(-20, 20), r.uniform(0, 180)))
    return me


# ---------------------------------------------------------------- pork chop

def _chop_outline():
    pts = [(0.175, -0.01), (0.16, -0.08), (0.095, -0.125), (0.01, -0.12), (-0.055, -0.085), (-0.12, -0.07),
           (-0.165, -0.02), (-0.155, 0.045), (-0.1, 0.085), (-0.02, 0.095), (0.06, 0.115), (0.13, 0.1), (0.17, 0.05)]
    loop = pts + pts[:1]
    out = []
    for a, b in zip(loop, loop[1:]):
        for k in range(3):
            t = k / 3
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            j = 1 + 0.035 * noise(x, y, 0.3, 40)
            out.append((x * j, y * j))
    return out


SUON = {
    # meat, meat 2, fat, edge, mark, bone
    "raw": ("#ee6f74", "#d6505c", "#fff0e6", "#f7b4ac", None, "#f6ead2"),
    "cooked": ("#c8661a", "#97400c", "#f4b04a", "#7c3208", "#3c1604", "#f4dfb4"),
    "burnt": ("#2c1a12", "#170d09", "#4c3426", "#120a07", "#060403", "#7b6a54"),
}


def suon(state, thick=0.036):
    meat, meat2, fat, edge, mark, bone = [rgb(h) if h else None for h in SUON[state]]
    mat = MATTE if state == "burnt" else GLOSS
    outline = _chop_outline()

    def col(p, c, s):
        x, y, _ = p
        v = noise(x, y, 0.4, 30) + 0.5 * noise(y, x, 1.0, 70)
        if s > 0.86:
            return fat if y > 0.035 else edge
        if state == "raw" and abs(v - 0.3) < 0.12:
            return mix(meat, fat, 0.7)
        return mix(meat, meat2, 0.5 + v * 0.8)

    rings = [(s, rgb(SUON[state][0])) for s in (0.0, 0.2, 0.36, 0.5, 0.63, 0.74, 0.83)] + [(0.88, edge), (0.93, edge)]
    me = slab(outline, thick, rings, mat, col, dome=0.14)
    top = thick * 1.1
    if mark:
        for k, c in enumerate((-0.075, -0.005, 0.065)):
            a = Vector((c - 0.04, -0.075 + 0.008 * k, top))
            b = Vector((c + 0.052, 0.055 - 0.006 * k, top))
            path = [a, a.lerp(b, 0.5) + Vector((0, 0, 0.006)), b]
            me.add(tube(catmull(path, 8), lambda t: 0.004 + 0.008 * math.sin(math.pi * t), 6, mark, mat, 0.45))
    # the rib along the back, its knob poking well out
    path = catmull([(0.09, 0.1, thick * 0.7), (-0.03, 0.093, thick * 0.9), (-0.13, 0.095, thick * 0.8),
                    (-0.23, 0.13, thick * 0.7)], 18)
    me.add(tube(path, lambda t: 0.022 + (0.006 if t > 0.88 else 0), 9, bone, mat, 0.95))
    for k in (-1, 1):
        me.add(blob(0.025, 0.022, 0.018, nu=10, nv=6, color=bone, mat=mat), pos=(-0.236 + k * 0.012, 0.132 + k * 0.017, thick * 0.7))
    if state == "raw":  # fat cap and marbling
        for pts, w in (([(0.165, -0.03), (0.13, -0.1), (0.05, -0.12)], 0.012),
                       ([(-0.11, 0.02), (-0.05, -0.02), (0.01, 0.0), (0.05, -0.03)], 0.006),
                       ([(0.04, 0.04), (0.08, 0.02), (0.13, 0.04)], 0.006), ([(-0.04, -0.05), (0.02, -0.075)], 0.005)):
            path = catmull([(x, y, top) for x, y in pts], 10)
            me.add(tube(path, lambda t, w=w: w * (0.3 + math.sin(math.pi * t)), 6, fat, mat, 0.4))
    if state == "cooked":
        for x, y in ((0.09, 0.02), (-0.09, -0.04), (0.02, -0.09)):
            me.add(blob(0.022, 0.012, 0.003, nu=10, nv=5, color=rgb("#ffc86a"), mat=GLOSS), pos=(x, y, top), rot=(0, 0, 40))
    return me


# ---------------------------------------------------------------- batters

def batter_bowl(col, col2, specks=None, seed=1):
    white, rim = D.WHITE, D.BLUE
    me = lathe([(0, 0, D.WHITE_D), (0.09, 0, D.WHITE_D), (0.145, 0.03, white), (0.172, 0.085, white),
                (0.178, 0.092, rim), (0.174, 0.102, rim), (0.163, 0.097, white), (0.146, 0.066, white),
                (0, 0.06, white)], 30, GLOSS)
    me.add(M.broth_disc(0.158, col, col2, 6, seed), pos=(0, 0, 0.082))
    if specks:
        me.add(sprinkle(16, 0.1, 0.09, specks, 0.014, seed + 3))
    steel = rgb("#dfe6ea")
    cup = blob(0.062, 0.062, 0.03, nu=16, nv=8, color=steel, mat=GLOSS)
    for v in cup.v:
        v.z = min(v.z, 0.006)
    me.add(cup, pos=(0.045, -0.01, 0.095))
    me.add(M.broth_disc(0.052, mix(col, rgb("#ffffff"), 0.25), col, 4, seed), pos=(0.045, -0.01, 0.102))
    handle = catmull([(0.09, -0.01, 0.102), (0.15, -0.01, 0.135), (0.2, -0.01, 0.2), (0.245, -0.01, 0.21)], 12)
    me.add(tube(handle, 0.013, 8, steel, GLOSS, 0.6))
    drip = catmull([(-0.07, -0.15, 0.1), (-0.08, -0.175, 0.101), (-0.082, -0.178, 0.065)], 8)
    me.add(tube(drip, lambda t: 0.012 - 0.003 * t + (0.005 if t > 0.85 else 0), 7, col, GLOSS))
    return me


def bamboo_tray(r=0.2):
    a, b = rgb("#d3a04c"), rgb("#a87428")
    return lathe([(0, 0, b), (r, 0, b), (r * 1.06, 0.022, a), (r, 0.028, b), (r * 0.93, 0.016, a), (r * 0.62, 0.015, b),
                  (r * 0.31, 0.014, a), (0, 0.014, b)], 32, MATTE,
                 lambda p, c: mix(c, b, max(0.0, math.sin(p[0] * 150) * math.sin(p[1] * 150))))


def sheet(w, d, z, cols, alpha=0.86, mat=CLEAR, seed=0, fold=True, nx=14, ny=12):
    """Soft steamed rice sheet: rounded rectangle with gentle wrinkles and one edge folded over."""
    me = Mesh()
    base, hi = rgb(cols[0], alpha), rgb(cols[1], min(1, alpha + 0.1))
    rows = []
    for j in range(ny + 1):
        v = -1 + 2 * j / ny
        row = []
        for i in range(nx + 1):
            u = -1 + 2 * i / nx
            x = u * w * (1 - 0.16 * v * v)
            y = v * d * (1 - 0.16 * u * u)
            wr = math.sin(u * 5.0 + v * 2.0 + seed) * math.cos(v * 4.0 - u + seed)
            h = z + 0.014 * wr + 0.005 * noise(x, y, seed, 45)
            if fold and u > 0.45:
                t = (u - 0.45) / 0.55
                x = w * (0.45 + 0.3 * math.sin(t * math.pi * 0.8)) * (1 - 0.16 * v * v)
                h += 0.045 * (1 - math.cos(t * math.pi)) * 0.5
                x -= w * 0.32 * max(0, t - 0.45)
            col = mix(base, hi, 0.5 + wr)
            if i in (0, nx) or j in (0, ny):
                col = hi
            row.append(me.vert((x, y, h), col))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(nx):
            _quad(me, a[i], a[i + 1], b[i + 1], b[i], mat)
    return me


def bot_gao(state):
    if state == "raw":
        return _soft(batter_bowl(rgb("#fffdf4"), rgb("#e9e4d2"), seed=2), 0.3)
    me = bamboo_tray()
    if state == "cooked":
        me.add(sheet(0.168, 0.14, 0.038, ("#e9ecea", "#ffffff"), 0.74, seed=1))
        me.add(sprinkle(14, 0.09, 0.042, [rgb("#3f9a2a")], 0.01, 5))
        return _soft(me, 0.26)
    me.add(sheet(0.14, 0.12, 0.028, ("#4a3018", "#1c1009"), 1.0, MATTE, 3))
    me.add(sprinkle(26, 0.11, 0.035, [rgb("#120b07"), rgb("#8a5a22")], 0.022, 6))
    return me


XEO = {
    "cooked": ("#ffc41f", "#ee9208", "#b85c06", "#ffe37a"),
    "burnt": ("#4a2a10", "#24130a", "#120905", "#6a4018"),
}


def crepe(state, open_h=0.075, rx=0.2, ry=0.19, seed=0):
    """Folded banh xeo: fold along +Y, the mouth of the half moon faces the camera (-Y)."""
    main, dark, edge, hi = [rgb(h) for h in XEO[state]]
    mat = MATTE if state == "burnt" else GLOSS
    me = Mesh()
    na, ns = 26, 7

    def layer(top, lift, under):
        rows = []
        for k in range(ns + 1):
            s = k / ns
            row = []
            for i in range(na + 1):
                a = math.pi * i / na
                j = 1 + (0.035 * noise(a * 3, seed, lift, 2.6) + (0.02 if i % 2 else -0.02)) * (1 if k == ns else 0)
                x, y = math.cos(a) * rx * s * j, ry * 0.5 - math.sin(a) * ry * s * j
                h = 0.008
                if top:
                    h = 0.012 + lift * max(0.0, math.sin(a)) ** 0.55 * math.sin(min(1, s * 1.15) * math.pi * 0.62) ** 0.9
                    h += 0.004 * noise(x, y, seed, 75) * s
                v = noise(x, y, seed, 38) + 0.6 * noise(y, x, seed + 2, 85)
                col = mix(main, dark, max(0, v) * 1.5)
                if v < -0.45:
                    col = hi
                if s > 0.72:
                    col = mix(col, edge, (s - 0.72) * 4.0)
                if under:
                    col, h = mix(hi, main, 0.3), h - 0.006
                row.append(me.vert((x, y, h), col))
            rows.append(row)
        for a_, b_ in zip(rows, rows[1:]):
            for i in range(na):
                q = [a_[i], a_[i + 1], b_[i + 1], b_[i]]
                me.face(list(reversed(q)) if under else q, mat)

    layer(False, 0.0, False)
    layer(True, open_h, False)
    layer(True, open_h, True)
    fold = [Vector((rx * (-0.98 + 1.96 * t / 10), ry * 0.5 + 0.003, 0.012)) for t in range(11)]
    me.add(tube(fold, lambda t: 0.004 + 0.009 * math.sin(math.pi * t), 7, dark, mat))
    return me


def bot_xeo(state):
    if state == "raw":
        return batter_bowl(rgb("#ffd21a"), rgb("#f0a808"), [rgb("#3f9a2a"), rgb("#7cc43c")], 4)
    me = Mesh().add(crepe(state, 0.06, 0.215, 0.22, 3), pos=(0, -0.01, 0))
    return _ground(me)


# ---------------------------------------------------------------- minced pork

def thit_bam(state):
    me = Mesh()
    r = rnd(31)
    mat = MATTE if state == "burnt" else GLOSS
    cols = {"raw": ["#ee7c80", "#f59a94", "#dc5f68", "#f7a8a0", "#fff0e4"],
            "cooked": ["#a85a1e", "#c57a2c", "#8a4414", "#d8913c", "#b86a24"],
            "burnt": ["#2a1a10", "#160e09", "#3c2718", "#0e0806", "#24160e"]}[state]
    cols = [rgb(h) for h in cols]
    # heaped crumbs on a golden-angle spiral
    n = 56
    for i in range(n):
        d = math.sqrt((i + 0.5) / n)
        a = i * 2.39996
        s = r.uniform(0.028, 0.042)
        z = 0.085 * (1 - d * d) + s * 0.55
        me.add(blob(s, s * r.uniform(.7, .95), s * 0.72, nu=7, nv=4, color=cols[r.randrange(len(cols))], mat=mat,
                    bump=0.3, bf=60, seed=i),
               pos=(math.cos(a) * d * 0.15, math.sin(a) * d * 0.125, z), rot=(r.uniform(-25, 25), 0, r.uniform(0, 180)))
    if state != "burnt":
        bits = [rgb("#2c1812"), rgb("#43251a")] if state == "cooked" else []
        for i in range(13 if bits else 0):  # wood ear
            d, a = math.sqrt((i + 0.4) / 13) * 0.12, i * 2.39996 + 1.0
            me.add(blob(0.03, 0.012, 0.007, nu=9, nv=5, color=bits[i % 2], mat=GLOSS, bump=0.35, bf=40, seed=i),
                   pos=(math.cos(a) * d, math.sin(a) * d * 0.85, 0.135 - d * d * 5.0), rot=(r.uniform(-30, 30), 0, r.uniform(0, 180)))
        if state == "cooked":
            for i in range(6):
                a = i * 1.9
                me.add(M.scallion_ring(rgb("#4aa62c"), 0.017, 0.012), pos=(math.cos(a) * 0.065, math.sin(a) * 0.05, 0.122),
                       rot=(15, 10, 0))
    return _ground(me)


# ---------------------------------------------------------------- lemongrass skewers

NEM = {"raw": ("#f08a86", "#e26a6c", "#ffe0d8", None), "cooked": ("#e0701a", "#b84a0c", "#ffac3c", "#5a2006"),
       "burnt": ("#2a180e", "#140b07", "#43291a", "#050302")}


def skewer(state, seed=0, length=0.44):
    meat, meat2, hi, char = [rgb(h) if h else None for h in NEM[state]]
    mat = MATTE if state == "burnt" else GLOSS
    me = Mesh()
    stalk = [Vector((-length / 2 + length * k / 12, 0, 0.042)) for k in range(13)]

    def stalk_col(t, a):
        c = mix(rgb("#f8f3c4"), rgb("#8fb83e"), max(0, t - 0.15) * 1.5)
        return mix(c, rgb("#3a2a14"), 0.6) if state == "burnt" else c

    me.add(tube(stalk, lambda t: 0.017 - 0.006 * t, 7, stalk_col, mat))
    n = 22
    body = [Vector((-0.135 + 0.25 * k / n, 0, 0.042)) for k in range(n + 1)]

    def rad(t):
        return 0.041 * (min(1.0, math.sin(math.pi * (0.06 + 0.88 * t)) * 1.7) ** 0.6) * (1 + 0.07 * math.sin(t * 24 + seed * 2))

    def col(t, a):
        v = noise(t * 9 + seed, math.cos(a) * 2, math.sin(a) * 2, 2.2)
        c = mix(meat, meat2, 0.5 + v)
        if v < -0.45:
            c = hi
        if char and math.sin(t * 26 + seed + math.cos(a)) > 0.82 and math.sin(a) > -0.2:
            return char
        return c

    me.add(tube(body, rad, 12, col, mat, 0.95, 0.6))
    return me


def nem_lui(state):
    me = Mesh()
    for i, (y, x, rz) in enumerate(((-0.092, -0.01, -3), (0.0, 0.015, 2), (0.092, -0.005, 6))):
        me.add(skewer(state, i), pos=(x, y, 0), rot=(0, 0, rz))
    return _ground(Mesh().add(me, rot=(0, 0, 24)))


# ---------------------------------------------------------------- chicken

GA = {"raw": ("#f6c4ae", "#ffe0c8", "#e89c8c"), "cooked": ("#ffc52c", "#ffe27a", "#e8940c"),
      "burnt": ("#3a2212", "#5e3c1c", "#160c07")}


def ga_whole(state):
    skin, hi, dark = [rgb(h) for h in GA[state]]
    mat = MATTE if state == "burnt" else GLOSS
    bone = rgb("#fff2d8") if state != "burnt" else rgb("#6e5c48")

    def col(x, y, z):
        v = noise(x, y, z, 3.5)
        return mix(mix(skin, dark, max(0, -z) * 0.8 + max(0, v) * 0.35), hi, max(0, z - 0.45) * 1.3)

    me = Mesh()
    me.add(blob(0.15, 0.102, 0.078, 0.95, 0.95, 26, 14, col, mat, 0.03, 22), pos=(-0.035, 0, 0.078))
    for s in (-1, 1):
        # drumstick: thigh against the body, bone tip pointing right and up
        path = catmull([(0.03, s * 0.07, 0.08), (0.105, s * 0.088, 0.115), (0.165, s * 0.05, 0.12),
                        (0.215, s * 0.006, 0.125)], 16)
        me.add(tube(path, lambda t: 0.016 + 0.046 * max(0.0, math.sin(math.pi * min(1.0, t * 1.15 + 0.12))) ** 1.5, 12,
                    lambda t, a, s=s: mix(mix(skin, dark, 0.45 + 0.1 * s), dark, max(0, -math.sin(a)) * 0.6), mat))
        end = path[-1]
        for k in (-1, 1):
            me.add(blob(0.021, 0.019, 0.018, nu=10, nv=6, color=bone, mat=mat), pos=(end.x + 0.018, end.y + k * 0.014, end.z + 0.004))
        wing = catmull([(-0.06, s * 0.108, 0.11), (-0.005, s * 0.142, 0.08), (-0.09, s * 0.135, 0.062),
                        (-0.135, s * 0.095, 0.08)], 14)
        me.add(tube(wing, lambda t: 0.029 - 0.014 * t, 8, mix(skin, dark, 0.25), mat, 0.8))
    return _ground(Mesh().add(me, rot=(0, 0, -78)))


def shred(length, width, col, mat=GLOSS, bend=0.012):
    """A torn strip of chicken."""
    path = catmull([(-length / 2, 0, 0), (-length * 0.15, bend, 0.012), (length * 0.2, bend * 0.4, 0.011),
                    (length / 2, -bend, 0)], 7)
    return tube(path, lambda t: width * (0.55 + 0.45 * math.sin(math.pi * (0.08 + 0.84 * t))), 6, col, mat, 0.75)


def meat_slice(skin, meat, mat=GLOSS, seed=0):
    """Slice across the breast: white meat, a band of golden skin down one long side."""
    def col(x, y, z):
        if x < -0.45:
            return skin
        return mix(meat, rgb("#e9bd80"), 0.55) if math.sin(y * 9 + x * 4 + seed) > 0.7 else meat

    return blob(0.03, 0.06, 0.015, 0.7, 0.6, 16, 14, col, mat, 0.05, 45, seed)


def sliced_chicken(state="cooked"):
    """Com ga Hoi An: a mound of torn white strips, some with golden skin, resting on z = 0."""
    burnt = state == "burnt"
    skin = rgb("#2a170b") if burnt else rgb("#ffae08")
    meat, meat2 = (rgb("#6a4526"), rgb("#2c1a0e")) if burnt else (rgb("#fffaea"), rgb("#ffe7b8"))
    mat = MATTE if burnt else GLOSS
    me = Mesh()
    r = rnd(17)
    n = 40
    for i in range(n):
        d, a = math.sqrt((i + 0.5) / n), i * 2.39996
        x, y = math.cos(a) * d * 0.105, math.sin(a) * d * 0.072
        z = 0.008 + 0.068 * (1 - d * d)
        col = skin if i % 7 == 1 else (meat if i % 3 else meat2)
        # strips lie across the mound, drooping outwards
        me.add(shred(r.uniform(0.072, 0.1), r.uniform(0.0105, 0.015), col, mat, r.uniform(-0.016, 0.016)),
               pos=(x, y, z), rot=(r.uniform(-12, 12), x * 190, math.degrees(a) + r.uniform(35, 145)))
    for i in range(3):
        me.add(meat_slice(skin, meat, mat, i), pos=((i - 1) * 0.064, -0.006 - 0.008 * abs(i - 1), 0.08 - 0.006 * abs(i - 1)),
               rot=(14, (i - 1) * 16 - 14, -(i - 1) * 24 - 8))
    return me


def ga_chopped(state):
    if state != "raw":
        me = Mesh().add(sliced_chicken(state), scale=1.55)
        return _soft(_ground(me), 0.22)
    skin, meat, meat2, bone = rgb("#ffdcc0"), rgb("#f59c90"), rgb("#e87874"), rgb("#fff4e0")
    me = Mesh()
    spots = [(-0.1, 0.05, 0.0, 20), (0.015, 0.075, 0.0, -15), (0.11, 0.035, 0.0, 70), (-0.07, -0.055, 0.0, -40),
             (0.055, -0.055, 0.0, 10), (-0.01, 0.01, 0.055, 45)]
    for i, (x, y, z, rz) in enumerate(spots):
        def col(px, py, pz, i=i):
            if pz > 0.2 and px < 0.35:
                return mix(skin, rgb("#f4bc9c"), 0.5 + noise(px, py, i, 7))
            return mix(meat, meat2, 0.5 + noise(px, py, pz + i, 4))
        me.add(blob(0.062, 0.046, 0.036, 0.7, 0.8, 16, 9, col, GLOSS, 0.12, 30, i), pos=(x, y, z + 0.036), rot=(0, 0, rz))
        if i % 2 == 0:
            a = math.radians(rz)
            p = Vector((x + math.cos(a) * 0.055, y + math.sin(a) * 0.055, z + 0.04))
            q = p + Vector((math.cos(a) * 0.035, math.sin(a) * 0.035, 0.008))
            me.add(tube([p, q], 0.012, 7, bone, GLOSS))
            me.add(blob(0.017, 0.017, 0.015, nu=9, nv=6, color=bone, mat=GLOSS), pos=tuple(q))
    leg = catmull([(-0.07, -0.02, 0.095), (0.0, -0.03, 0.105), (0.075, -0.045, 0.1), (0.13, -0.052, 0.1)], 14)
    me.add(tube(leg, lambda t: 0.052 * (1 - t) ** 1.2 + 0.015, 10, lambda t, a: mix(skin, rgb("#f2b49a"), t), GLOSS))
    for k in (-1, 1):
        me.add(blob(0.02, 0.019, 0.017, nu=9, nv=6, color=bone, mat=GLOSS), pos=(0.148, -0.052 + k * 0.014, 0.1))
    return _ground(me)


# ---------------------------------------------------------------- rice

def rice_dome(cols, radius=0.11, height=0.105, grains=190, grain=0.016, seed=1):
    """Scoop of loose grains: a lumpy core covered in grains."""
    main, hi, low = [rgb(h) for h in cols]
    me = Mesh()
    rows = [(radius, 0.0), (radius * 0.99, height * 0.28), (radius * 0.87, height * 0.6), (radius * 0.6, height * 0.85),
            (radius * 0.3, height * 0.97), (0, height)]
    me.add(lathe([(r, z, mix(low, main, z / height * 1.6)) for r, z in rows], 22, MATTE, None, 0.05, seed))
    r = rnd(seed)
    for i in range(grains):
        f = (i + 0.5) / grains
        a = i * 2.39996
        nz = 1 - f * 0.93
        rr = math.sqrt(max(0, 1 - nz * nz))
        p = (math.cos(a) * rr * radius * 1.015, math.sin(a) * rr * radius * 1.015, max(0.006, nz * height * 1.01))
        c = hi if i % 3 == 0 else (main if i % 3 == 1 else mix(main, low, 0.35))
        me.add(crumb(grain * r.uniform(0.75, 1.15), c, 1.5), pos=p,
               rot=(r.uniform(-25, 25), math.degrees(math.asin(min(1, rr))) * 0.7, math.degrees(a) + r.uniform(-60, 60)))
    for i in range(22):  # stray grains
        a, d = r.random() * TAU, radius * r.uniform(1.03, 1.2)
        me.add(crumb(grain * 0.8, hi, 1.4), pos=(math.cos(a) * d, math.sin(a) * d, 0.004), rot=(0, 0, r.uniform(0, 180)))
    return me


RICE_WHITE = ("#fbf6e8", "#ffffff", "#e2d8c0")
RICE_YELLOW = ("#ffc61c", "#ffdf52", "#e09206")


def leaf_round(r=0.17, z=0.0, seed=2):
    g1, g2 = rgb("#2f8a22"), rgb("#54a82e")

    def col(p, c, s):
        if abs(p[1]) < 0.005:
            return rgb("#a9cf62")
        return mix(g1, g2, 0.5 + 0.5 * math.sin((p[0] + abs(p[1]) * 0.6) * 150))

    return Mesh().add(slab(oval(r, r * 0.86, 30, 0.05, seed), 0.007, [(s / 5, g1) for s in range(5)], MATTE, col),
                      pos=(0, 0, z))


def com(cols):
    me = leaf_round(0.175)
    me.add(rice_dome(cols, 0.125, 0.12, 200, 0.018), pos=(0, 0, 0.006))
    return _soft(me, 0.3)


# ---------------------------------------------------------------- sauces

def dip_bowl(col, col2, r=0.076):
    s = r / 0.076
    me = lathe([(0, 0, D.WHITE_D), (0.048 * s, 0, D.WHITE_D), (0.07 * s, 0.028, D.WHITE), (0.078 * s, 0.056, D.BLUE),
                (0.075 * s, 0.064, D.BLUE), (0.067 * s, 0.06, D.WHITE), (0.06 * s, 0.038, D.WHITE), (0, 0.038, D.WHITE)],
               28, GLOSS)
    me.add(M.broth_disc(0.067 * s, col, col2, 5, 3), pos=(0, 0, 0.052))
    return me


def peanut_bowl(r=0.076):
    me = dip_bowl(rgb("#a9580f"), rgb("#7c3a08"), r)
    s = r / 0.076
    me.add(sprinkle(16, 0.04 * s, 0.059, [rgb("#f6cf80"), rgb("#e0a850")], 0.012 * s, 8))
    me.add(M.chili_slice(0.019 * s), pos=(0.014 * s, -0.008, 0.062))
    return me


def cham_bowl(r=0.076):
    me = dip_bowl(rgb("#ffa62a"), rgb("#d86a08"), r)
    s = r / 0.076
    for i, (x, y) in enumerate(((-0.025, 0.012), (0.022, 0.02), (0.008, -0.03))):
        me.add(M.chili_slice(0.019 * s), pos=(x * s, y * s, 0.057), rot=(8, i * 9, 0))
    me.add(sprinkle(10, 0.042 * s, 0.058, [rgb("#fff4d8"), rgb("#ff7a12")], 0.012 * s, 12))
    return me


def tuong_dau():
    me = peanut_bowl(0.175)
    for v in me.v:
        v.z *= 0.62 if v.z > 0.1 else 1.0
    steel = rgb("#dfe6ea")
    handle = catmull([(0.02, 0.0, 0.11), (0.09, 0.02, 0.15), (0.175, 0.04, 0.2)], 10)
    me.add(tube(handle, 0.015, 8, steel, GLOSS, 0.6))
    for x, y in ((-0.05, 0.055), (-0.07, -0.03)):
        me.add(blob(0.03, 0.019, 0.014, nu=12, nv=7, color=rgb("#e9b86a"), mat=GLOSS), pos=(x, y, 0.128), rot=(0, 0, x * 900))
    return me


# ---------------------------------------------------------------- rolls

def steamed_roll(length=0.27, r=0.046, seed=0, filled=True):
    """One banh cuon lying along X, base at z = 0: a soft, flat white tube with the mince showing through."""
    me = Mesh()
    rr = rnd(seed)
    n = 18

    if filled:
        for i in range(26):
            x = -0.38 * length + 0.76 * length * (i + 0.5) / 26
            me.add(crumb(rr.uniform(0.012, 0.019), rgb(("#8a5430", "#c08a50", "#e0b486", "#4a2c1c")[i % 4]), 1.8),
                   pos=(x, rr.uniform(-0.3, 0.3) * r, r * rr.uniform(0.8, 1.02)),
                   rot=(rr.uniform(-30, 30), 0, rr.uniform(0, 180)))

    def rad(t):
        return r * (0.86 + 0.14 * min(1, math.sin(math.pi * (0.05 + 0.9 * t)) * 2)) * (1 + 0.035 * math.sin(t * 19 + seed))

    def col(t, a):
        fold = 0.5 + 0.5 * math.sin(t * 13 + a * 2 + seed)
        al = 0.7 if (filled and math.sin(a) > 0.35 and 0.07 < t < 0.93) else 0.96
        return mix(rgb("#f4f2ea", al), rgb("#ffffff", al + 0.07), fold)

    shell = [Vector((-length / 2 + length * k / n, 0.004 * math.sin(k / n * 5 + seed), r * 0.66)) for k in range(n + 1)]
    me.add(tube(shell, rad, 14, col, CLEAR, 0.66, 0.35))
    seam = [p + Vector((0, -r * 0.6 + 0.008 * math.sin(k * 0.8), r * 0.54)) for k, p in enumerate(shell[2:-2])]
    me.add(tube(seam, 0.0045, 4, rgb("#ffffff"), GLOSS, 0.7))
    return me


def cuon_nong():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((0.0, -0.085, 0.0, 6), (-0.01, 0.005, 0.0, -2), (0.012, 0.092, 0.0, 4),
                                       (0.0, 0.01, 0.052, -16))):
        me.add(steamed_roll(0.33, 0.052, i), pos=(x, y, z), rot=(0, 0, rz))
    return _soft(_ground(me), 0.3)


def veg_roll(length=0.34, r=0.056, seed=0):
    """Vegetarian goi cuon: the wrapper full of lettuce, herbs, carrot-free and clearly green."""
    me = Mesh()
    rr = rnd(seed)
    n = 16
    core = [Vector((-length * 0.43 + length * 0.86 * k / n, 0, r)) for k in range(n + 1)]
    me.add(tube(core, r * 0.72, 10, lambda t, a: mix(rgb("#3f9c22"), rgb("#8fd03c"), 0.5 + noise(t * 14, a * 1.5, seed, 2.4)),
                MATTE))
    for i in range(7):  # leaves pressed against the paper
        x = -0.36 * length + 0.72 * length * i / 6
        me.add(leaf(0.085, 0.052, rgb("#2c8a1e") if i % 2 else rgb("#62bc2c"), mat=GLOSS, serr=0.12, curl=0.05, fold=0.0, n=6),
               pos=(x - 0.02, rr.uniform(-0.014, 0.014), r * 1.74), rot=(rr.uniform(-8, 22), 2, rr.uniform(-55, 55)))
    for s in (-1, 1):  # frilly lettuce out of both ends
        for k in range(4):
            me.add(leaf(0.085, 0.06, rgb("#57b22a") if k % 2 else rgb("#96d642"), mat=GLOSS, serr=0.18, curl=0.3, n=7),
                   pos=(s * length * 0.38, (k - 1.5) * 0.022, r * (0.7 + 0.25 * (k % 3))),
                   rot=(k * 24 - 36, -16, (0 if s > 0 else 180) + (k - 1.5) * 18))
    shell_prof = [(0, -length * 0.45, rgb("#f6fbe4", 0.5)), (r * 0.9, -length * 0.42, rgb("#f6fbe4", 0.42)),
                  (r * 1.04, -length * 0.3, rgb("#f6fbe4", 0.2)), (r * 1.04, length * 0.3, rgb("#f6fbe4", 0.2)),
                  (r * 0.9, length * 0.42, rgb("#f6fbe4", 0.42)), (0, length * 0.45, rgb("#f6fbe4", 0.5))]
    me.add(lathe(shell_prof, 14, CLEAR), pos=(0, 0, r), rot=(0, 90, 0))
    seam = catmull([(-length * 0.38, -r * 0.6, r * 1.85), (0, -r * 0.78, r * 1.75), (length * 0.38, -r * 0.6, r * 1.85)], 10)
    me.add(tube(seam, 0.004, 4, rgb("#ffffff", 0.55), CLEAR, 0.6))
    return _ground(me)


def goi_cuon_chay():
    me = Mesh()
    me.add(veg_roll(0.34, 0.056, 1), pos=(0.0, 0.066, 0), rot=(0, 0, 12))
    me.add(veg_roll(0.34, 0.056, 2), pos=(0.012, -0.064, 0), rot=(0, 0, 8))
    return me


def plate_goi_cuon_chay():
    me = D.banana_leaf()
    z = Z + 0.008
    for i, (x, y, rz) in enumerate(((-0.12, -0.015, 98), (-0.008, -0.035, 84), (0.1, -0.08, 56))):
        me.add(veg_roll(0.27, 0.05, i + 3), pos=(x, y, z), rot=(0, 0, rz))
    me.add(peanut_bowl(0.08), pos=(0.12, 0.1, Z))
    return me


# ---------------------------------------------------------------- plate pieces: banh cuon

def pl_cuon():
    me = Mesh()
    me.add(leaf_round(0.175, 0, 4), pos=(-0.035, -0.015, BOTTOM), rot=(0, 0, 20), scale=(1.05, 1.02, 1))
    for i, (x, y, z, rz) in enumerate(((-0.1, 0.012, 0, 100), (-0.033, -0.025, 0, 88), (0.036, -0.045, 0, 74))):
        me.add(steamed_roll(0.26, 0.043, i), pos=(x, y, Z + 0.006), rot=(0, 0, rz))
    return _soft(me, 0.28)


def pl_cha():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((0.1, -0.11, 0.0, 10), (0.153, -0.062, 0.014, 50), (0.168, 0.004, 0.028, 90))):
        me.add(M.cha_slice(0.058, 0.022, i), pos=(x, y, Z + 0.008 + z), rot=(10, -18, rz))
    return me


def pl_cham():
    return Mesh().add(cham_bowl(0.082), pos=(0.1, 0.11, Z))


def pl_shallot():
    me = Mesh()
    cols = [rgb("#c9720c"), rgb("#e89a1c"), rgb("#8f4706")]
    r = rnd(41)
    for i in range(46):
        x = r.uniform(-0.125, 0.065)
        y = r.uniform(-0.07, 0.04) - (x + 0.03) * 0.3
        me.add(crumb(r.uniform(0.01, 0.017), cols[i % 3], 1.6), pos=(x, y, Z + 0.069 + r.uniform(0, 0.006)),
               rot=(r.uniform(-25, 25), r.uniform(-25, 25), r.uniform(0, 180)))
    return me


# ---------------------------------------------------------------- plate pieces: nem lui

def pl_nem():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((0.005, -0.135, 0, 16), (-0.005, -0.052, 0.0, 20), (-0.012, 0.035, 0.0, 24))):
        me.add(skewer("cooked", i, 0.41), pos=(x, y, Z - 0.004 + z), rot=(0, 0, rz))
    return me


def paper_sheet(r, seed):
    a, b = rgb("#fbeab8"), rgb("#dcb468")
    return lathe([(0, 0, a), (r * 0.33, 0.001, a), (r * 0.66, 0.002, a), (r * 0.94, 0.003, a), (r, 0.006, b),
                  (r * 0.92, 0.008, a), (r * 0.66, 0.008, a), (r * 0.33, 0.008, a), (0, 0.008, a)], 26, MATTE,
                 lambda p, c: mix(c, b, max(0.0, math.sin((p[0] + p[1]) * 190) * math.sin((p[0] - p[1]) * 190)) * 1.3),
                 0.03, seed)


def pl_paper():
    me = Mesh()
    for i in range(4):
        me.add(paper_sheet(0.108, i), pos=(-0.1 + i * 0.008, 0.092 - i * 0.006, Z + i * 0.012), rot=(0, 0, i * 25))
    return _soft(me, 0.3)


def lettuce(seed, size=1.0):
    me = Mesh()
    r = rnd(seed)
    for i in range(3):
        me.add(leaf(0.12 * size, 0.1 * size, rgb("#7cc62e") if i % 2 else rgb("#4da526"), mat=GLOSS, serr=0.16,
                    curl=0.3, fold=0.45, n=8),
               pos=(0, 0, 0.006 * i), rot=(r.uniform(-12, 12), r.uniform(-14, 0), i * 70 - 70 + r.uniform(-10, 10)))
    return me


def pl_rau_nem():
    me = Mesh()
    me.add(lettuce(2, 1.05), pos=(-0.11, 0.0, Z), rot=(0, 0, 155))
    me.add(lettuce(5, 0.95), pos=(-0.035, 0.085, Z + 0.02), rot=(0, 0, 100))
    for i, (col, x, y, a) in enumerate(((M.BASIL, -0.1, 0.02, 160), (M.MINT, -0.06, 0.07, 115), (M.CORI, -0.11, -0.01, 195))):
        me.add(M.sprig(0.05, col, i + 21, 0.065, 4), pos=(x, y, Z + 0.035), rot=(0, -12, a))
    return me


def pl_peanut():
    return Mesh().add(peanut_bowl(0.086), pos=(0.085, 0.11, Z))


# ---------------------------------------------------------------- plate pieces: com ga

def pl_rice_yellow():
    me = Mesh()
    me.add(leaf_round(0.19, 0, 6), pos=(0, 0.005, BOTTOM), rot=(0, 0, -12))
    me.add(rice_dome(RICE_YELLOW, 0.158, 0.09, 260, 0.019, 3), pos=(-0.015, 0.015, Z + 0.004))
    return me


def pl_ga():
    """Around z = 0 = plate: the raised slices lie over the rice."""
    me = _soft(Mesh(), 0.22)
    me.add(sliced_chicken(), pos=(-0.012, 0.0, Z + 0.076), rot=(10, 0, 0), scale=1.08)
    return me


def pl_cuke_ga():
    me = Mesh()
    for i in range(4):
        me.add(M.cuke_slice(0.052, 0.015, 12), pos=(0.078 + i * 0.03, -0.14 + i * 0.033, Z + 0.016 + i * 0.002),
               rot=(16, -26, 40 + i * 6))
    return me


def pl_rau_ga():
    me = Mesh()
    for i, (col, x, y, a, z) in enumerate(((M.MINT, -0.1, -0.07, 205, 0.02), (M.BASIL, -0.11, -0.06, 250, 0.03),
                                           (M.CORI, -0.09, -0.08, 165, 0.026), (M.MINT, -0.095, -0.07, 225, 0.05))):
        me.add(M.sprig(0.05, col, i + 31, 0.075, 3), pos=(x, y, Z + z), rot=(0, -14, a))
    return me


def pl_onion():
    me = Mesh()
    ring_col, inner = rgb("#a8309c"), rgb("#f6e4f4")
    for i, (x, y, z, rr) in enumerate(((0.035, 0.03, 0.152, 0.036), (-0.06, 0.005, 0.146, 0.03), (0.075, -0.02, 0.128, 0.028),
                                       (-0.01, 0.055, 0.156, 0.027))):
        ring = [Vector((math.cos(TAU * k / 12) * rr, math.sin(TAU * k / 12) * rr * 0.8, 0)) for k in range(13)]
        me.add(tube(ring, 0.0062, 4, ring_col if i % 3 != 2 else inner, GLOSS, 1.0, 0.1), pos=(x, y, Z + z), rot=(12, i * 9 - 12, i * 40))
    r = rnd(43)
    for i in range(16):
        me.add(crumb(0.012, rgb("#3f9a2a") if i % 2 else rgb("#d8850e"), 1.6),
               pos=(r.uniform(-0.1, 0.09), r.uniform(-0.025, 0.06), Z + 0.142 + r.uniform(0, 0.01)), rot=(0, 0, r.uniform(0, 180)))
    return me


# ---------------------------------------------------------------- plate pieces: banh xeo

XEO_AT = (0.012, 0.025, Z)


def pl_xeo():
    return Mesh().add(crepe("cooked", 0.092, 0.198, 0.2), pos=XEO_AT, rot=(0, 0, -6))


def pl_xeo_tom():
    """Shrimp spilling from the mouth of the crepe."""
    me = Mesh()
    for i, (x, y, z, rz, tilt) in enumerate(((-0.11, -0.08, 0.022, 100, 16), (0.005, -0.12, 0.028, 70, 22),
                                             (0.115, -0.077, 0.022, 130, 16))):
        me.add(M.shrimp(rgb("#ff6a28"), rgb("#e02a0a"), rgb("#ffb48c"), rgb("#d41c08"), GLOSS, i), pos=(x, y, Z + z),
               rot=(tilt, 0, rz), scale=0.74)
    return me


def sprout(seed, length=0.075):
    r = rnd(seed)
    bend = r.uniform(-0.022, 0.022)
    pts = catmull([(-length / 2, 0, 0), (0, bend, 0.004), (length / 2, -bend * 0.3, 0)], 6)
    me = tube(pts, 0.0066, 5, rgb("#ffffee"), GLOSS)
    me.add(blob(0.011, 0.008, 0.007, nu=7, nv=5, color=rgb("#f2d21c"), mat=GLOSS), pos=tuple(pts[-1]))
    return me


def pl_xeo_gia():
    me = _soft(Mesh(), 0.12)
    r = rnd(51)
    for i in range(30):
        x = r.uniform(-0.14, 0.14)
        y = -0.052 - 0.045 * (1 - (x / 0.15) ** 2) + r.uniform(-0.022, 0.02)
        me.add(sprout(i), pos=(x, y, Z + 0.016 + r.uniform(0, 0.022)), rot=(0, r.uniform(-20, 10), -90 + r.uniform(-55, 55)))
    return me


def pl_rau_xeo():
    me = Mesh()
    me.add(lettuce(8, 0.9), pos=(-0.1, 0.11, Z), rot=(0, 0, 150))
    me.add(lettuce(9, 0.85), pos=(0.105, 0.11, Z), rot=(0, 0, 35))
    for i, (col, x, y, a) in enumerate(((M.MINT, -0.12, 0.11, 150), (M.BASIL, -0.05, 0.13, 95), (M.CORI, 0.11, 0.12, 40),
                                        (M.MINT, 0.05, 0.135, 70))):
        me.add(M.sprig(0.045, col, i + 41, 0.066, 3), pos=(x, y, Z + 0.035), rot=(0, -14, a))
    return me


# ---------------------------------------------------------------- plate pieces: com tam

def pl_rice_white():
    me = Mesh().add(rice_dome(RICE_WHITE, 0.118, 0.11, 210, 0.017, 5), pos=(-0.062, 0.058, Z))
    return _soft(me, 0.34)


def pl_suon():
    return Mesh().add(suon("cooked", 0.042), pos=(0.035, -0.078, Z + 0.008), rot=(5, 0, 10), scale=(1.0, 0.96, 1.04))


def fried_egg():
    white, edge = rgb("#fffdf4"), rgb("#f0b04a")
    me = slab(oval(0.105, 0.094, 30, 0.13, 6), 0.018, [(0.0, white), (0.55, white), (0.74, white), (0.86, edge), (0.93, edge)], GLOSS)
    yolk = blob(0.047, 0.047, 0.034, nu=18, nv=10, color=lambda x, y, z: mix(rgb("#ff8a00"), rgb("#ffc414"), max(0, z)),
                mat=GLOSS)
    for v in yolk.v:
        v.z = max(v.z, -0.004)
    me.add(yolk, pos=(0.004, -0.004, 0.018))
    me.add(decal(0.009, rgb("#fff4c0")), pos=(-0.008, -0.016, 0.043))
    return me


def pl_egg():
    return Mesh().add(fried_egg(), pos=(0.092, 0.092, Z + 0.016), rot=(10, 4, 0))


def pl_cuke_tam():
    me = Mesh()
    for i in range(4):
        me.add(M.cuke_slice(0.05, 0.014, 12), pos=(-0.168 + i * 0.012, -0.02 - i * 0.04, Z + 0.014 + i * 0.002),
               rot=(8, -28, -60 + i * 8))
    return me


def pl_tam_garnish():
    """Scallion oil on the rice, pickled carrot and daikon."""
    me = Mesh()
    greens = [rgb("#2f8f22"), rgb("#58b230"), rgb("#8ccc45")]
    r = rnd(61)
    for i in range(30):
        a, d = r.random() * TAU, math.sqrt(r.random()) * 0.062
        me.add(crumb(r.uniform(0.01, 0.017), greens[i % 3]),
               pos=(-0.062 + math.cos(a) * d, 0.055 + math.sin(a) * d, Z + 0.12 - d * d * 7.5),
               rot=(math.sin(a) * -d * 500, math.cos(a) * d * 500, r.uniform(0, 180)))
    for i in range(14):
        a = r.uniform(-0.9, 0.9)
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.032
        p = Vector((0.142 + r.uniform(-0.025, 0.02), -0.018 + r.uniform(-0.025, 0.03), Z + 0.05 + r.uniform(0, 0.02)))
        me.add(tube([p - d, p + Vector((0, 0, 0.012)), p + d], 0.0062, 5, rgb("#ff7a0a") if i % 3 else rgb("#fff4d4"), GLOSS))
    return me


# ---------------------------------------------------------------- rolling mat

def roll_sheet():
    return _soft(Mesh().add(sheet(0.17, 0.15, 0.033, ("#f6f5ee", "#ffffff"), 0.92, seed=4, fold=False)), 0.2)


def roll_thit():
    me = Mesh()
    r = rnd(71)
    cols = [rgb(h) for h in ("#a85a1e", "#c57a2c", "#8a4414", "#d8913c")]
    for i in range(46):
        x = -0.12 + 0.24 * (i + 0.5) / 46
        s = r.uniform(0.018, 0.027)
        dark = i % 6 == 3
        me.add(blob(s, s * 0.8, s * 0.6, nu=8, nv=5, color=rgb("#33190f") if dark else cols[i % 4], mat=GLOSS,
                    bump=0.3, bf=60, seed=i),
               pos=(x, r.uniform(-0.035, 0.03), 0.052 + r.uniform(0, 0.012)), rot=(0, 0, r.uniform(0, 180)))
    return me


def _items():
    out = {}
    for state in ("raw", "cooked", "burnt"):
        for name, fn in (("suon", suon), ("bot_gao", bot_gao), ("thit_bam", thit_bam), ("nem_lui", nem_lui),
                         ("ga", ga_whole), ("bot_xeo", bot_xeo)):
            out["%s_whole_%s" % (name, state)] = lambda fn=fn, state=state: fn(state)
        # a chopped chicken can be boiled too long, so it needs all three
        out["ga_chopped_" + state] = lambda state=state: ga_chopped(state)
    return out


PIECES = dict(_items(), **{
    "com_tam": lambda: com(RICE_WHITE), "com_nghe": lambda: com(RICE_YELLOW), "tuong_dau": tuong_dau,
    "cuon_nong": cuon_nong, "goi_cuon_chay": goi_cuon_chay, "plate_goi_cuon_chay": plate_goi_cuon_chay,
    "pl_cuon": pl_cuon, "pl_cha": pl_cha, "pl_cham": pl_cham, "pl_shallot": pl_shallot,
    "pl_nem": pl_nem, "pl_paper": pl_paper, "pl_rau_nem": pl_rau_nem, "pl_peanut": pl_peanut,
    "pl_rice_yellow": pl_rice_yellow, "pl_ga": pl_ga, "pl_cuke_ga": pl_cuke_ga, "pl_rau_ga": pl_rau_ga,
    "pl_onion": pl_onion,
    "pl_xeo": pl_xeo, "pl_xeo_tom": pl_xeo_tom, "pl_xeo_gia": pl_xeo_gia, "pl_rau_xeo": pl_rau_xeo,
    "pl_rice_white": pl_rice_white, "pl_suon": pl_suon, "pl_egg": pl_egg, "pl_cuke_tam": pl_cuke_tam,
    "pl_tam_garnish": pl_tam_garnish,
    "roll_sheet": roll_sheet, "roll_thit": roll_thit,
})
