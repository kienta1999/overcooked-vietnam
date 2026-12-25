"""Every ingredient model. Origin at base centre, front = -Y, metres."""
import math

from mathutils import Vector

from geo import (CLEAR, GLOSS, MATTE, Mesh, blob, catmull, decal, grid, lathe, leaf, mix, noise, oval, rgb, rnd,
                 shade, slab, tube)

TAU = math.tau


def ring_path(cx, cy, z, r, a0, sweep, n, zamp=0.0, phase=0.0, squash=1.0):
    pts = []
    for k in range(n + 1):
        t = k / n
        a = a0 + sweep * t
        rr = r * (1 + 0.12 * math.sin(t * 9 + phase))
        pts.append(Vector((cx + math.cos(a) * rr, cy + math.sin(a) * rr * squash,
                           z + zamp * math.sin(t * 11 + phase))))
    return pts


# ---------------------------------------------------------------- noodles

def nest(radius, strands, width, flat, sides, cols, mat, seed, height=0.07, steps=20):
    """Loose coil of noodles; cols is a list of strand colours."""
    me = Mesh()
    r = rnd(seed)
    for i in range(strands):
        f = i / max(1, strands - 1)
        rr = radius * (0.28 + 0.6 * r.random())
        off = max(0.0, radius * 0.93 - rr) * r.random()
        oa = r.random() * TAU
        cx, cy = math.cos(oa) * off, math.sin(oa) * off
        z = width * flat + height * f * (1 - (off / radius) * 0.5)
        col = cols[i % len(cols)]
        path = ring_path(cx, cy, z, rr, r.random() * TAU, r.uniform(3.4, 5.4), steps, height * 0.14,
                         r.random() * 6, r.uniform(0.75, 1.0))
        me.add(tube(path, width, sides, col, mat, flat, 0.6))
    return me


PHO_COOKED = [rgb("#fffdf2"), rgb("#f4e3b4"), rgb("#ffffff")]
BUN_COOKED = [rgb("#fbfbf6"), rgb("#f0f0ea"), rgb("#ffffff")]
BURNT = [rgb("#3b2a20"), rgb("#241a15"), rgb("#54392a"), rgb("#171210")]


def bundle(cols, strands, width, flat, sides, band, seed, length=0.36):
    """Dry/uncooked noodles: a straight tied bundle."""
    me = Mesh()
    r = rnd(seed)
    for i in range(strands):
        a = r.random() * TAU
        d = math.sqrt((i + 0.5) / strands)
        y, z = math.cos(a) * d * 0.085, math.sin(a) * d * 0.05 + 0.062
        x0, x1 = -length / 2 + r.uniform(-0.02, 0.025), length / 2 + r.uniform(-0.025, 0.02)
        path = catmull([(x0, y * 1.35, z), (x0 * 0.4, y, z), (0, y * 0.72, z),
                        (x1 * 0.4, y, z), (x1, y * 1.35 + r.uniform(-.01, .01), z)], 8)
        me.add(tube(path, width, sides, cols[i % len(cols)], MATTE, flat, 0.4))
    hoop = [Vector((0, math.cos(TAU * k / 24) * 0.082, 0.062 + math.sin(TAU * k / 24) * 0.055)) for k in range(25)]
    for dx in (-0.016, 0.016):
        me.add(tube([p + Vector((dx, 0, 0)) for p in hoop], 0.018, 6, band, MATTE, 0.55, 0.2))
    return me


def banh_pho_raw():
    return bundle([rgb("#efe0b4"), rgb("#e6d29c"), rgb("#f6ebc8")], 22, 0.022, 0.22, 6, rgb("#d93a2b"), 3)


def banh_pho_cooked():
    return nest(0.2, 14, 0.025, 0.17, 6, PHO_COOKED, GLOSS, 11, 0.075, 15)


def banh_pho_burnt():
    return nest(0.19, 14, 0.022, 0.24, 6, BURNT, MATTE, 11, 0.06, 16)


def bun_raw():
    return bundle([rgb("#f4f1e4"), rgb("#e4e0cf"), rgb("#fbf9f0")], 28, 0.011, 1.0, 4, rgb("#2e7d4f"), 5)


def bun_cooked():
    return nest(0.2, 20, 0.0108, 0.95, 4, BUN_COOKED, GLOSS, 23, 0.08, 17)


def bun_burnt():
    return nest(0.19, 19, 0.01, 0.95, 4, BURNT, MATTE, 23, 0.065, 18)


# ---------------------------------------------------------------- meat

def _steak_outline():
    return [(x * (1.0 + 0.1 * math.cos(math.atan2(y, x) * 2 + 0.6)), y)
            for x, y in oval(0.2, 0.14, 44, 0.09, 4)]


def beef_colour(red, red2, fat, seed=0.0, rim_from=0.89):
    def f(p, col, s):
        x, y, _ = p
        if s > rim_from and y > -0.02:
            return fat
        v = noise(x + seed, y * 1.6, 0.3, 46) + 0.5 * noise(y + seed, x, 1.0, 95)
        if abs(v - 0.28) < 0.11 and s < 0.9:
            return mix(red, fat, 0.75)
        return mix(red, red2, 0.5 + noise(x, y, seed, 30))
    return f


def steak_slab(red, red2, fat, thick=0.075):
    rings = [(s, red) for s in (0.0, 0.14, 0.26, 0.37, 0.47, 0.56, 0.64, 0.71, 0.77, 0.83, 0.88)]
    rings += [(0.895, fat), (0.93, fat)]
    return slab(_steak_outline(), thick, rings, GLOSS, beef_colour(red, red2, fat), dome=0.1)


def thit_bo_whole():
    return steak_slab(rgb("#c4202c"), rgb("#96101f"), rgb("#ffe9d6"))


def beef_slice(red, red2, fat, seed=0, a=0.085, b=0.062, n=20):
    rings = [(s, red) for s in (0.0, 0.3, 0.55, 0.78)] + [(0.9, fat), (0.93, fat)]
    me = slab(oval(a, b, n, 0.16, seed), 0.018, rings, GLOSS, beef_colour(red, red2, fat, seed, 0.86))
    for v in me.v:  # ripple so slices read as soft meat
        v.z += 0.008 * math.sin(v.x * 48 + seed) + 0.005 * math.sin(v.y * 60 + seed * 2)
    return me


RED = (rgb("#d3303a"), rgb("#a9141f"), rgb("#ffe4d2"))
TAI = (rgb("#c47c68"), rgb("#9c5546"), rgb("#f0d2b4"))


def beef_fan(cols, n=6, spread=0.27, seed=0):
    me = Mesh()
    for i in range(n):
        t = i / (n - 1) - 0.5
        me.add(beef_slice(*cols, seed=seed + i), pos=(t * spread, 0.02 * math.sin(i * 2.1), 0.006 + i * 0.006),
               rot=(0, -16, 90 + t * 30))
    me.add(Mesh(), pos=(0, 0, 0))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


def thit_bo_chopped():
    return beef_fan(RED)


def hock_round(skin, skin2, fat, meat, meat2, bone, marrow, thick=0.11, mat=GLOSS, seed=2, radius=0.18, n=36):
    """Cross cut pork hock."""
    rings = [(0.0, marrow), (0.14, marrow), (0.15, bone), (0.27, bone), (0.285, meat2), (0.45, meat), (0.6, meat2),
             (0.72, meat), (0.735, fat), (0.82, fat), (0.835, skin), (0.93, skin2)]

    def f(p, col, s):
        x, y, _ = p
        if col in (meat, meat2):
            return mix(meat, meat2, 0.5 + 1.3 * noise(x, y, 0.2, 55))
        if col in (skin, skin2):
            return mix(skin, skin2, 0.5 + noise(x, y, p[2], 40))
        return col

    return slab(oval(radius, radius * 0.93, n, 0.07, seed), thick, rings, mat, f, dome=0.07)


def gio_heo_raw():
    return hock_round(rgb("#f2bfa6"), rgb("#e8a68f"), rgb("#fff0e4"), rgb("#e26a72"), rgb("#c84d5c"),
                      rgb("#f6ead2"), rgb("#d9928a"))


def gio_heo_cooked():
    return hock_round(rgb("#c8721f"), rgb("#9a4a10"), rgb("#ffdca2"), rgb("#b86b48"), rgb("#8f452c"),
                      rgb("#f3e2bd"), rgb("#a9683f"))


def gio_heo_burnt():
    return hock_round(rgb("#2a1c14"), rgb("#120d0a"), rgb("#5a4030"), rgb("#3a241a"), rgb("#23150f"),
                      rgb("#8b7a62"), rgb("#2c1d14"), 0.1, MATTE)


def cha_colour(base, dark):
    def f(p, col, s):
        x, y, _ = p
        if col != base:
            return col
        v = noise(x, y, 0.7, 120) + noise(y, x, 0.1, 75)
        if v > 0.85:
            return dark
        return mix(base, shade(base, 0.92), 0.5 + noise(x, y, 0, 40))
    return f


def cha_slice(r=0.085, thick=0.028, seed=0, n=15):
    base, rim = rgb("#f3bfae"), rgb("#d98d72")
    rings = [(s, base) for s in (0.0, 0.3, 0.52, 0.7)] + [(0.85, base), (0.87, rim), (0.93, rim)]
    return slab(oval(r, r, n, 0.03, seed), thick, rings, GLOSS, cha_colour(base, rgb("#5d4438")))


def cha_whole():
    me = Mesh()
    leafg, leafd = rgb("#4f9a2c"), rgb("#2f7020")
    body = [(-0.17, 0.088), (-0.165, 0.103), (-0.08, 0.11), (0.05, 0.108), (0.13, 0.106), (0.145, 0.097)]
    prof = [(0, -0.175, leafd)] + [(r, x, leafg) for x, r in body]
    log = lathe(prof, 32, MATTE, lambda p, c: mix(c, leafd, 0.5 + 1.4 * math.sin(math.atan2(p[1], p[0]) * 14)))
    me.add(log, pos=(0, 0, 0.11), rot=(0, 90, 0))
    for x, k in ((-0.09, 1.0), (0.055, 1.0)):
        hoop = [Vector((x, math.cos(TAU * i / 28) * 0.112 * k, 0.11 + math.sin(TAU * i / 28) * 0.112 * k))
                for i in range(29)]
        me.add(tube(hoop, 0.011, 6, rgb("#e8c56a"), MATTE, 1.0, 0.1))
    face = cha_slice(0.093, 0.035, 2)
    me.add(face, pos=(0.14, 0, 0.11), rot=(0, 90, 0))
    me.add(Mesh(), pos=(0, 0, 0))
    out = Mesh().add(me, rot=(0, 0, -48))
    return out


def cha_chopped():
    me = Mesh()
    spots = [(-0.11, 0.045, 0.0, -4), (-0.02, 0.065, 0.02, 8), (0.09, 0.05, 0.004, -6),
             (-0.07, -0.055, 0.022, 12), (0.04, -0.06, 0.035, -14), (0.12, -0.04, 0.052, -24)]
    for i, (x, y, z, ry) in enumerate(spots):
        me.add(cha_slice(seed=i), pos=(x, y, z + 0.004), rot=(i * 2 - 5, ry, i * 40))
    for v in me.v:
        v.z = max(v.z, 0.0)
    return me


def shrimp(body, stripe, under, tail, mat=GLOSS, seed=0, curl=4.3):
    """Curled prawn lying flat, about 0.26 across."""
    me = Mesh()
    R = 0.085
    a0 = 0.5
    pts = [Vector((math.cos(a0 + curl * t) * R * (1 - 0.12 * t), math.sin(a0 + curl * t) * R * (1 - 0.12 * t), 0.046 - 0.012 * t))
           for t in (k / 26 for k in range(27))]

    def radius(t):
        seg = (t * 7.0) % 1.0
        ridge = 1.0 + 0.1 * (1 - seg) - (0.09 if seg > 0.9 else 0.0)
        return (0.045 * (1 - t) ** 0.6 + 0.017) * ridge

    def col(t, a):
        seg = (t * 7.0) % 1.0
        c = mix(body, stripe, 1.0 if seg > 0.72 and t > 0.12 else max(0, math.sin(a)) * 0.25)
        return mix(c, under, max(0, -math.sin(a)))

    me.add(tube(pts, radius, 10, col, mat, 0.92, 0.9))
    end, prev = pts[-1], pts[-3]
    ang = math.degrees(math.atan2((end - prev).y, (end - prev).x))
    for d, ln in ((-34, 0.075), (0, 0.09), (34, 0.075)):
        me.add(leaf(ln, 0.046, tail, shade(tail, 1.15), 0.1, 0.15, mat, 6), pos=(end.x, end.y, end.z - 0.012), rot=(0, 0, ang + d))
    head = pts[0]
    fw = (pts[0] - pts[2]).normalized()
    side = Vector((-fw.y, fw.x, 0))
    for s in (-1, 1):
        eye = blob(0.01, 0.01, 0.01, nu=8, nv=5, color=rgb("#151010"), mat=GLOSS)
        me.add(eye, pos=tuple(head + fw * 0.012 + side * 0.036 * s + Vector((0, 0, 0.024))))
        whisk = catmull([head + fw * 0.04, head + fw * 0.085 + side * 0.04 * s + Vector((0, 0, 0.025)),
                         head + fw * 0.085 + side * 0.07 * s + Vector((0, 0, -0.02))], 8)
        me.add(tube(whisk, 0.0042, 4, tail, mat, 1.0, 1.0))
    horn = [head + fw * 0.02 + Vector((0, 0, 0.02)), head + fw * 0.065 + Vector((0, 0, 0.038))]
    me.add(tube(horn, lambda t: 0.014 * (1 - t) + 0.002, 6, body, mat))
    return me


SHRIMP_COLS = {
    "raw": (rgb("#8fa6ad"), rgb("#506b7a"), rgb("#cfd8d4"), rgb("#6d828f")),
    "cooked": (rgb("#ff9a5c"), rgb("#ee4a1e"), rgb("#ffe2c8"), rgb("#e8381a")),
    "burnt": (rgb("#41261a"), rgb("#1c120e"), rgb("#6a4532"), rgb("#140e0b")),
}


def tom(state):
    me = Mesh()
    cols = SHRIMP_COLS[state]
    mat = MATTE if state == "burnt" else GLOSS
    for i, (x, y, z, rz) in enumerate(((-0.095, -0.05, 0.0, 112), (0.095, 0.05, 0.0, 124))):
        me.add(shrimp(*cols, mat, i), pos=(x, y, z), rot=(0, 0, rz), scale=1.18)
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


# ---------------------------------------------------------------- bread, pate

def loaf(crust, crust_dark, crumb, mat=MATTE, puff=1.0, nu=48, nv=16):
    """Vietnamese baguette, short and fat with pointed ends and three slashes."""
    def col(x, y, z):
        c = mix(crust, crust_dark, max(0, abs(x) ** 3 * 1.1 + 0.25 * noise(x, y, z, 6) - 0.1))
        if z < -0.3:
            c = mix(c, crumb, min(1, (-z - 0.3) * 1.2) * 0.45)
        for x0 in (-0.42, 0.04, 0.5):
            d = (x - x0) - y * 0.42
            if z > 0.35 and abs(y) < 0.62:
                if abs(d) < 0.085:
                    return mix(crumb, c, abs(d) * 4)
                if 0.085 <= d < 0.19:
                    return shade(crust_dark, 0.9)
        return c

    me = blob(0.225, 0.088 * puff, 0.075 * puff, 0.95, 0.82, nu, nv, col, mat, 0.015, 30)
    for v in me.v:
        t = abs(v.x) / 0.225
        v.y *= 1 - 0.3 * t ** 3
        v.z *= 1 - 0.28 * t ** 3
        for x0 in (-0.095, 0.009, 0.113):
            d = v.x - x0 - v.y * 1.07
            if v.z > 0.02:
                v.z += 0.012 * math.exp(-((d - 0.025) / 0.014) ** 2) - 0.008 * math.exp(-(d / 0.016) ** 2)
        v.z += 0.02 * t * t
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


def banh_mi(state):
    cols = {"raw": (rgb("#f3c878"), rgb("#d8984a"), rgb("#ffefc4"), MATTE, 0.94),
            "cooked": (rgb("#eea23a"), rgb("#b45a12"), rgb("#ffe4a4"), GLOSS, 1.06),
            "burnt": (rgb("#3e2415"), rgb("#170e09"), rgb("#6e4a2c"), MATTE, 1.0)}[state]
    return Mesh().add(loaf(*cols), rot=(0, 0, 14))


def pate_smear(r=0.07, seed=0):
    a, b = rgb("#b97862"), rgb("#965444")
    me = blob(r, r * 0.8, r * 0.42, 1.0, 1.0, 24, 10, lambda x, y, z: mix(a, b, 0.5 + noise(x, y, z, 5 + seed)),
              GLOSS, 0.14, 40, seed)
    return me


def pate():
    me = Mesh()
    tin, tin2, lab = rgb("#c9d2d6"), rgb("#8e9aa0"), rgb("#c5352c")
    cream = rgb("#f7e3b0")
    me.add(lathe([(0, 0, tin2), (0.13, 0, tin2), (0.14, 0.012, tin), (0.135, 0.022, tin), (0.135, 0.028, lab),
                  (0.135, 0.05, lab), (0.1352, 0.052, cream), (0.1352, 0.068, cream), (0.135, 0.07, lab),
                  (0.135, 0.092, lab), (0.135, 0.098, tin), (0.142, 0.106, tin), (0.136, 0.116, tin),
                  (0.125, 0.11, tin2), (0.121, 0.082, tin2), (0, 0.082, tin2)], 40, GLOSS))
    me.add(pate_smear(0.118, 1), pos=(0, 0, 0.088), scale=(1, 1.2, 0.85))
    # spoon stuck in the paste
    steel = rgb("#dfe6ea")
    me.add(tube(catmull([(0.02, -0.01, 0.12), (0.09, -0.02, 0.17), (0.2, -0.03, 0.2)], 10), 0.015, 8, steel,
                GLOSS, 0.55))
    me.add(blob(0.04, 0.03, 0.012, nu=14, nv=8, color=steel, mat=GLOSS), pos=(0.015, -0.01, 0.12), rot=(0, -35, 0))
    return me


# ---------------------------------------------------------------- vegetables

def scallion_stalk(length, r, seed):
    white, lg, dg = rgb("#fbf8e8"), rgb("#a6d957"), rgb("#2f8f25")
    me = Mesh()
    rr = rnd(seed)
    bend = rr.uniform(-0.02, 0.02)
    path = catmull([(-length / 2, 0, r), (-length * 0.2, bend, r), (length * 0.15, -bend, r),
                    (length / 2, bend * 2, r * 0.8)], 18)

    def col(t, a):
        if t < 0.24:
            return white
        if t < 0.46:
            return mix(white, lg, (t - 0.24) / 0.22)
        return mix(lg, dg, (t - 0.46) / 0.2)

    def rad(t):
        return r * (1.35 - 1.4 * t if t < 0.25 else 1.0 - 0.45 * (t - 0.25))

    me.add(tube(path, rad, 7, col, GLOSS, 1.0, 0.7))
    start = path[0]
    for i in range(5):
        a = i * 1.3
        root = [start, start + Vector((-0.02, math.cos(a) * 0.014, math.sin(a) * 0.008)),
                start + Vector((-0.04, math.cos(a) * 0.022, -r * 0.6))]
        me.add(tube(catmull(root, 5), 0.0032, 4, rgb("#d9c79a")))
    split = path[11]
    side = catmull([split, split + Vector((0.08, 0.035, 0.018)), split + Vector((0.17, 0.05, 0.004))], 10)
    me.add(tube(side, lambda t: r * 0.75 * (1 - 0.55 * t), 8, lambda t, a: mix(lg, dg, t * 1.5), GLOSS))
    return me


def hanh_whole():
    me = Mesh()
    for i, (y, z, rz, x) in enumerate(((-0.055, 0.0, -5, 0.0), (0.0, 0.0, 2, 0.02), (0.055, 0.0, 8, -0.01),
                                       (-0.01, 0.036, -3, 0.0))):
        me.add(scallion_stalk(0.39, 0.023, i), pos=(x, y, z), rot=(0, 0, rz))
    band = [Vector((-0.04, math.cos(TAU * k / 20) * 0.09, 0.03 + math.sin(TAU * k / 20) * 0.045)) for k in range(21)]
    me.add(tube(band, 0.009, 6, rgb("#e0453a")))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


def scallion_ring(col, r=0.024, h=0.02):
    inner = mix(col, rgb("#f4ffd8"), 0.65)
    return lathe([(r, 0, col), (r, h, col), (r * 0.62, h * 1.08, inner), (r * 0.55, 0, inner)], 7, GLOSS)


def scallion_scatter(count, radius, height, seed, size=1.0):
    me = Mesh()
    r = rnd(seed)
    cols = [rgb("#3d9b28"), rgb("#5fb52f"), rgb("#8ccc45"), rgb("#2c7d1f"), rgb("#eef2d0")]
    for i in range(count):
        a = r.random() * TAU
        d = math.sqrt(r.random()) * radius
        z = height * (1 - (d / radius) ** 2) * r.uniform(0.4, 1.0)
        me.add(scallion_ring(cols[i % len(cols)]), pos=(math.cos(a) * d, math.sin(a) * d, z),
               rot=(r.uniform(-30, 30), r.uniform(-30, 30), 0), scale=size)
    return me


def hanh_chopped():
    return scallion_scatter(56, 0.17, 0.075, 8, 1.15)


CUKE_SKIN, CUKE_DARK = rgb("#2f8a2a"), rgb("#17561b")


def cuke_slice(r=0.072, thick=0.022, n=14):
    flesh, pale, seed_c = rgb("#dff2a8"), rgb("#c6e888"), rgb("#f6f4d0")
    rings = [(0.0, pale), (0.34, seed_c), (0.56, flesh),
             (0.84, rgb("#a5d65c")), (0.86, CUKE_SKIN), (0.93, CUKE_SKIN)]

    def f(p, col, s):
        x, y, _ = p
        if 0.25 < s < 0.6 and math.sin(math.atan2(y, x) * 3) > 0.25:
            return mix(seed_c, pale, abs(s - 0.4) * 3)
        return col

    return slab(oval(r, r, n), thick, rings, GLOSS, f)


def cucumber(length=0.42, r=0.064, cut=False):
    n = 28
    path = catmull([(-length / 2, -0.02, r), (0, 0.022, r), (length / 2, -0.02, r)], n)

    def col(t, a):
        base = mix(CUKE_SKIN, CUKE_DARK, 0.5 + math.sin(a * 9) * 0.6 + noise(t * 9, a, 0, 3) * 0.5)
        if noise(t * 40, a * 4, 1, 2.2) > 0.55:
            return rgb("#8fc74a")
        if not cut and t > 0.93:
            return mix(base, rgb("#c5d95a"), (t - 0.93) / 0.07)
        return base

    return tube(path, lambda t: r * (0.62 + 0.38 * min(1, math.sin(math.pi * min(.96, max(.04, t)))**0.35)), 24,
                col, GLOSS, 1.0, 0.6)


def dua_leo_whole():
    me = Mesh().add(cucumber(), rot=(0, 0, 16))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    stem = [Vector((0.19, 0.035, 0.064)), Vector((0.232, 0.052, 0.072))]
    me.add(tube(stem, 0.013, 7, rgb("#7a9a34")))
    return me


def dua_leo_chopped():
    me = Mesh()
    for i in range(6):
        me.add(cuke_slice(), pos=(-0.11 + i * 0.047, -0.045 + 0.012 * math.sin(i), 0.018 + i * 0.003),
               rot=(8, -34, -8 + i * 3))
    me.add(cuke_slice(), pos=(-0.04, 0.085, 0.004), rot=(0, 4, 20))
    me.add(cuke_slice(), pos=(0.09, 0.075, 0.006), rot=(-4, -6, 70))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


BASIL, MINT, CORI = rgb("#23852a"), rgb("#3fa32e"), rgb("#63b035")


def sprig(length, col, seed, leaf_len=0.085, leaves=4, sides=4):
    me = Mesh()
    r = rnd(seed)
    path = catmull([(0, 0, 0), (length * 0.45, r.uniform(-.02, .02), 0.03), (length, r.uniform(-.04, .04), 0.045)], 12)
    me.add(tube(path, 0.0065, sides, rgb("#8dbb4a")))
    for i in range(leaves):
        p = path[3 + int(i / leaves * 9)]
        side = 1 if i % 2 else -1
        me.add(leaf(leaf_len * r.uniform(.8, 1.15), leaf_len * 0.62, shade(col, r.uniform(.88, 1.14)), curl=0.18,
                    mat=GLOSS, serr=0.07, n=7), pos=tuple(p), rot=(r.uniform(-20, 20), r.uniform(-22, 5), side * r.uniform(40, 75)))
    for d in (-28, 24, 0):
        me.add(leaf(leaf_len, leaf_len * 0.65, shade(col, 1.08 if d else 1.0), mat=GLOSS, serr=0.07, n=7),
               pos=tuple(path[-1]), rot=(0, -18, d))
    return me


def rau():
    me = Mesh()
    for i, (col, ang, z, ln) in enumerate(((BASIL, 28, 0.0, 0.22), (MINT, -26, 0.006, 0.22), (CORI, 2, 0.02, 0.25),
                                            (BASIL, -6, 0.048, 0.18), (MINT, 16, 0.042, 0.18))):
        me.add(sprig(ln, col, i, 0.095), pos=(-0.17, 0, z), rot=(0, 0, ang))
    band = [Vector((-0.1, math.cos(TAU * k / 20) * 0.045, 0.035 + math.sin(TAU * k / 20) * 0.038)) for k in range(21)]
    me.add(tube(band, 0.014, 7, rgb("#f0b429"), MATTE, 0.8))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


# ---------------------------------------------------------------- rice paper, rolls

def paper_disc(r, z, alpha, seed=0):
    base, line = rgb("#f1e4bd", alpha), rgb("#fffef6", min(1, alpha + 0.2))
    me = Mesh()
    rows = [[me.vert((0, 0, z), base)]]
    seg = 32
    for j in range(1, 10):
        rr = r * j / 9
        row = []
        for i in range(seg):
            a = TAU * i / seg
            wave = 0.0035 * math.sin(a * 5 + j + seed) * (j / 9)
            col = line if (i + j) % 2 == 0 else base
            if j == 9:
                col = rgb("#e9d9ac", min(1, alpha + 0.25))
            row.append(me.vert((math.cos(a) * rr, math.sin(a) * rr, z + wave), col))
        rows.append(row)
    for i in range(seg):
        me.face([rows[0][0], rows[1][i], rows[1][(i + 1) % seg]], CLEAR)
    for a, b in zip(rows[1:], rows[2:]):
        for i in range(seg):
            j = (i + 1) % seg
            me.face([a[i], b[i], b[j], a[j]], CLEAR)
    return me


def banh_trang():
    me = Mesh()
    mat_c, mat_d = rgb("#c99a55"), rgb("#a9783a")
    me.add(lathe([(0, 0, mat_d), (0.205, 0, mat_d), (0.218, 0.012, mat_c), (0.205, 0.022, mat_c), (0, 0.02, mat_d)],
                 40, MATTE, lambda p, c: mix(c, mat_d, 0.5 + math.sin(math.hypot(p[0], p[1]) * 260))))
    for i in range(4):
        me.add(paper_disc(0.195, 0.03 + i * 0.012, 0.75, i), pos=(i * 0.006 - 0.008, 0, 0), rot=(0, 0, i * 17))
    return me


def shrimp_half(seed=0):
    """Flattened cooked prawn half as seen through rice paper."""
    pink, stripe = rgb("#ff8a55"), rgb("#f04a24")
    pts = catmull([(-0.052, -0.008, 0), (-0.018, 0.012, 0), (0.022, 0.012, 0), (0.05, -0.012, 0)], 9)
    return tube(pts, lambda t: 0.026 * (1 - 0.55 * t) + 0.004, 7,
                lambda t, a: stripe if (t * 5) % 1 > 0.62 else mix(pink, rgb("#ffe6d2"), max(0, -math.sin(a))),
                GLOSS, 0.5)


def roll(length=0.27, r=0.052, seed=0):
    """One goi cuon lying along X, base at z = 0."""
    me = Mesh()
    rr = rnd(seed)
    # filling
    for i in range(7):
        a = rr.random() * TAU
        d = rr.random() * r * 0.55
        y, z = math.cos(a) * d, r + math.sin(a) * d - 0.008
        path = [Vector((-length * 0.43, y, z)), Vector((0, y + rr.uniform(-.008, .008), z)),
                Vector((length * 0.43, y, z))]
        me.add(tube(path, 0.011, 5, BUN_COOKED[i % 3]))
    for i, x in enumerate((-0.066, 0.004, 0.072)):
        me.add(shrimp_half(i), pos=(x, -0.003, r * 1.62), rot=(8, 0, 6 if i % 2 else -6), scale=(0.82, 1.1, 1))
    for s in (-1, 1):
        for k in range(2):
            me.add(leaf(0.1, 0.055, BASIL if k % 2 else MINT, mat=GLOSS, serr=0.08, n=6),
                   pos=(s * 0.03, (k - 1) * 0.024, r * (0.55 if k != 1 else 1.25)), rot=(k * 25 - 25, -4, 0 if s > 0 else 180))
    chive = catmull([(-0.02, 0.02, r * 1.5), (0.09, 0.012, r * 1.7), (length * 0.62, 0.028, r * 1.5)], 8)
    me.add(tube(chive, 0.006, 6, rgb("#3f9a2a"), GLOSS))
    # wrapper
    paper, edge = rgb("#fdf4da", 0.25), rgb("#fffaf0", 0.55)
    prof = [(0, -length * 0.49, edge), (r * 0.6, -length / 2, edge), (r * 0.95, -length * 0.46, edge),
            (r * 1.06, -length * 0.36, paper), (r * 1.04, 0, paper), (r * 1.06, length * 0.36, paper),
            (r * 0.95, length * 0.46, edge), (r * 0.6, length / 2, edge), (0, length * 0.49, edge)]
    shell = lathe(prof, 14, CLEAR)
    me.add(shell, pos=(0, 0, r), rot=(0, 90, 0))
    seam = catmull([(-length * 0.4, -r * 0.55, r * 1.88), (0, -r * 0.75, r * 1.78), (length * 0.4, -r * 0.55, r * 1.88)], 10)
    me.add(tube(seam, 0.0035, 4, rgb("#ffffff", 0.45), CLEAR, 0.6))
    z = me.min_z()
    for v in me.v:
        v.z -= z
    return me


def goi_cuon():
    me = Mesh()
    me.add(roll(0.34, 0.056, 1), pos=(0.0, 0.062, 0), rot=(0, 0, 12))
    me.add(roll(0.34, 0.056, 2), pos=(0.012, -0.06, 0), rot=(0, 0, 8))
    return me


# ---------------------------------------------------------------- can, ice

def sua_dac():
    me = Mesh()
    tin, tin2 = rgb("#dfe5e8"), rgb("#98a4ab")
    cream, blue, gold, milk = rgb("#fff1cc"), rgb("#1f6fc4"), rgb("#f2b63a"), rgb("#fffbee")
    prof = [(0, 0, tin2), (0.112, 0, tin2), (0.125, 0.012, tin), (0.119, 0.026, tin), (0.12, 0.03, blue),
            (0.12, 0.07, blue), (0.1202, 0.074, gold), (0.1202, 0.084, gold), (0.12, 0.088, cream),
            (0.12, 0.196, cream), (0.1202, 0.2, gold), (0.1202, 0.21, gold), (0.12, 0.214, blue),
            (0.12, 0.245, blue), (0.119, 0.25, tin), (0.126, 0.264, tin), (0.116, 0.272, tin), (0.108, 0.262, tin2),
            (0.104, 0.255, tin), (0, 0.255, tin)]
    me.add(lathe(prof, 40, GLOSS))
    # milk drop emblem on the front (no brand, no text)
    drop = [(math.sin(t) * 0.04 * (1 - 0.45 * max(0, math.cos(t)) ** 3), math.cos(t) * 0.044 + 0.014 * max(0, math.cos(t)) ** 6)
            for t in (-TAU * i / 28 for i in range(28))]
    emblem = slab(drop, 0.008, [(0.0, milk), (0.55, milk), (0.6, blue), (0.93, blue)], GLOSS)
    me.add(emblem, pos=(0, -0.1185, 0.14), rot=(90, 0, 0))
    # poured milk on the lid with a drip
    me.add(blob(0.052, 0.042, 0.014, nu=18, nv=8, color=milk, mat=GLOSS, bump=0.15, bf=50), pos=(-0.015, -0.03, 0.262))
    drip = catmull([(-0.02, -0.07, 0.268), (-0.024, -0.122, 0.266), (-0.026, -0.128, 0.22), (-0.026, -0.126, 0.19)], 14)
    me.add(tube(drip, lambda t: 0.014 - 0.004 * t + (0.006 if t > 0.85 else 0), 8, milk, GLOSS))
    for x, y in ((0.045, 0.03), (0.02, 0.055)):
        me.add(decal(0.016, rgb("#59656d")), pos=(x, y, 0.256))
    return me


def ice_cube(size=0.085, seed=0, alpha=0.66):
    a, b = rgb("#bfe6fb", alpha), rgb("#f4fdff", min(1, alpha + 0.25))
    h = size / 2
    return blob(h, h, h, 0.3, 0.3, 18, 10,
                lambda x, y, z: mix(a, b, max(0, (abs(x) + abs(y) + abs(z)) - 1.45) * 1.5 + max(0, z) * 0.25),
                CLEAR, 0.05, 30, seed)


def da():
    me = Mesh()
    tray, tray2 = rgb("#3f8fd6"), rgb("#2a69a8")
    me.add(lathe([(0, 0, tray2), (0.17, 0, tray2), (0.2, 0.05, tray), (0.192, 0.062, tray), (0.178, 0.05, tray),
                  (0.16, 0.022, tray2), (0, 0.022, tray2)], 36, GLOSS))
    for i, (x, y, z, rz) in enumerate(((-0.075, 0.03, 0.07, 12), (0.06, 0.055, 0.07, 40), (0.035, -0.07, 0.07, -18),
                                       (-0.065, -0.065, 0.068, 58), (-0.005, 0.0, 0.14, 30), (0.09, -0.01, 0.1, 5))):
        me.add(ice_cube(0.092, i), pos=(x, y, z), rot=(i * 7 - 18, i * 5 - 10, rz))
    return me


# ---------------------------------------------------------------- broths and coffee as items

def ladle(broth, broth2, extras):
    steel, steel2 = rgb("#d5dde2"), rgb("#8d99a1")
    me = lathe([(0, 0, steel2), (0.07, 0.005, steel2), (0.12, 0.045, steel), (0.138, 0.105, steel),
                (0.142, 0.115, steel), (0.13, 0.117, steel), (0.122, 0.095, steel2), (0, 0.095, steel2)], 36, GLOSS)
    me.add(broth_disc(0.128, broth, broth2, 5), pos=(0, 0, 0.104))
    handle = catmull([(0.125, 0.0, 0.11), (0.19, 0.0, 0.16), (0.23, 0.0, 0.25), (0.285, 0.0, 0.265)], 16)
    me.add(tube(handle, 0.017, 8, steel, GLOSS, 0.6))
    me.add(extras, pos=(0, 0, 0.11))
    out = Mesh().add(me, pos=(-0.04, 0, 0), rot=(0, 0, 8))
    return out


def broth_disc(r, centre, edge, rings=14, seed=0, seg=32):
    prof = [(r * (1 - i / rings), 0.004 * math.sin(math.pi * i / rings * 0.5), mix(edge, centre, (i / rings) ** 0.6))
            for i in range(rings)] + [(0, 0.004, centre)]
    return lathe(prof, seg, GLOSS, lambda p, c: mix(c, edge, noise(p[0] + seed, p[1], 0, 28) * 0.7))


def oil_drops(r, count, color, seed, size=0.012):
    me = Mesh()
    rr = rnd(seed)
    for _ in range(count):
        a, d = rr.random() * TAU, math.sqrt(rr.random()) * r
        me.add(decal(size * rr.uniform(0.35, 1.0), color, GLOSS, 6, 0.0025), pos=(math.cos(a) * d, math.sin(a) * d, 0))
    return me


def star_anise():
    me = Mesh()
    c, c2 = rgb("#8a4a22"), rgb("#c5803e")
    for i in range(8):
        me.add(blob(0.026, 0.009, 0.008, nu=10, nv=6, color=c), pos=(math.cos(TAU * i / 8) * 0.022, math.sin(TAU * i / 8) * 0.022, 0), rot=(0, 0, 45 * i))
    me.add(blob(0.01, 0.01, 0.008, nu=10, nv=6, color=c2), pos=(0, 0, 0.006))
    return me


def chili_slice(r=0.022):
    red, flesh, seed_c = rgb("#e52816"), rgb("#ff7a3a"), rgb("#ffe39a")
    me = slab(oval(r, r * 0.92, 10, 0.08, 3), 0.008, [(0.0, flesh), (0.68, red), (0.93, red)], GLOSS)
    for i in range(3):
        me.add(decal(r * 0.14, seed_c, GLOSS, 6, 0.002), pos=(math.cos(i * 2.1) * r * 0.3, math.sin(i * 2.1) * r * 0.3, 0.0085))
    return me


def lemongrass(length=0.2):
    pts = catmull([(-length / 2, 0, 0), (0, 0.012, 0), (length / 2, -0.005, 0)], 12)
    return tube(pts, 0.015, 8, lambda t, a: mix(rgb("#f3efc2"), rgb("#9cbf55"), t * 1.3), MATTE)


def nuoc_pho():
    extra = oil_drops(0.095, 9, rgb("#ffd257"), 4)
    extra.add(star_anise(), pos=(-0.03, 0.02, 0.004))
    stick = [Vector((0.0, -0.075, 0.012)), Vector((0.07, -0.02, 0.016))]
    extra.add(tube(stick, 0.014, 8, rgb("#8b4a20"), MATTE, 0.7, 0.2))
    extra.add(scallion_scatter(6, 0.06, 0.004, 3, 0.7), pos=(0.02, 0.045, 0))
    return ladle(rgb("#f0b43c"), rgb("#c98418"), extra)


def nuoc_hue():
    extra = oil_drops(0.1, 14, rgb("#ff8a14"), 9, 0.016)
    extra.add(lemongrass(0.19), pos=(-0.005, 0.035, 0.008), rot=(0, 0, 24))
    for i, (x, y) in enumerate(((-0.045, -0.035), (0.035, -0.05), (0.055, 0.015))):
        extra.add(chili_slice(0.028), pos=(x, y, 0.004), rot=(i * 6 - 6, 0, i * 30))
    return ladle(rgb("#e8431a"), rgb("#a81c0c"), extra)


def bean():
    me = blob(0.026, 0.019, 0.015, nu=14, nv=8,
              color=lambda x, y, z: rgb("#2c150a") if z > 0.3 and abs(y - 0.12 * math.sin(x * 4)) < 0.14 else rgb("#8a4a22"),
              mat=GLOSS)
    return me


def ca_phe():
    """A small cup of black coffee on a saucer with a few beans."""
    me = Mesh()
    white, foot, blue = rgb("#f6f3ea"), rgb("#cfc8b6"), rgb("#2a62b8")
    me.add(lathe([(0, 0, foot), (0.13, 0, foot), (0.185, 0.022, white), (0.188, 0.03, blue), (0.178, 0.034, blue),
                  (0.11, 0.016, white), (0, 0.016, white)], 36, GLOSS))
    me.add(lathe([(0, 0.018, foot), (0.066, 0.018, foot), (0.095, 0.05, white), (0.11, 0.1, blue),
                  (0.114, 0.118, blue), (0.117, 0.145, white), (0.112, 0.155, white), (0.103, 0.148, white),
                  (0.098, 0.125, white), (0, 0.125, white)], 32, GLOSS))
    surface = lathe([(0.099, 0.128, rgb("#b06a24")), (0.08, 0.132, rgb("#8a4410")), (0.05, 0.134, rgb("#3c1602")),
                     (0, 0.134, rgb("#2a0e00"))], 32, GLOSS)
    me.add(surface)
    handle = catmull([(0.105, 0, 0.13), (0.165, 0, 0.128), (0.163, 0, 0.07), (0.09, 0, 0.055)], 14)
    me.add(tube(handle, 0.015, 8, white, GLOSS))
    r = rnd(2)
    for x, y in ((-0.11, -0.08), (-0.065, -0.122), (0.082, -0.11), (0.135, -0.065), (-0.142, -0.02)):
        me.add(bean(), pos=(x, y, 0.036), rot=(r.uniform(-12, 12), r.uniform(-12, 12), r.uniform(0, 180)), scale=1.2)
    return Mesh().add(me, rot=(0, 0, -15))


ITEMS = {
    "banh_pho_whole_raw": banh_pho_raw,
    "banh_pho_whole_cooked": banh_pho_cooked,
    "banh_pho_whole_burnt": banh_pho_burnt,
    "thit_bo_whole_raw": thit_bo_whole,
    "thit_bo_chopped_raw": thit_bo_chopped,
    "hanh_whole_raw": hanh_whole,
    "hanh_chopped_raw": hanh_chopped,
    "bun_whole_raw": bun_raw,
    "bun_whole_cooked": bun_cooked,
    "bun_whole_burnt": bun_burnt,
    "gio_heo_whole_raw": gio_heo_raw,
    "gio_heo_whole_cooked": gio_heo_cooked,
    "gio_heo_whole_burnt": gio_heo_burnt,
    "cha_whole_raw": cha_whole,
    "cha_chopped_raw": cha_chopped,
    "banh_mi_whole_raw": lambda: banh_mi("raw"),
    "banh_mi_whole_cooked": lambda: banh_mi("cooked"),
    "banh_mi_whole_burnt": lambda: banh_mi("burnt"),
    "pate_whole_raw": pate,
    "dua_leo_whole_raw": dua_leo_whole,
    "dua_leo_chopped_raw": dua_leo_chopped,
    "rau_whole_raw": rau,
    "banh_trang_whole_raw": banh_trang,
    "tom_whole_raw": lambda: tom("raw"),
    "tom_whole_cooked": lambda: tom("cooked"),
    "tom_whole_burnt": lambda: tom("burnt"),
    "sua_dac_whole_raw": sua_dac,
    "da_whole_raw": da,
    "nuoc_pho": nuoc_pho,
    "nuoc_hue": nuoc_hue,
    "ca_phe": ca_phe,
    "goi_cuon": goi_cuon,
}
