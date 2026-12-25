"""Xuyen Viet, bowls and glasses: bun cha, mi Quang, hu tieu, ca phe trung, che sau rieng and their ingredients."""
import math

from mathutils import Vector

import dishes as D
import models as M
from geo import (CLEAR, GLOSS, MATTE, Mesh, blob, catmull, decal, lathe, leaf, mix, noise, oval, rgb, rnd, shade,
                 slab, tube)

TAU = math.tau


def ground(me):
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


# ---------------------------------------------------------------- pork patties

PATTY = {
    "raw": (rgb("#f08f86"), rgb("#d4605f"), rgb("#ffe6da"), GLOSS),
    "cooked": (rgb("#c0601c"), rgb("#86340a"), rgb("#1e0a02"), GLOSS),
    "burnt": (rgb("#33201a"), rgb("#1a100c"), rgb("#0c0706"), MATTE),
}


def patty(state, r=0.076, seed=0):
    """A chunky round pork patty; grilled ones carry dark bars."""
    a, b, mark, mat = PATTY[state]

    def col(x, y, z):
        c = mix(a, b, 0.5 + noise(x, y, z + seed, 5))
        if state == "raw":
            return mark if noise(x + seed, y, z, 11) > 0.62 else c
        return mix(c, mark, max(0.0, abs(x) + abs(y) - 1.15))

    me = blob(r, r * 0.92, r * 0.42, 0.75, 1.0, 20, 9, col, mat, 0.08, 45, seed)
    if state != "raw":
        for k in (-0.45, 0.0, 0.45):
            half = r * math.sqrt(1 - k * k) * 0.72
            pts = [Vector((k * r, -half, r * 0.33)), Vector((k * r, 0, r * 0.43)), Vector((k * r, half, r * 0.33))]
            me.add(tube(catmull(pts, 6), lambda t: r * 0.13 * (0.55 + 0.45 * math.sin(math.pi * t)), 5, mark, mat, 0.6))
    return ground(me)


def thit_nuong(state):
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((-0.09, 0.05, 0.0, 20), (0.075, 0.07, 0.0, -35), (-0.035, -0.08, 0.0, 70),
                                       (0.11, -0.06, 0.0, 5), (0.005, 0.0, 0.048, 40))):
        me.add(patty(state, 0.082, i), pos=(x, y, z), rot=(0, 0, rz))
    return me


# ---------------------------------------------------------------- eggs

def egg(tone):
    me = blob(0.072, 0.072, 0.098, 1.0, 1.0, 22, 12, lambda x, y, z: mix(tone, shade(tone, 0.86), 0.4 + noise(x, y, z, 4) * 0.6),
              GLOSS)
    for v in me.v:  # narrower at one end
        k = 1 - 0.14 * (v.z / 0.098)
        v.x *= k
        v.y *= k
    return me


def trung_raw():
    me = Mesh()
    me.add(egg(rgb("#eab57c")), pos=(-0.09, 0.02, 0.072), rot=(0, 90, 25))
    me.add(egg(rgb("#f6dcb4")), pos=(0.075, 0.05, 0.072), rot=(0, 90, -40))
    me.add(egg(rgb("#eec08c")), pos=(0.0, -0.085, 0.072), rot=(0, 90, 8))
    return ground(me)


def fried_egg(state):
    """Sunny side up: frilly white with a tall glossy yolk."""
    white, edge, rim, yolk, hi, mat = {
        "cooked": (rgb("#fffdf4"), rgb("#f6ecd0"), rgb("#e89a2c"), rgb("#ff9d0a"), rgb("#ffd23c"), GLOSS),
        "burnt": (rgb("#6b4a2c"), rgb("#3c2616"), rgb("#140c07"), rgb("#8a5210"), rgb("#a8701c"), MATTE),
    }[state]
    pts = oval(0.19, 0.165, 34, 0.14, 7)
    rings = [(0.0, white), (0.45, white), (0.65, white), (0.8, edge), (0.89, rim), (0.93, rim)]
    me = slab(pts, 0.026, rings, mat, dome=0.35)
    me.add(blob(0.078, 0.078, 0.055, nu=22, nv=10, color=lambda x, y, z: mix(yolk, hi, max(0, z - 0.45) + max(0, -x - y) * 0.2),
                mat=mat), pos=(0.012, -0.008, 0.035))
    r = rnd(3)
    for i in range(12):
        a, d = r.random() * TAU, r.uniform(0.09, 0.14)
        me.add(decal(0.006, rgb("#3a3128"), MATTE, 5, 0.003), pos=(math.cos(a) * d, math.sin(a) * d * 0.85, 0.033))
    return me


def small_bowl(liquid_col, liquid_edge, r=0.19, outer=None):
    """Little prep / dipping bowl with a blue rim."""
    k = r / 0.19
    W = outer or D.WHITE
    prof = [(0, 0, D.WHITE_D), (0.11, 0, D.WHITE_D), (0.16, 0.03, W), (0.19, 0.095, W), (0.195, 0.108, D.BLUE),
            (0.19, 0.118, D.BLUE), (0.174, 0.112, D.WHITE), (0.155, 0.075, D.WHITE), (0, 0.07, D.WHITE)]
    me = lathe([(x * k, z * k, c) for x, z, c in prof], 32, GLOSS)
    me.add(M.broth_disc(0.171 * k, liquid_col, liquid_edge, 6, 3), pos=(0, 0, 0.098 * k))
    return me


FOAM, FOAM_HI, FOAM_D = rgb("#ffc62e"), rgb("#ffe27a"), rgb("#e89a0c")


def foam_dome(r, h, base=0.0, seed=0, swirl=True, seg=34):
    """Whipped egg cream: a soft dome with a spiral ridge."""
    prof = [(0, base, FOAM), (r, base, FOAM_D), (r * 1.005, base + h * 0.25, FOAM)]
    for i in range(1, 9):
        t = i / 9
        prof.append((r * math.cos(t * math.pi / 2) ** 0.55, base + h * (0.25 + 0.75 * math.sin(t * math.pi / 2)), FOAM))
    prof.append((0, base + h, FOAM_HI))

    def col(p, c):
        a, d = math.atan2(p[1], p[0]), math.hypot(p[0], p[1]) / r
        if swirl and p[2] > base + h * 0.2:
            return mix(FOAM_D, FOAM_HI, 0.55 + 0.55 * math.sin(a * 2 + d * 11 + seed))
        return c

    return lathe(prof, seg, GLOSS, col)


def bubbles(r, z, count, seed, size=0.012):
    me = Mesh()
    rr = rnd(seed)
    for i in range(count):
        a, d = rr.random() * TAU, math.sqrt(rr.random()) * r
        s = size * rr.uniform(0.5, 1.0)
        me.add(blob(s, s, s * 0.7, nu=8, nv=5, color=FOAM_HI, mat=GLOSS), pos=(math.cos(a) * d, math.sin(a) * d, z))
    return me


def balloon_whisk():
    steel, grip = rgb("#dfe6ea"), rgb("#2f6fd0")
    me = Mesh()
    for k in range(4):
        a = math.pi * k / 4
        s = Vector((math.cos(a), math.sin(a), 0)) * 0.05
        loop = catmull([(0, 0, 0.1), s + Vector((0, 0, 0.055)), (0, 0, 0.0), -s + Vector((0, 0, 0.055)), (0, 0, 0.1)], 14)
        me.add(tube(loop, 0.0055, 4, steel, GLOSS))
    me.add(tube([Vector((0, 0, 0.095)), Vector((0, 0, 0.21))], 0.018, 8, grip, GLOSS))
    return me


def trung_chopped():
    me = small_bowl(FOAM, FOAM_D, 0.2)
    me.add(foam_dome(0.172, 0.062, 0.1, 1))
    me.add(bubbles(0.12, 0.15, 8, 5), pos=(0, 0, 0))
    me.add(balloon_whisk(), pos=(0.07, 0.0, 0.13), rot=(0, 42, 12))
    return me


# ---------------------------------------------------------------- noodles

YELLOW = [rgb("#ffc400"), rgb("#ffab00"), rgb("#ffd62e")]
GLASSY = [rgb("#f4fbff", 0.82), rgb("#d4e6ee", 0.72), rgb("#ffffff", 0.9)]


def soi_mi(state):
    if state == "raw":
        return M.bundle([rgb("#f7b500"), rgb("#e79d00"), rgb("#ffcb22")], 22, 0.022, 0.24, 6, rgb("#2e8a46"), 13)
    if state == "cooked":
        return M.nest(0.2, 14, 0.024, 0.22, 6, YELLOW, GLOSS, 17, 0.08, 15)
    return M.nest(0.19, 14, 0.022, 0.24, 6, M.BURNT, MATTE, 17, 0.06, 16)


def hu_tieu_kho(state):
    if state == "raw":
        # dried noodles come as a skein folded in two
        me = Mesh()
        cols = [rgb("#eef4f6"), rgb("#d3e0e6"), rgb("#fbfdfd")]
        r = rnd(8)
        for i in range(20):
            a, d = r.random() * TAU, math.sqrt((i + 0.5) / 20)
            w, z = 0.035 + 0.075 * d * abs(math.cos(a)), 0.048 + 0.038 * d * math.sin(a)
            x0 = -0.19 + r.uniform(-0.015, 0.02)
            top = [Vector((x0, w, z)), Vector((-0.05, w * 0.75, z)), Vector((0.09, w * 0.9, z))]
            bend = [Vector((0.09 + math.sin(math.pi * k / 6) * w * 1.3, w * 0.9 * math.cos(math.pi * k / 6), z)) for k in range(1, 6)]
            back = [Vector((0.09, -w * 0.9, z)), Vector((-0.05, -w * 0.75, z)), Vector((x0, -w, z))]
            me.add(tube(top + bend + back, 0.0078, 4, cols[i % 3], GLOSS))
        for x in (-0.075, -0.04):
            band = [Vector((x, math.cos(TAU * k / 20) * 0.095, 0.048 + math.sin(TAU * k / 20) * 0.05)) for k in range(21)]
            me.add(tube(band, 0.015, 5, rgb("#2f78d0"), MATTE, 0.6, 0.2))
        return ground(me)
    if state == "cooked":
        return M.nest(0.2, 24, 0.0075, 0.9, 4, GLASSY, CLEAR, 29, 0.085, 17)
    return M.nest(0.19, 22, 0.0075, 0.9, 4, M.BURNT, MATTE, 29, 0.065, 18)


# ---------------------------------------------------------------- durian, jelly, sprouts

SPIKE, SPIKE_TIP, RIND = rgb("#9aa526"), rgb("#8a6414"), rgb("#7d8c1e")
PULP, PULP_D = rgb("#ffd92a"), rgb("#f3ac08")


def spikes(a, b, c, count, size, keep=lambda p: True):
    """Pyramids over an ellipsoid."""
    me = Mesh()
    for i in range(count):
        z = 1 - 2 * (i + 0.5) / count
        rr, th = math.sqrt(1 - z * z), i * 2.39996
        p = Vector((math.cos(th) * rr * a, math.sin(th) * rr * b, z * c))
        if not keep(p):
            continue
        n = Vector((p.x / a ** 2, p.y / b ** 2, p.z / c ** 2)).normalized()
        s = n.orthogonal().normalized()
        t = n.cross(s)
        base = [me.vert(p * 0.93 + (s * math.cos(TAU * k / 5) + t * math.sin(TAU * k / 5)) * size, SPIKE) for k in range(5)]
        tip = me.vert(p + n * size * 1.25, SPIKE_TIP)
        for k in range(5):
            me.face([base[k], base[(k + 1) % 5], tip], MATTE)
    return me


def sau_rieng_whole():
    a, b, c = 0.175, 0.135, 0.13
    me = blob(a, b, c, nu=28, nv=16, color=RIND, mat=MATTE)
    me.add(spikes(a, b, c, 96, 0.027))
    me.add(tube(catmull([(a * 0.93, 0, 0), (a + 0.045, 0, 0.01), (a + 0.07, 0, 0.055)], 8), 0.022, 8, rgb("#8a6a2a")))
    return ground(Mesh().add(me, rot=(0, -8, 18)))


def pulp(seed=0, s=1.0):
    """One durian pod: fat, lumpy, custard yellow."""
    me = blob(0.088 * s, 0.056 * s, 0.044 * s, 0.9, 1.0, 20, 9,
              lambda x, y, z: mix(PULP, PULP_D, max(0, 0.45 - z) * 0.7 + noise(x, y, z + seed, 5) * 0.35), GLOSS, 0.09, 40 / s, seed)
    for v in me.v:
        v.y += 0.012 * s * (v.x / (0.088 * s)) ** 2
        v.z *= 1 + 0.12 * math.cos(v.x * 70 / s + seed)
    return me


def sau_rieng_chopped():
    me = Mesh()
    a, b, c = 0.2, 0.15, 0.085
    shell = Mesh()
    cream, cream2 = rgb("#fbf0c4"), rgb("#e9d68e")
    rows = []
    for j, (k, z, col) in enumerate(((0.12, -1.0, RIND), (0.72, -0.72, RIND), (0.97, -0.28, RIND), (1.02, 0.02, cream2),
                                     (0.9, 0.04, cream), (0.72, -0.3, cream), (0.1, -0.45, cream2))):
        rows.append([shell.vert((math.cos(TAU * i / 28) * a * k, math.sin(TAU * i / 28) * b * k, z * c), col) for i in range(28)])
    for p, q in zip(rows, rows[1:]):
        for i in range(28):
            shell.face([p[i], p[(i + 1) % 28], q[(i + 1) % 28], q[i]], MATTE)
    shell.face(list(reversed(rows[0])), MATTE)
    shell.face(rows[-1], MATTE)
    shell.add(spikes(a, b, c, 80, 0.024, lambda p: p.z < -0.012))
    me.add(shell, pos=(0, 0, c))
    for i, (x, y, rz) in enumerate(((-0.075, 0.025, 70), (0.02, -0.005, 95), (0.105, 0.015, 115))):
        me.add(pulp(i, 1.05), pos=(x, y, c + 0.008), rot=(0, -8, rz))
    me.add(pulp(4), pos=(0.02, -0.17, 0.042), rot=(0, 0, 8))
    return ground(me)


J_GREEN, J_RED, J_WHITE = rgb("#2fbe46"), rgb("#ee2f45"), rgb("#f6fbee")


def jelly_cube(size, col, seed=0):
    h = size / 2
    return blob(h, h, h, 0.28, 0.28, 10, 6, lambda x, y, z: mix(col, rgb("#ffffff"), max(0, abs(x) + abs(y) + abs(z) - 1.6) * 0.7),
                GLOSS, 0.02, 30, seed)


def thach_whole():
    """Three big blocks in the colours of the cubes they are cut into. One striped slab looked like melon."""
    me = Mesh()
    for i, (x, y, rz) in enumerate(((-0.105, 0.035, 12), (0.02, -0.055, -14), (0.115, 0.06, 20))):
        me.add(jelly_cube(0.135, (J_GREEN, J_WHITE, J_RED)[i], i), pos=(x, y, 0.0675), rot=(0, 0, rz))
    return me


def thach_chopped():
    me = Mesh()
    s = 0.082
    cols = (J_GREEN, J_RED, J_WHITE)
    for i, (x, y, z, rz) in enumerate(((-0.11, 0.055, 0, 8), (0.0, 0.085, 0, 30), (0.11, 0.04, 0, -18), (-0.085, -0.055, 0, 40),
                                       (0.025, -0.02, 0, -5), (0.1, -0.08, 0, 22), (-0.04, 0.025, 0.082, 55),
                                       (0.055, 0.02, 0.08, 15), (0.0, -0.11, 0, 48))):
        me.add(jelly_cube(s, cols[i % 3], i), pos=(x, y, z + s / 2), rot=(0, 0, rz))
    return me


def gia():
    me = Mesh()
    r = rnd(19)
    stem, stem2 = rgb("#ffffff"), rgb("#f4fbdc")
    head = rgb("#f5d23c")
    for i in range(20):
        a, d = r.random() * TAU, math.sqrt(r.random()) * 0.11
        p = Vector((math.cos(a) * d, math.sin(a) * d, 0.012 + (i / 20) * 0.075 * (1 - d * 3)))
        h = r.random() * TAU
        u, w = Vector((math.cos(h), math.sin(h), 0)), Vector((-math.sin(h), math.cos(h), 0))
        bend = r.choice((-1, 1)) * r.uniform(0.02, 0.045)
        pts = catmull([p - u * 0.085, p + w * bend, p + u * 0.07 + Vector((0, 0, 0.008))], 6)
        me.add(tube(pts, lambda t: 0.015 * (1 - 0.3 * t), 5, mix(stem, stem2, r.random()), GLOSS))
        me.add(blob(0.024, 0.017, 0.016, nu=8, nv=5, color=head, mat=GLOSS), pos=tuple(pts[-1] + u * 0.008),
               rot=(0, 0, math.degrees(h)))
        tail = catmull([pts[0], pts[0] - u * 0.03 - w * bend * 0.6], 4)
        me.add(tube(tail, lambda t: 0.005 * (1 - t) + 0.0012, 4, rgb("#d9c9a0")))
    return ground(me)


# ---------------------------------------------------------------- liquids as items

def carrot_flower(r=0.028):
    orange, core = rgb("#ff7a0c"), rgb("#ffb347")
    pts = [(math.cos(TAU * i / 20) * r * (1 + 0.18 * math.cos(TAU * i / 4)), math.sin(TAU * i / 20) * r * (1 + 0.18 * math.cos(TAU * i / 4)))
           for i in range(20)]
    return slab(pts, 0.009, [(0.0, core), (0.45, orange), (0.93, orange)], GLOSS)


def papaya_slice(r=0.03):
    return slab(oval(r, r * 0.8, 12, 0.08, 4), 0.008, [(0.0, rgb("#fbfbe0")), (0.93, rgb("#e9eeb8"))], GLOSS)


def garlic_bits(count, radius, seed, size=0.011, fried=False):
    me = Mesh()
    r = rnd(seed)
    cols = (rgb("#e8981c"), rgb("#c46c0c"), rgb("#f6b93c")) if fried else (rgb("#fff6dc"), rgb("#f2e6bd"), rgb("#fffdf2"))
    for i in range(count):
        a, d = r.random() * TAU, math.sqrt(r.random()) * radius
        me.add(blob(size, size * 0.8, size * 0.6, 0.6, 0.8, 7, 4, color=cols[i % 3], mat=GLOSS),
               pos=(math.cos(a) * d, math.sin(a) * d, r.random() * 0.006), rot=(0, 0, r.random() * 180))
    return me


def peanut(seed=0):
    a, b = rgb("#e7b066"), rgb("#a9662a")
    return blob(0.022, 0.015, 0.011, nu=10, nv=6, color=lambda x, y, z: mix(a, b, 0.35 + noise(x, y, z + seed, 4)), mat=GLOSS)


CHAM, CHAM_D = rgb("#e58e1c"), rgb("#ad5608")


def nuoc_cham():
    me = small_bowl(CHAM, CHAM_D, 0.185)
    z = 0.102
    for i, (x, y) in enumerate(((-0.065, 0.035), (0.05, -0.055), (0.07, 0.055))):
        me.add(carrot_flower(0.036), pos=(x, y, z), rot=(0, 0, i * 30))
    for x, y in ((-0.02, -0.03), (-0.07, -0.05), (0.02, 0.07)):
        me.add(M.chili_slice(0.027), pos=(x, y, z + 0.004))
    me.add(garlic_bits(14, 0.11, 6), pos=(0, 0, z + 0.004))
    return me


def nuoc_quang():
    extra = M.oil_drops(0.1, 9, rgb("#ff7a0c"), 21, 0.016)
    for i, (x, y) in enumerate(((-0.05, -0.04), (-0.02, -0.065), (0.045, -0.04), (0.06, 0.0))):
        extra.add(peanut(i), pos=(x, y, 0.008), rot=(0, 0, i * 50))
    extra.add(M.shrimp(*M.SHRIMP_COLS["cooked"], GLOSS, 1), pos=(-0.012, 0.03, -0.01), rot=(0, 0, 30), scale=0.56)
    extra.add(M.scallion_scatter(6, 0.05, 0.004, 23, 0.7), pos=(0.045, 0.05, 0.004))
    return M.ladle(rgb("#f58a10"), rgb("#c65406"), extra)


def nuoc_hu_tieu():
    extra = M.oil_drops(0.1, 8, rgb("#fff0a0"), 27, 0.013)
    extra.add(M.scallion_scatter(14, 0.055, 0.008, 31, 0.8), pos=(-0.04, 0.035, 0.004))
    extra.add(garlic_bits(14, 0.045, 9, 0.012, True), pos=(0.035, -0.035, 0.006))
    return M.ladle(rgb("#f4e6a0"), rgb("#d2bd62"), extra)


def nuoc_dua():
    """Half a coconut full of milk."""
    husk, husk2, meat, milk = rgb("#8a5326"), rgb("#5d3313"), rgb("#fffef6"), rgb("#fff9ea")
    prof = [(0, 0, husk2), (0.09, 0.004, husk2), (0.15, 0.045, husk), (0.178, 0.105, husk), (0.182, 0.14, husk),
            (0.172, 0.15, husk2), (0.158, 0.148, meat), (0.132, 0.145, meat), (0.122, 0.11, meat), (0, 0.1, meat)]
    me = lathe(prof, 32, MATTE, lambda p, c: mix(c, husk2, noise(p[0], p[1] * 3, p[2], 60)) if c == husk else c)
    me.add(M.broth_disc(0.1325, milk, rgb("#efe6cc"), 6, 4), pos=(0, 0, 0.136))
    me.add(leaf(0.16, 0.07, rgb("#2f9a35"), curl=0.15, mat=GLOSS), pos=(0.03, 0.04, 0.148), rot=(0, -8, 38))
    me.add(jelly_cube(0.05, meat), pos=(-0.04, -0.03, 0.145), rot=(8, 0, 30))
    return me


# ---------------------------------------------------------------- bowl fillings (z = 0 is the bowl origin)

CHAM_Z, QUANG_Z, HUTIEU_Z = 0.14, 0.128, 0.15


def liquid_fill(centre, edge, z, oil, oil_col, seed):
    me = M.broth_disc(D.bowl_r(z) - 0.001, centre, edge, 5, seed, 30)
    if oil:
        me.add(M.oil_drops(0.19, oil, oil_col, seed + 8, 0.015), pos=(0, 0, 0.0042))
    return Mesh().add(me, pos=(0, 0, z))


def fill_cham():
    me = liquid_fill(CHAM, CHAM_D, CHAM_Z, 0, None, 2)
    for i, (x, y) in enumerate(((0.175, 0.04), (0.02, -0.19), (-0.17, -0.09), (0.1, 0.02))):
        me.add(carrot_flower(0.034), pos=(x, y, CHAM_Z + 0.006), rot=(6, 4, i * 33))
    for x, y in ((0.135, -0.13), (-0.02, -0.1)):
        me.add(papaya_slice(0.033), pos=(x, y, CHAM_Z + 0.004), rot=(0, 5, x * 300))
    for x, y in ((0.19, -0.04), (-0.1, -0.165)):
        me.add(M.chili_slice(0.024), pos=(x, y, CHAM_Z + 0.008))
    return me


def noodle_heart(a, b, c, col):
    """Smooth lump under the strands so a mound of noodles reads as solid."""
    return blob(a, b, c, 1.0, 1.0, 18, 8, col, MATTE, 0.1, 30)


def fill_bun_side():
    """A white mound of bun filling the back left of the bowl."""
    me = M.nest(0.135, 20, 0.0115, 0.95, 3, D.NOODLE_BUN, GLOSS, 51, 0.085, 13)
    out = Mesh().add(me, pos=(-0.07, 0.055, 0.112))
    out.add(M.nest(0.12, 7, 0.0115, 0.95, 3, D.NOODLE_BUN, GLOSS, 52, 0.03, 11), pos=(-0.06, 0.05, 0.065))
    out.add(noodle_heart(0.11, 0.105, 0.07, rgb("#eeede4")), pos=(-0.072, 0.055, 0.12))
    return D.fit_bowl(out, 0.0, 0.006)


def fill_patty():
    me = Mesh()
    for i, (x, y, z) in enumerate(((0.12, 0.035, 0.0), (0.085, -0.085, 0.006), (-0.04, -0.115, 0.0), (0.035, -0.02, 0.035))):
        me.add(patty("cooked", 0.07, i), pos=(x, y, CHAM_Z - 0.01 + z), rot=(8 - i * 4, -6, i * 47))
    return me


def herbs(seed=0):
    """A loose heap of herbs and lettuce."""
    me = Mesh()
    r = rnd(seed)
    lettuce = rgb("#7cc636")
    for i in range(3):
        me.add(leaf(0.11, 0.085, lettuce, mat=GLOSS, curl=0.35, serr=0.14, n=7), rot=(r.uniform(-10, 10), -12, i * 120 + 20))
    for i in range(6):
        a = i * 60 + r.uniform(-20, 20)
        me.add(leaf(0.075, 0.046, (M.BASIL, M.MINT, M.CORI)[i % 3], mat=GLOSS, curl=0.4, serr=0.08, n=7),
               pos=(0, 0, 0.014 + 0.007 * i), rot=(r.uniform(-20, 20), r.uniform(-35, -5), a))
    return me


def fill_herbs_cham():
    me = Mesh().add(herbs(3), pos=(0.085, 0.095, 0.172), scale=1.3)
    me.add(herbs(8), pos=(-0.02, 0.15, 0.175), scale=0.9)
    return D.fit_bowl(me, 0.0, 0.004)


def fill_herbs_quang():
    me = Mesh().add(herbs(5), pos=(-0.11, 0.08, 0.176))
    me.add(herbs(6), pos=(-0.155, -0.02, 0.158), scale=0.65)
    return D.fit_bowl(me, 0.0, 0.004)


def fill_mi():
    me = M.nest(0.165, 16, 0.0195, 0.3, 4, YELLOW, GLOSS, 61, 0.062, 13)
    out = Mesh().add(me, pos=(0, 0.01, 0.108))
    out.add(M.nest(0.16, 6, 0.0195, 0.3, 4, YELLOW, GLOSS, 62, 0.03, 11), pos=(0, 0, 0.07))
    out.add(noodle_heart(0.14, 0.13, 0.05, rgb("#ffb400")), pos=(0, 0.01, 0.115))
    return D.fit_bowl(out, 0.0, 0.006)


def fill_hutieu_noodle():
    me = M.nest(0.17, 17, 0.0084, 0.9, 3, [rgb("#ffffff"), rgb("#dfeaf0"), rgb("#f6fafa")], GLOSS, 71, 0.07, 12)
    out = Mesh().add(me, pos=(0, 0.01, 0.112))
    out.add(M.nest(0.155, 7, 0.0078, 0.9, 3, GLASSY, CLEAR, 72, 0.035, 11), pos=(0, 0, 0.075))
    out.add(noodle_heart(0.11, 0.1, 0.045, rgb("#e6edee")), pos=(0, 0.02, 0.13))
    return D.fit_bowl(out, 0.0, 0.006)


def fill_shrimp():
    """Two or three big prawns arranged front right."""
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((0.135, 0.035, 0.0, 165), (0.09, -0.11, 0.006, 75), (-0.05, -0.135, 0.0, 20))):
        me.add(M.shrimp(*M.SHRIMP_COLS["cooked"], GLOSS, i), pos=(x, y, 0.19 + z), rot=(7, -7, rz), scale=0.7)
    return D.fit_bowl(me, 0.0, 0.0)


def fill_bowl_thit_bam():
    """Crumbled minced pork."""
    me = Mesh()
    r = rnd(33)
    a, b, c = rgb("#b56a3c"), rgb("#8a4420"), rgb("#d99a68")
    for i in range(28):
        ang, d = r.random() * TAU, math.sqrt(r.random())
        s = r.uniform(0.019, 0.03)
        col = (a, b, c)[i % 3]
        me.add(blob(s, s * 0.85, s * 0.7, 0.8, 0.9, 7, 4, color=col, mat=GLOSS, bump=0.25, bf=90, seed=i),
               pos=(-0.092 + math.cos(ang) * d * 0.085, -0.015 + math.sin(ang) * d * 0.075, 0.176 + 0.038 * (1 - d) + r.random() * 0.008),
               rot=(0, 0, r.random() * 180))
    return me


def fill_hanh_hutieu():
    me = Mesh().add(M.scallion_scatter(22, 0.082, 0.03, 41, 0.95), pos=(-0.02, 0.1, 0.192))
    me.add(M.scallion_scatter(7, 0.17, 0.0, 43, 0.75), pos=(0, 0, 0.186))
    return D.fit_bowl(me, 0.0, 0.006)


def rice_cracker():
    tan, tan2, rim = rgb("#f3d492"), rgb("#dca54e"), rgb("#c8893a")
    me = slab(oval(0.11, 0.1, 30, 0.06, 5), 0.016, [(0.0, tan), (0.4, tan2), (0.65, tan), (0.86, tan2), (0.93, rim)], MATTE)
    r = rnd(2)
    for i in range(30):
        a, d = r.random() * TAU, math.sqrt(r.random()) * 0.088
        me.add(decal(0.0065, rgb("#1d150f"), GLOSS, 5, 0.004), pos=(math.cos(a) * d, math.sin(a) * d, 0.017))
    for v in me.v:  # baked crackers warp
        v.z += 1.5 * (v.x * v.x + v.y * v.y)
    return me


def fill_garnish_quang():
    me = Mesh().add(rice_cracker(), pos=(0.11, 0.115, 0.24), rot=(32, -28, 15))
    r = rnd(14)
    for i in range(11):
        x, y = r.uniform(-0.08, 0.05), r.uniform(-0.05, 0.055)
        me.add(peanut(i), pos=(x, y, 0.19 + r.random() * 0.012), rot=(r.uniform(-20, 20), 0, r.random() * 180))
    me.add(M.chili_slice(0.025), pos=(-0.11, -0.1, 0.16), rot=(10, -8, 0))
    return me


def fill_garnish_hutieu():
    """Fried garlic over the top, Chinese celery leaves and chilli."""
    me = Mesh().add(garlic_bits(20, 0.082, 12, 0.014, True), pos=(0.015, 0.0, 0.198))
    for x, y in ((0.0, 0.04), (-0.13, -0.085), (0.17, -0.02)):
        me.add(M.chili_slice(0.024), pos=(x, y, 0.206), rot=(8, x * 90, 0))
    for i, a in enumerate((100, 140, 175)):
        me.add(leaf(0.095, 0.06, M.CORI, mat=GLOSS, curl=0.4, serr=0.18, n=7), pos=(0.13, 0.105, 0.19), rot=(0, -22, a - 95))
    return D.fit_bowl(me, 0.0, 0.0)


# ---------------------------------------------------------------- glass fillings

def cup_egg(z0, z1, dome, decorate=False):
    """Egg cream poured between z0 and z1 with a soft heap on top."""
    me = D.liquid(z0, z1, FOAM_D, FOAM, FOAM)
    r = D.glass_in(z1) - 0.0045
    me.add(foam_dome(r, dome, z1, 2))
    if decorate:
        cocoa = rgb("#6a2c06")
        top = z1 + dome
        swirl = [Vector((math.cos(k * 0.42) * (0.008 + k * 0.0036), math.sin(k * 0.42) * (0.008 + k * 0.0036),
                         top + 0.006 - (k * 0.0036) ** 2 * 4.2)) for k in range(18)]
        me.add(tube(catmull(swirl, 30), lambda t: 0.008 * (1 - t * 0.6), 6, cocoa, GLOSS, 0.6))
        spoon = catmull([(0.075, 0.0, z1 + 0.02), (0.12, 0.0, z1 + 0.075), (0.185, 0.0, z1 + 0.1)], 10)
        me.add(tube(spoon, 0.012, 7, rgb("#dfe6ea"), GLOSS, 0.55))
    return me


def cup_thach():
    me = Mesh()
    cols = (J_GREEN, J_RED, J_WHITE)
    n = 0
    for layer, z in enumerate((0.062, 0.115, 0.17, 0.222)):
        for i in range(5):
            a = TAU * i / 5 + layer * 0.63
            d = D.glass_in(z) - 0.037
            me.add(jelly_cube(0.052, cols[n % 3], n), pos=(math.cos(a) * d, math.sin(a) * d, z + 0.008 * (i % 2)),
                   rot=(i * 7 - 14, layer * 5 - 8, math.degrees(a)))
            n += 1
    return me


def cup_thach_top():
    """Cubes heaped above the surface; origin = surface."""
    me = Mesh()
    cols = (J_GREEN, J_RED, J_WHITE)
    for i, (x, y, z, rz) in enumerate(((-0.062, -0.02, 0.01, 15), (0.0, -0.062, 0.008, 40), (0.062, -0.022, 0.012, -20),
                                       (-0.045, 0.05, 0.008, 55), (0.04, 0.052, 0.01, 5), (-0.01, -0.005, 0.038, 30),
                                       (0.03, 0.015, 0.058, -35), (-0.035, 0.015, 0.052, 62))):
        me.add(jelly_cube(0.056, cols[i % 3], i), pos=(x, y, z), rot=(i * 9 - 30, 16 - i * 5, rz))
    return me


def cup_durian():
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((-0.035, -0.035, 0.064, 20), (0.042, 0.015, 0.072, 100), (-0.02, 0.045, 0.078, -30),
                                       (0.01, -0.02, 0.12, 60))):
        me.add(pulp(i, 0.72), pos=(x, y, z), rot=(i * 8 - 12, 0, rz))
    return me


def cup_durian_top():
    """Two fat pods sitting on top; origin = surface."""
    me = Mesh()
    me.add(pulp(1, 1.12), pos=(-0.025, -0.045, 0.05), rot=(14, -8, 15))
    me.add(pulp(3, 1.0), pos=(0.035, 0.03, 0.075), rot=(-6, -22, 68))
    me.add(leaf(0.09, 0.045, M.MINT, mat=GLOSS, curl=0.35), pos=(-0.035, 0.04, 0.08), rot=(0, -20, 130))
    me.add(leaf(0.07, 0.038, M.MINT, mat=GLOSS, curl=0.35), pos=(-0.035, 0.04, 0.08), rot=(0, -20, 185))
    return me


def cup_coconut():
    """Coconut milk, thin enough to show what is in it; origin = glass origin."""
    milk, top = rgb("#fffaec", 0.22), rgb("#fffdf4", 0.68)
    z0, z1 = 0.032, 0.3
    prof = [(0, z0, milk)] + [(D.glass_in(z0 + (z1 - z0) * i / 6) - 0.004, z0 + (z1 - z0) * i / 6, milk) for i in range(7)]
    prof += [(D.glass_in(z1) * 0.9, z1 + 0.001, top), (0, z1 + 0.002, top)]
    return lathe(prof, 32, CLEAR)


def cup_che_ice():
    """A few small cubes at the back; origin = surface."""
    me = Mesh()
    for i, (x, y, z, rz) in enumerate(((-0.07, 0.035, 0.02, 25), (0.05, 0.068, 0.022, 50), (0.075, -0.035, 0.018, -12))):
        me.add(M.ice_cube(0.06, i, 0.62), pos=(x, y, z), rot=(10 - i * 8, i * 7, rz))
    return me


PIECES = {
    "thit_nuong_whole_raw": lambda: thit_nuong("raw"), "thit_nuong_whole_cooked": lambda: thit_nuong("cooked"),
    "thit_nuong_whole_burnt": lambda: thit_nuong("burnt"),
    "trung_whole_raw": trung_raw, "trung_whole_cooked": lambda: fried_egg("cooked"),
    "trung_whole_burnt": lambda: fried_egg("burnt"), "trung_chopped_raw": trung_chopped,
    "soi_mi_whole_raw": lambda: soi_mi("raw"), "soi_mi_whole_cooked": lambda: soi_mi("cooked"),
    "soi_mi_whole_burnt": lambda: soi_mi("burnt"),
    "hu_tieu_kho_whole_raw": lambda: hu_tieu_kho("raw"), "hu_tieu_kho_whole_cooked": lambda: hu_tieu_kho("cooked"),
    "hu_tieu_kho_whole_burnt": lambda: hu_tieu_kho("burnt"),
    "sau_rieng_whole_raw": sau_rieng_whole, "sau_rieng_chopped_raw": sau_rieng_chopped,
    "thach_whole_raw": thach_whole, "thach_chopped_raw": thach_chopped, "gia_whole_raw": gia,
    "nuoc_cham": nuoc_cham, "nuoc_quang": nuoc_quang, "nuoc_hu_tieu": nuoc_hu_tieu, "nuoc_dua": nuoc_dua,
    "fill_broth_cham": fill_cham,
    "fill_broth_quang": lambda: liquid_fill(rgb("#f7830c"), rgb("#c04c04"), QUANG_Z, 10, rgb("#ffb01c"), 11),
    "fill_broth_hutieu": lambda: liquid_fill(rgb("#f7ea9e"), rgb("#cbb255"), HUTIEU_Z, 9, rgb("#fff6b8"), 17),
    "fill_bun_side": fill_bun_side, "fill_patty": fill_patty, "fill_herbs_cham": fill_herbs_cham,
    "fill_herbs_quang": fill_herbs_quang, "fill_noodle_mi": fill_mi, "fill_noodle_hutieu": fill_hutieu_noodle,
    "fill_shrimp": fill_shrimp, "fill_bowl_thit_bam": fill_bowl_thit_bam, "fill_hanh_hutieu": fill_hanh_hutieu,
    "fill_garnish_quang": fill_garnish_quang, "fill_garnish_hutieu": fill_garnish_hutieu,
    "cup_egg_low": lambda: cup_egg(0.032, 0.11, 0.03), "cup_egg_milk": lambda: cup_egg(0.144, 0.225, 0.035),
    "cup_egg_coffee": lambda: cup_egg(0.257, 0.34, 0.04), "cup_egg_top": lambda: cup_egg(0.317, 0.415, 0.06, True),
    "cup_thach": cup_thach, "cup_thach_top": cup_thach_top, "cup_durian": cup_durian, "cup_durian_top": cup_durian_top,
    "cup_coconut": cup_coconut, "cup_che_ice": cup_che_ice,
}
