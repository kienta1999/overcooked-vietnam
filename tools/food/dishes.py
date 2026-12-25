"""Vessels and the pieces that get layered into them. All pieces share the vessel's origin unless noted."""
import math

from mathutils import Vector

import models as M
from geo import (CLEAR, GLOSS, MATTE, Mesh, blob, catmull, decal, grid, lathe, leaf, mix, noise, oval, rgb, rnd,
                 shade, slab, tube)

TAU = math.tau
WHITE, WHITE_D = rgb("#f2f0e9"), rgb("#d6d2c6")
BLUE, BLUE_L = rgb("#1f56b0"), rgb("#4f8ad8")

# inner wall of the bowl (z, r), used to keep fillings inside
BOWL_IN = [(0.04, 0.02), (0.046, 0.11), (0.07, 0.165), (0.12, 0.205), (0.185, 0.228), (0.3, 0.232)]


def bowl_r(z):
    if z <= BOWL_IN[0][0]:
        return BOWL_IN[0][1]
    for (z0, r0), (z1, r1) in zip(BOWL_IN, BOWL_IN[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return BOWL_IN[-1][1]


def fit_bowl(me, base, margin=0.008):
    """Pull vertices inside the bowl wall; base = height the piece is placed at."""
    for v in me.v:
        lim = bowl_r(v.z + base) - margin
        d = math.hypot(v.x, v.y)
        if d > lim:
            k = lim / d
            v.x *= k
            v.y *= k
    return me


# ---------------------------------------------------------------- bowl

def bowl(dirty=False):
    foot = rgb("#cfc7b4")
    W = WHITE if not dirty else rgb("#ebe5d4")
    prof = [(0, 0.012, foot), (0.1, 0.012, foot), (0.112, 0.0, foot), (0.13, 0.0, foot), (0.136, 0.022, W),
            (0.15, 0.033, W), (0.19, 0.06, W), (0.2015, 0.0715, W), (0.202, 0.072, BLUE), (0.208, 0.08, BLUE),
            (0.2085, 0.0805, W), (0.226, 0.108, W), (0.2325, 0.122, W), (0.241, 0.147, W), (0.2455, 0.166, W),
            (0.2465, 0.169, BLUE), (0.2495, 0.188, BLUE), (0.25, 0.1885, W), (0.2525, 0.199, W), (0.249, 0.2065, W),
            (0.243, 0.209, BLUE_L), (0.237, 0.2075, BLUE_L), (0.2325, 0.202, W), (0.228, 0.186, W),
            (0.2225, 0.17, W), (0.222, 0.168, BLUE_L), (0.2195, 0.162, BLUE_L), (0.219, 0.16, W), (0.205, 0.12, W),
            (0.188, 0.095, W), (0.165, 0.07, W), (0.132, 0.053, W), (0.1, 0.045, W), (0, 0.04, W)]
    me = lathe(prof, 34, GLOSS)
    # painted blossom motif: flat petals hugging the outer wall
    for k in range(8):
        a = TAU * k / 8 + 0.2
        for p in range(5):
            pa = TAU * p / 5
            u, w = math.cos(pa) * 0.016, math.sin(pa) * 0.016
            z = 0.119 + w
            rad = _outer_r(z) + 0.0008
            me.add(_wall_dot(0.011, BLUE), pos=(math.cos(a + u / rad) * rad, math.sin(a + u / rad) * rad, z),
                   rot=(0, 72, math.degrees(a + u / rad)))
        for d, z, s in ((0.19, 0.103, 0.0085), (-0.19, 0.136, 0.0085)):
            rad = _outer_r(z) + 0.0008
            me.add(_wall_dot(s, BLUE_L), pos=(math.cos(a + d) * rad, math.sin(a + d) * rad, z), rot=(0, 72, math.degrees(a + d)))
    if dirty:
        _bowl_grime(me)
    return me


def _wall_dot(r, col):
    return lathe([(r, 0, col), (0, 0.0022, col)], 6, GLOSS)


def _outer_r(z):
    pts = [(0.072, 0.202), (0.108, 0.226), (0.122, 0.2325), (0.147, 0.241), (0.166, 0.2455)]
    for (z0, r0), (z1, r1) in zip(pts, pts[1:]):
        if z <= z1:
            return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return pts[-1][1]


def _bowl_grime(me):
    soup, soup2, scum = rgb("#b5762a"), rgb("#8a5418"), rgb("#d99a3c")
    puddle = M.broth_disc(0.142, soup, soup2, 8)
    for v in puddle.v:
        d = math.hypot(v.x, v.y)
        if d > 0.1:
            k = 1 + 0.12 * noise(v.x, v.y, 0, 30)
            v.x *= k
            v.y *= k
    me.add(fit_bowl(puddle, 0.06, 0.002), pos=(0, 0, 0.06))
    r = rnd(5)
    # tide mark and splashes on the inner wall
    for i in range(70):
        a = r.random() * TAU
        z = 0.148 + 0.008 * math.sin(a * 3) if i < 44 else r.uniform(0.08, 0.19)
        if i < 44:
            a = TAU * i / 44
        rad = bowl_r(z) - 0.002
        me.add(_wall_dot(r.uniform(0.008, 0.017), scum if i % 3 else soup),
               pos=(math.cos(a) * rad, math.sin(a) * rad, z), rot=(0, -62, math.degrees(a)))
    for i in range(3):
        path = M.ring_path(r.uniform(-.04, .04), r.uniform(-.04, .04), 0.074 + i * 0.006, 0.05 + 0.02 * i,
                           r.random() * 6, 2.4, 14, 0.004)
        me.add(tube(path, 0.011, 6, rgb("#e9ddb4"), GLOSS, 0.35))
    me.add(M.scallion_scatter(7, 0.12, 0.006, 4, 0.8), pos=(0.0, 0.0, 0.066))
    me.add(M.lemongrass(0.11), pos=(0.02, -0.06, 0.08), rot=(0, 0, -30))
    # a greasy drip over the rim
    drip = [Vector((0.02, -0.228, 0.196)), Vector((0.022, -0.247, 0.211)), Vector((0.024, -0.257, 0.19)),
            Vector((0.024, -0.25, 0.155))]
    me.add(tube(catmull(drip, 10), 0.01, 7, scum, GLOSS, 0.6))


# ---------------------------------------------------------------- bowl fillings

def broth(kind):
    if kind == "pho":
        me = M.broth_disc(0.222, rgb("#e29a2a"), rgb("#a85c0c"), 5, 1, 30)
        me.add(M.oil_drops(0.19, 10, rgb("#ffd75e"), 12, 0.014), pos=(0, 0, 0.004))
    else:
        me = M.broth_disc(0.222, rgb("#e93e12"), rgb("#951206"), 5, 5, 30)
        me.add(M.oil_drops(0.19, 11, rgb("#ff9410"), 13, 0.019), pos=(0, 0, 0.0042))
    return fit_bowl(me, 0.15, 0.0005).add(Mesh())


def fill_broth(kind):
    return Mesh().add(broth(kind), pos=(0, 0, 0.15))


NOODLE_PHO = [rgb("#fffef6"), rgb("#ffedbd"), rgb("#ffffff")]
NOODLE_BUN = [rgb("#ffffff"), rgb("#e9e6d8"), rgb("#fffdf0")]


def fill_noodle(kind):
    """Sits on the bowl floor and crests just above the broth line."""
    if kind == "pho":
        me = M.nest(0.19, 6, 0.024, 0.18, 4, NOODLE_PHO, GLOSS, 31, 0.07, 12)
        me.add(M.nest(0.175, 9, 0.022, 0.22, 4, NOODLE_PHO, GLOSS, 32, 0.03, 12), pos=(-0.005, 0.012, 0.09))
    else:
        me = M.nest(0.19, 8, 0.0105, 0.95, 3, NOODLE_BUN, GLOSS, 37, 0.07, 11)
        me.add(M.nest(0.175, 14, 0.011, 0.95, 3, NOODLE_BUN, GLOSS, 38, 0.028, 11), pos=(-0.005, 0.012, 0.09))
    for v in me.v:
        v.y *= 1.08
    fit_bowl(me, 0.058)
    return Mesh().add(me, pos=(0, 0, 0.058))


# Toppings below are built around z = 0 = broth surface.

def fill_beef(cooked):
    me = Mesh()
    cols = M.TAI if cooked else M.RED
    for i, (x, y, rz) in enumerate(((-0.14, -0.005, 112), (-0.1, -0.07, 78), (-0.035, -0.11, 45), (0.04, -0.12, 14))):
        me.add(M.beef_slice(*cols, seed=i + 2, a=0.072, b=0.052, n=12), pos=(x, y, 0.02 + i * 0.007),
               rot=(7, -12, rz))
    return fit_bowl(me, 0.15, 0.012)


def fill_hanh():
    me = M.scallion_scatter(16, 0.074, 0.035, 17, 0.88)
    out = Mesh().add(me, pos=(0.07, 0.07, 0.022))
    out.add(M.scallion_scatter(5, 0.16, 0.0, 19, 0.7), pos=(0, 0, 0.02))
    return fit_bowl(out, 0.15, 0.012)


def fill_hock():
    me = Mesh()
    piece = M.hock_round(rgb("#c8721f"), rgb("#9a4a10"), rgb("#ffdca2"), rgb("#b86b48"), rgb("#8f452c"),
                         rgb("#f3e2bd"), rgb("#a9683f"), 0.058, GLOSS, 2, 0.105, 24)
    me.add(piece, pos=(-0.082, -0.045, 0.0), rot=(14, -8, 25))
    return fit_bowl(me, 0.15, 0.012)


def fill_cha():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((0.135, -0.045, 0.012, 0), (0.105, 0.04, 0.028, 30), (0.045, 0.1, 0.022, 70))):
        me.add(M.cha_slice(0.062, 0.022, i), pos=(x, y, z), rot=(14, -24, rz))
    return fit_bowl(me, 0.15, 0.012)


def lime_wedge():
    """Quarter of a lime lying on its rind, cut face up."""
    me = Mesh()
    rind, rind2, flesh, pith = rgb("#56a51c"), rgb("#2f7d10"), rgb("#d3ee6a"), rgb("#f4fbd6")
    L, R = 0.062, 0.042
    n, m = 12, 8
    rows = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        w = R * max(0.05, 1 - t * t) ** 0.55
        row = []
        for j in range(m + 1):
            a = math.pi * j / m
            row.append(me.vert((t * L, -math.cos(a) * w, R - math.sin(a) * w), mix(rind2, rind, math.sin(a))))
        rows.append(row)
    grid(me, rows, GLOSS, close=False)
    face = []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        w = R * max(0.05, 1 - t * t) ** 0.55
        row = []
        for j, (k, col) in enumerate(((-1, rind), (-0.86, pith), (-0.74, flesh), (-0.1, flesh), (0.0, pith), (0.1, flesh),
                                      (0.74, flesh), (0.86, pith), (1, rind))):
            c = col
            if col == flesh and (i % 3 == 0):
                c = pith
            if i in (0, n):
                c = rind
            row.append(me.vert((t * L, k * w, R + 0.004 * (1 - k * k)), c))
        face.append(row)
    for a, b in zip(face, face[1:]):
        for j in range(len(a) - 1):
            me.face([a[j], b[j], b[j + 1], a[j + 1]], GLOSS)
    return me


def herb_tuft(seed=0, size=1.0):
    me = Mesh()
    r = rnd(seed)
    for i in range(4):
        a = i * 90 + r.uniform(-20, 20)
        me.add(leaf(0.07 * r.uniform(.8, 1.15), 0.045, M.BASIL if i % 3 else M.MINT, mat=GLOSS, curl=0.45, serr=0.07, n=7),
               pos=(0, 0, 0.004 * i), rot=(r.uniform(-15, 15), r.uniform(-25, 0), a))
    for k in range(2):
        me.add(leaf(0.035, 0.026, M.CORI, mat=GLOSS, curl=0.5, n=6), pos=(0, 0, 0.03), rot=(0, -20, k * 120))
    return Mesh().add(me, scale=size)


def garnish(kind):
    me = Mesh()
    if kind == "pho":
        me.add(herb_tuft(1, 1.05), pos=(-0.11, 0.095, 0.022), rot=(0, 0, 40))
        me.add(lime_wedge(), pos=(0.13, -0.085, 0.01), rot=(-22, 0, 48))
        for x, y in ((0.03, -0.02), (-0.015, 0.045), (0.085, 0.005)):
            me.add(M.chili_slice(0.022), pos=(x, y, 0.052), rot=(x * 200, 10, 0))
    else:
        me.add(herb_tuft(4, 1.0), pos=(-0.095, 0.11, 0.022), rot=(0, 0, 20))
        me.add(lime_wedge(), pos=(0.085, -0.13, 0.012), rot=(-22, 0, 33))
        me.add(M.lemongrass(0.17), pos=(0.02, 0.01, 0.055), rot=(0, -6, -35))
        for x, y in ((0.02, 0.055), (-0.09, -0.04)):
            me.add(M.chili_slice(0.027), pos=(x, y, 0.066 if x < -0.05 else 0.045), rot=(8, x * 100, 0))
        for i, (x, y) in enumerate(((0.03, -0.035), (-0.03, 0.02))):
            ring = [Vector((math.cos(TAU * k / 12) * 0.028, math.sin(TAU * k / 12) * 0.028, 0)) for k in range(13)]
            me.add(tube(ring, 0.0055, 4, rgb("#d9a3d8"), GLOSS, 1.0, 0.1), pos=(x, y, 0.048 + i * 0.006), rot=(10, -8, 0))
    return fit_bowl(me, 0.15, 0.01)


# ---------------------------------------------------------------- plate

def plate_r(dirty):
    W = WHITE if not dirty else rgb("#e9e3d2")
    foot = rgb("#cfc7b4")
    return [(0, 0.012, foot), (0.165, 0.012, foot), (0.175, 0.0, foot), (0.2, 0.0, foot), (0.212, 0.01, W),
            (0.262, 0.028, W), (0.274, 0.036, W), (0.276, 0.043, BLUE_L), (0.27, 0.048, BLUE_L), (0.262, 0.047, W),
            (0.25, 0.044, W), (0.2465, 0.043, BLUE), (0.232, 0.037, BLUE), (0.2285, 0.036, W), (0.221, 0.033, W),
            (0.2195, 0.0325, BLUE_L), (0.2165, 0.0315, BLUE_L), (0.215, 0.031, W), (0.19, 0.0245, W), (0.1, 0.023, W),
            (0, 0.023, W)]


PLATE_Z = 0.024


def smear(a, b, col, col2, seed, h=0.004):
    pts = oval(a, b, 24, 0.35, seed)
    return slab(pts, h, [(0.0, col2), (0.5, col), (0.93, col2)], GLOSS)


def plate(dirty=False):
    me = lathe(plate_r(dirty), 36, GLOSS)
    for i in range(24):
        a = TAU * i / 24
        me.add(lathe([(0.0065, 0, BLUE), (0, 0.0025, BLUE)], 6, GLOSS),
               pos=(math.cos(a) * 0.2395, math.sin(a) * 0.2395, 0.0398), rot=(0, -18, math.degrees(a)))
    if dirty:
        me.add(smear(0.11, 0.06, rgb("#a8571c"), rgb("#c98532"), 3), pos=(-0.04, -0.035, PLATE_Z), rot=(0, 0, 24))
        me.add(smear(0.06, 0.028, rgb("#7a2c14"), rgb("#b04a22"), 8), pos=(0.085, 0.05, PLATE_Z), rot=(0, 0, -35))
        me.add(smear(0.042, 0.032, rgb("#c9a15a"), rgb("#e0c386"), 11), pos=(0.06, -0.1, PLATE_Z))
        r = rnd(9)
        for i in range(34):
            a, d = r.random() * TAU, math.sqrt(r.random()) * 0.19
            s = r.uniform(0.004, 0.012)
            col = (rgb("#d8952f"), rgb("#eecb78"), rgb("#4c8c28"), rgb("#8d4a1c"))[i % 4]
            me.add(blob(s, s * 0.8, s * 0.55, nu=8, nv=5, color=col),
                   pos=(math.cos(a) * d, math.sin(a) * d, PLATE_Z + s * 0.4), rot=(0, 0, r.random() * 180))
        me.add(leaf(0.09, 0.045, rgb("#58912c"), mat=MATTE, curl=0.2), pos=(0.04, 0.05, PLATE_Z + 0.004), rot=(18, 0, 130))
        stick = rgb("#b8772f")
        for k, dy in enumerate((0.0, 0.035)):
            me.add(tube([Vector((-0.2, 0.11 + dy, 0.052)), Vector((0.19, -0.01 + dy * 0.3, 0.052 + k * 0.004))],
                        lambda t: 0.01 - 0.004 * t, 8, stick, GLOSS, 1.0, 0.5))
    return me


# ---------------------------------------------------------------- banh mi

BM_CUT = 0.052  # cut face height above the plate


def bm_half(top=False):
    crust, dark, crumb, crumb2 = rgb("#eea23a"), rgb("#b45a12"), rgb("#fff0bc"), rgb("#f2d488")
    me = Mesh().add(M.loaf(crust, dark, crust, GLOSS, 1.08, 34, 12))
    for i, v in enumerate(me.v):
        if top:
            v.z = max(v.z, 0.062) - 0.062
        else:
            if v.z > BM_CUT:
                edge = (v.x / 0.225) ** 2 + (v.y / 0.09) ** 2
                v.z = BM_CUT + 0.003 * noise(v.x, v.y, 0, 90)
                me.c[i] = mix(crumb, crumb2, 0.5 + noise(v.x, v.y, 1, 70)) if edge < 0.78 else crust
    if top:
        n = len(me.v)
        for f, m in zip(list(me.f), list(me.m)):
            pass
        for i, v in enumerate(me.v):
            if v.z < 1e-6:
                edge = (v.x / 0.225) ** 2 + (v.y / 0.09) ** 2
                me.c[i] = mix(crumb, crumb2, 0.5 + noise(v.x, v.y, 2, 70)) if edge < 0.7 else crust
    return me


def bm_bread():
    me = Mesh()
    me.add(bm_half(False), pos=(0, -0.045, PLATE_Z), scale=(1.03, 1.12, 1))
    me.add(bm_half(True), pos=(0, 0.11, PLATE_Z + 0.098), rot=(-112, 0, 0), scale=(1.03, 1.0, 1))
    return me


# fillings: built around z = 0 = cut face, centred on the bottom half

def bm_pate():
    me = Mesh()
    a, b = rgb("#c08066"), rgb("#94503f")
    body = blob(0.17, 0.062, 0.017, 0.8, 0.9, 36, 8, lambda x, y, z: mix(a, b, 0.5 + noise(x, y, z, 7)), GLOSS, 0.13, 55)
    me.add(body, pos=(0, -0.045, 0.004))
    return me


def bm_cha():
    me = Mesh()
    for i in range(4):
        me.add(M.cha_slice(0.058, 0.016, i, 11), pos=(-0.125 + i * 0.083, -0.025 + 0.008 * (i % 2), 0.028), rot=(14, -16, i * 30))
    return me


def bm_cuke():
    me = Mesh()
    for i in range(4):
        me.add(M.cuke_slice(0.048, 0.013, 12), pos=(-0.12 + i * 0.08, -0.098, 0.024), rot=(30, -18, i * 25))
    return me


def bm_rau():
    me = Mesh()
    for i, (x, col, ang) in enumerate(((-0.15, M.CORI, 165), (-0.06, M.BASIL, 100), (0.04, M.MINT, 70),
                                       (0.15, M.CORI, 20))):
        me.add(M.sprig(0.04, col, i + 3, 0.055, 2, 3), pos=(x, -0.035, 0.04), rot=(12, 2, ang), scale=(1, 1, 0.55))
    return me


def bm_garnish():
    """Pickled carrot and daikon, chilli."""
    me = Mesh()
    r = rnd(21)
    for i in range(16):
        x = -0.17 + 0.34 * i / 15 + r.uniform(-.012, .012)
        y = -0.062 + r.uniform(-.022, .022)
        a = r.uniform(-.6, .6)
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.038
        p = Vector((x, y, 0.05 + r.uniform(0, .016)))
        me.add(tube([p - d, p + Vector((0, 0, 0.012)), p + d], 0.0065, 5,
                    rgb("#ff8a14") if i % 3 else rgb("#fff6dc"), GLOSS))
    for x in (-0.07, 0.09):
        me.add(M.chili_slice(0.021), pos=(x, -0.075, 0.07), rot=(25, x * 60, 0))
    return me


# ---------------------------------------------------------------- goi cuon plate

def banana_leaf():
    me = Mesh()
    g1, g2 = rgb("#2e7d22"), rgb("#4f9c2e")

    def col(p, c, s):
        stripe = 0.5 + 0.5 * math.sin((p[0] + abs(p[1]) * 0.6) * 190)
        if abs(p[1]) < 0.006:
            return rgb("#a9cf62")
        return mix(g1, g2, stripe * 0.8)

    pts = [(x, y * (1 - 0.25 * (abs(x) / 0.235) ** 3)) for x, y in oval(0.235, 0.17, 30, 0.05, 2)]
    me.add(slab(pts, 0.008, [(s / 6, g1) for s in range(6)], MATTE, col), pos=(0, 0, PLATE_Z), rot=(0, 0, 14))
    return me


def sauce_cup():
    me = lathe([(0, 0, WHITE_D), (0.05, 0, WHITE_D), (0.072, 0.03, WHITE), (0.08, 0.062, BLUE), (0.077, 0.07, BLUE),
                (0.07, 0.066, WHITE), (0.064, 0.045, WHITE), (0, 0.045, WHITE)], 32, GLOSS)
    me.add(M.broth_disc(0.0695, rgb("#c5792a"), rgb("#8d4a14"), 8, 3), pos=(0, 0, 0.058))
    r = rnd(4)
    for i in range(9):
        a, d = r.random() * TAU, math.sqrt(r.random()) * 0.04
        me.add(blob(0.008, 0.007, 0.006, nu=8, nv=5, color=rgb("#f2c77a")), pos=(math.cos(a) * d, math.sin(a) * d, 0.065))
    me.add(M.chili_slice(0.02), pos=(0.012, -0.01, 0.063))
    return me


def plate_goi_cuon():
    me = banana_leaf()
    z = PLATE_Z + 0.008
    me.add(M.roll(0.29, 0.047, 1), pos=(-0.135, -0.01, z), rot=(0, 0, 98))
    me.add(M.roll(0.29, 0.047, 2), pos=(-0.035, -0.03, z), rot=(0, 0, 86))
    me.add(M.roll(0.27, 0.047, 3), pos=(0.078, -0.07, z), rot=(0, 0, 58))
    me.add(sauce_cup(), pos=(0.13, 0.095, PLATE_Z))
    me.add(herb_tuft(9, 0.95), pos=(0.175, -0.03, z), rot=(0, 0, -20))
    return me


# ---------------------------------------------------------------- glass

GLASS_H = 0.42


def glass_in(z):
    return 0.103 + (0.129 - 0.103) * z / GLASS_H


def glass(dirty=False):
    body, rim, base = rgb("#d8f2ff", 0.1), rgb("#f4fdff", 0.85), rgb("#bfe2f2", 0.55)
    if dirty:
        body = rgb("#cdbf9c", 0.26)
    prof = [(0, 0.004, base), (0.11, 0.0, base), (0.118, 0.008, rgb("#e8f8ff", 0.75)), (0.119, 0.03, base),
            (0.121, 0.055, body), (0.13, 0.25, body), (0.139, 0.4, body), (0.142, 0.414, rim), (0.137, 0.422, rim),
            (0.13, 0.414, rim), (0.129, 0.4, body), (0.1105, 0.11, body), (0.105, 0.042, body), (0.09, 0.031, base),
            (0, 0.03, base)]
    me = lathe(prof, 40, CLEAR)
    # two vertical highlights
    for a, w, al in ((-2.15, 0.009, 0.62), (-1.9, 0.0035, 0.5)):
        pts = [Vector((math.cos(a) * (r + 0.001), math.sin(a) * (r + 0.001), z))
               for z, r in ((0.07, 0.1215), (0.2, 0.128), (0.3, 0.133), (0.385, 0.138))]
        me.add(tube(catmull(pts, 10), lambda t: w * math.sin(math.pi * (0.1 + 0.8 * t)), 6, rgb("#ffffff", al), CLEAR))
    if dirty:
        brown, brown2, milk = rgb("#4a250d"), rgb("#7a451c"), rgb("#e6cf9c")
        me.add(liquid(0.031, 0.052, brown, brown2))
        r = rnd(12)
        for i in range(44):
            a = TAU * i / 26 if i < 26 else r.random() * TAU
            z = 0.2 + 0.012 * math.sin(a * 3) if i < 26 else r.uniform(0.06, 0.36)
            rad = glass_in(z) + 0.001
            me.add(_wall_dot(r.uniform(0.008, 0.016), brown2 if i % 4 else milk),
                   pos=(math.cos(a) * rad, math.sin(a) * rad, z), rot=(0, -88, math.degrees(a)))
        for a, z0 in ((-1.2, 0.41), (-2.6, 0.3)):
            pts = [Vector((math.cos(a + k * 0.02) * (glass_in(z0 - k * 0.05) + 0.012),
                           math.sin(a + k * 0.02) * (glass_in(z0 - k * 0.05) + 0.012), z0 - k * 0.05)) for k in range(5)]
            me.add(tube(pts, lambda t: 0.006 + 0.005 * t, 7, brown2, GLOSS, 0.7))
    return me


def liquid(z0, z1, bottom, top, crema=None, blend=None):
    """A column of drink filling the glass between z0 and z1."""
    prof = [(0, z0, bottom)]
    n = 9
    for i in range(n + 1):
        t = i / n
        z = z0 + (z1 - z0) * t
        col = mix(bottom, top, t)
        if blend and t < 0.34:
            col = mix(blend, col, t / 0.34)
        prof.append((glass_in(z) - 0.0045, z, col))
    surf = crema or top
    prof += [(glass_in(z1) * 0.72, z1 + 0.002, surf), (0, z1 + 0.002, surf)]
    return lathe(prof, 36, GLOSS)


MILK, MILK_D = rgb("#fff6d6"), rgb("#ffe7a8")
COFFEE, COFFEE_D, CREMA = rgb("#6a2800"), rgb("#341000"), rgb("#b86c20")


def cup_milk():
    return liquid(0.032, 0.14, MILK_D, MILK)


def cup_coffee():
    return liquid(0.032, 0.255, COFFEE_D, COFFEE, CREMA)


def cup_coffee_over_milk():
    me = liquid(0.144, 0.315, COFFEE_D, COFFEE, CREMA, rgb("#e0a85c"))
    for i, a in enumerate((-2.3, -1.4, -0.7)):
        # milk swirling up into the coffee
        pts = [Vector((math.cos(a + k * 0.22) * (glass_in(0.11 + k * 0.02) - 0.0035),
                       math.sin(a + k * 0.22) * (glass_in(0.11 + k * 0.02) - 0.0035), 0.138 + k * 0.022)) for k in range(4)]
        me.add(tube(catmull(pts, 10), lambda t: 0.012 * (1 - t) + 0.001, 6, rgb("#dcae6c"), GLOSS, 0.5))
    return me


def cup_ice():
    """Cubes floating; origin = liquid surface."""
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((-0.045, -0.025, 0.012, 20), (0.045, -0.02, 0.028, 55), (0.0, 0.052, 0.018, -15),
                                       (0.004, 0.002, 0.075, 33))):
        me.add(M.ice_cube(0.078, i, 0.55), pos=(x, y, z), rot=(12 - i * 7, 8 + i * 5, rz))
    return me


def cup_ice_only():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((-0.042, -0.02, 0.07, 12), (0.046, -0.012, 0.075, 48), (0.0, 0.046, 0.072, -20),
                                       (-0.014, -0.038, 0.145, 65), (0.03, 0.028, 0.155, 30), (-0.04, 0.025, 0.19, 5))):
        me.add(M.ice_cube(0.074, i + 2, 0.66), pos=(x, y, z), rot=(i * 8 - 16, 12 - i * 4, rz))
    return me


def cup_straw():
    red, white = rgb("#e8382c"), rgb("#fff8ee")
    a, b = Vector((-0.04, 0.01, 0.06)), Vector((0.125, 0.04, 0.55))
    pts = [a.lerp(b, k / 28) for k in range(29)]
    return tube(pts, 0.013, 10, lambda t, ang: red if int(t * 12 + ang / TAU * 2) % 2 else white, GLOSS, 1.0, 0.15)


# ---------------------------------------------------------------- rolling mat (vessel "roll")

def roll_mat():
    me = Mesh()
    r = rnd(6)
    for i in range(17):
        y = -0.2 + i * 0.025
        col = shade(rgb("#d9a552"), r.uniform(0.86, 1.1))
        me.add(tube([Vector((-0.225, y, 0.012)), Vector((0.225, y, 0.012))], 0.0125, 8, col, MATTE, 1.0, 0.45))
    for x in (-0.15, 0.15):
        me.add(tube([Vector((x, -0.21, 0.024)), Vector((x, 0.21, 0.024))], 0.006, 6, rgb("#7c4a1c"), MATTE))
    return me


def roll_paper():
    return Mesh().add(M.paper_disc(0.195, 0.03, 0.7, 1))


def roll_bun():
    me = M.nest(0.095, 14, 0.008, 0.95, 4, [rgb("#ffffff")], GLOSS, 41, 0.035, 14)
    return Mesh().add(me, pos=(-0.01, 0.01, 0.03), scale=(1.35, 0.7, 1))


def roll_shrimp():
    me = Mesh()
    for i, x in enumerate((-0.085, 0.0, 0.085)):
        me.add(M.shrimp(*M.SHRIMP_COLS["cooked"], GLOSS, i), pos=(x, -0.055 - 0.012 * (i % 2), 0.035), rot=(0, 0, 115), scale=0.62)
    return me


def roll_rau():
    me = Mesh()
    for i, (x, col, a) in enumerate(((-0.1, M.BASIL, 150), (-0.02, M.MINT, 95), (0.06, M.CORI, 60), (0.11, M.BASIL, 25))):
        me.add(M.sprig(0.05, col, i + 11, 0.055, 4), pos=(x, 0.04, 0.045), rot=(0, -8, a))
    return me


def v_cup():
    return glass(False)


PIECES = {
    "v_bowl": lambda: bowl(False), "v_bowl_dirty": lambda: bowl(True),
    "v_plate": lambda: plate(False), "v_plate_dirty": lambda: plate(True),
    "v_cup": lambda: glass(False), "v_cup_dirty": lambda: glass(True),
    "v_roll": roll_mat,
    "fill_broth_pho": lambda: fill_broth("pho"), "fill_broth_hue": lambda: fill_broth("hue"),
    "fill_noodle_pho": lambda: fill_noodle("pho"), "fill_noodle_bun": lambda: fill_noodle("bun"),
    "fill_beef_raw": lambda: fill_beef(False), "fill_beef_cooked": lambda: fill_beef(True),
    "fill_hanh": fill_hanh, "fill_hock": fill_hock, "fill_cha": fill_cha,
    "fill_garnish_pho": lambda: garnish("pho"), "fill_garnish_hue": lambda: garnish("hue"),
    "bm_bread": bm_bread, "bm_pate": bm_pate, "bm_cha": bm_cha, "bm_cuke": bm_cuke, "bm_rau": bm_rau,
    "bm_garnish": bm_garnish,
    "plate_goi_cuon": plate_goi_cuon,
    "cup_milk": cup_milk, "cup_coffee": cup_coffee, "cup_coffee_over_milk": cup_coffee_over_milk,
    "cup_ice": cup_ice, "cup_ice_only": cup_ice_only, "cup_straw": cup_straw,
    "roll_paper": roll_paper, "roll_bun": roll_bun, "roll_shrimp": roll_shrimp, "roll_rau": roll_rau,
}
