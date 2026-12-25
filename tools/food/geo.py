"""Small geometry kit for the procedural food models (Blender Z up, front = -Y)."""
import math
import random

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

MATTE, GLOSS, CLEAR = "food_matte", "food_gloss", "food_clear"
MATS = [MATTE, GLOSS, CLEAR]


def rgb(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(4))


def shade(c, k):
    return (min(1, c[0] * k), min(1, c[1] * k), min(1, c[2] * k), c[3])


def noise(x, y, z, f=1.0):
    """Cheap smooth value in about -1..1."""
    x, y, z = x * f, y * f, z * f
    return (math.sin(x * 1.7 + math.sin(y * 2.3)) + math.sin(y * 1.9 + math.sin(z * 2.9 + 1.3))
            + math.sin(z * 2.1 + math.sin(x * 2.7 + 4.1))) / 3.0


class Mesh:
    def __init__(self):
        self.v, self.c, self.f, self.m = [], [], [], []

    def vert(self, p, c):
        self.v.append(Vector(p))
        self.c.append(c)
        return len(self.v) - 1

    def face(self, idx, mat=MATTE):
        self.f.append(list(idx))
        self.m.append(MATS.index(mat))

    def add(self, other, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0, tint=1.0):
        s = scale if isinstance(scale, (tuple, list)) else (scale,) * 3
        m = (Matrix.Translation(pos) @ Matrix.Rotation(math.radians(rot[2]), 4, "Z")
             @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X")
             @ Matrix.Diagonal((*s, 1)))
        base = len(self.v)
        self.v += [m @ v for v in other.v]
        self.c += [shade(c, tint) for c in other.c]
        self.f += [[base + i for i in f] for f in other.f]
        self.m += other.m
        return self

    def min_z(self):
        return min(v.z for v in self.v)

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


def grid(me, rows, mat, close=True):
    """Stitch rows of vertex indices (each the same length) with quads."""
    for a, b in zip(rows, rows[1:]):
        n = len(a)
        for i in range(n if close else n - 1):
            j = (i + 1) % n
            q = [a[i], a[j], b[j], b[i]]
            me.face(q, mat)


def lathe(profile, seg=32, mat=MATTE, color=None, wobble=0.0, seed=0):
    """profile: list of (r, z, colour). Ordered bottom centre -> outward -> up. r == 0 makes a pole."""
    me = Mesh()
    rows = []
    for r, z, col in profile:
        if r <= 1e-6:
            rows.append([me.vert((0, 0, z), col)])
            continue
        row = []
        for i in range(seg):
            a = math.tau * i / seg
            k = 1.0 + wobble * noise(math.cos(a) * 3 + seed, math.sin(a) * 3, z * 20)
            p = (math.cos(a) * r * k, math.sin(a) * r * k, z)
            row.append(me.vert(p, color(p, col) if color else col))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1:
                me.face([a[0], b[j], b[i]], mat)
            elif len(b) == 1:
                me.face([a[i], a[j], b[0]], mat)
            else:
                me.face([a[i], a[j], b[j], b[i]], mat)
    return me


def _pw(v, e):
    return math.copysign(abs(v) ** e, v)


def blob(a, b, c, e1=1.0, e2=1.0, nu=20, nv=12, color=(1, 1, 1, 1), mat=MATTE, bump=0.0, bf=18.0, seed=0.0):
    """Superellipsoid centred on the origin. e < 1 gives boxier shapes. color may be f(x,y,z unit)."""
    me = Mesh()
    rows = []
    for j in range(nv + 1):
        t = -math.pi / 2 + math.pi * j / nv
        ct, st = _pw(math.cos(t), e1), _pw(math.sin(t), e1)
        if j in (0, nv):
            ct = 0.0
        row = []
        count = 1 if j in (0, nv) else nu
        for i in range(count):
            u = math.tau * i / nu
            x, y, z = ct * _pw(math.cos(u), e2), ct * _pw(math.sin(u), e2), st
            k = 1 + bump * noise(x * a + seed, y * b, z * c, bf)
            col = color(x, y, z) if callable(color) else color
            row.append(me.vert((x * a * k, y * b * k, z * c * k), col))
        rows.append(row)
    for p, q in zip(rows, rows[1:]):
        for i in range(nu):
            j = (i + 1) % nu
            if len(p) == 1:
                me.face([p[0], q[j], q[i]], mat)
            elif len(q) == 1:
                me.face([p[i], p[j], q[0]], mat)
            else:
                me.face([p[i], p[j], q[j], q[i]], mat)
    return me


def catmull(pts, n):
    pts = [Vector(p) for p in pts]
    p = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    segs = len(pts) - 1
    for k in range(n + 1):
        u = k / n * segs
        i = min(int(u), segs - 1)
        t = u - i
        p0, p1, p2, p3 = p[i:i + 4]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                          + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    return out


def tube(path, radius, sides=8, color=(1, 1, 1, 1), mat=MATTE, flat=1.0, cap=0.7):
    """Sweep along path. radius: float or f(t). color: rgba or f(t, angle). flat: height / width."""
    me = Mesh()
    n = len(path) - 1
    rows = []
    side = None
    tans = []
    for k in range(n + 1):
        t = k / n
        tan = (path[min(k + 1, n)] - path[max(k - 1, 0)]).normalized()
        tans.append(tan)
        ref = Vector((0, 0, 1)) if abs(tan.z) < 0.93 else Vector((1, 0, 0))
        s = tan.cross(ref).normalized()
        if side is not None:
            proj = side - tan * side.dot(tan)
            if abs(tan.z) >= 0.6 and proj.length > 1e-4:
                s = proj.normalized()
        side = s
        up = s.cross(tan).normalized()
        r = radius(t) if callable(radius) else radius
        row = []
        for i in range(sides):
            a = math.tau * i / sides
            p = path[k] + s * (math.cos(a) * r) + up * (math.sin(a) * r * flat)
            row.append(me.vert(p, color(t, a) if callable(color) else color))
        rows.append(row)
    grid(me, rows, mat)
    for row, k, sign in ((rows[0], 0, -1), (rows[-1], n, 1)):
        r = radius(k / n) if callable(radius) else radius
        col = color(k / n, math.pi / 2) if callable(color) else color
        tip = me.vert(path[k] + tans[k] * (sign * r * cap), col)
        for i in range(sides):
            j = (i + 1) % sides
            me.face([row[j], row[i], tip] if sign < 0 else [row[i], row[j], tip], mat)
    return me


def slab(outline, thick, rings, mat=MATTE, color=None, dome=0.0):
    """Extrude a closed CCW outline [(x,y)] into a soft edged slice.
    rings: list of (scale, colour) from the centre to the rim for the top face."""
    me = Mesh()
    n = len(outline)
    side_col = rings[-1][1]

    def ring(s, z, col):
        out = []
        for i, (x, y) in enumerate(outline):
            p = (x * s, y * s, z)
            out.append(me.vert(p, color(p, col, s) if color else col))
        return out

    rows = [ring(0.02, 0, side_col), ring(0.9, 0, side_col), ring(0.985, thick * 0.16, side_col),
            ring(1.0, thick * 0.5, side_col), ring(0.985, thick * 0.84, side_col)]
    for s, col in reversed(rings):
        s2 = min(s, 0.93)
        rows.append(ring(max(s2, 0.02), thick * (1 + dome * (1 - s2 * s2)), col))
    grid(me, rows, mat)
    me.face(list(reversed(rows[0])), mat)
    me.face(rows[-1], mat)
    return me


def oval(a, b, n=24, wob=0.0, seed=0):
    out = []
    for i in range(n):
        t = math.tau * i / n
        k = 1 + wob * noise(math.cos(t) * 2 + seed, math.sin(t) * 2, seed * 0.7, 1.3)
        out.append((math.cos(t) * a * k, math.sin(t) * b * k))
    return out


def leaf(length, width, color, vein=None, curl=0.25, fold=0.2, mat=MATTE, n=8, serr=0.0, thick=0.004):
    """Leaf pointing +X from the origin."""
    me = Mesh()
    vein = vein or shade(color, 1.35)
    for layer, sign in ((thick, 1), (0.0, -1)):
        rows = []
        for k in range(n + 1):
            t = k / n
            w = width * 0.5 * math.sin(math.pi * min(0.98, max(0.04, t * 0.92 + 0.04))) ** 0.8
            w *= 1 + (serr if k % 2 else -serr)
            row = []
            for j in (-1.0, 0.0, 1.0):
                z = curl * length * t * t + fold * w * abs(j) + layer * (1 - abs(j) * 0.8)
                col = vein if j == 0 else shade(color, 0.92 + 0.16 * t)
                row.append(me.vert((t * length, j * w, z), col if sign > 0 else shade(color, 0.8)))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(2):
                q = [a[i], b[i], b[i + 1], a[i + 1]]
                me.face(q if sign > 0 else list(reversed(q)), mat)
    return me


def decal(r, color, mat=GLOSS, n=10, h=0.003):
    """Tiny flat dome: oil drops, spots, seeds."""
    return lathe([(r, 0, color), (r * 0.7, h * 0.8, color), (0, h, color)], n, mat)


def rnd(seed):
    return random.Random(seed)


# ---------------------------------------------------------------- export

def _ao(me, strength, dist):
    """Soft vertex ambient occlusion against the model itself and the ground."""
    if strength <= 0:
        return
    solid = [f for f, m in zip(me.f, me.m) if MATS[m] != CLEAR]
    if not solid:
        return
    tree = BVHTree.FromPolygons(me.v, solid)
    bm_normals = [Vector((0, 0, 0)) for _ in me.v]
    for f in me.f:
        p0 = me.v[f[0]]
        nrm = Vector((0, 0, 0))
        for i in range(1, len(f) - 1):
            nrm += (me.v[f[i]] - p0).cross(me.v[f[i + 1]] - p0)
        for i in f:
            bm_normals[i] += nrm
    r = rnd(7)
    dirs = []
    while len(dirs) < 20:
        d = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))
        if 0.1 < d.length <= 1:
            dirs.append(d.normalized())
    for i, p in enumerate(me.v):
        n = bm_normals[i]
        if n.length < 1e-12:
            continue
        n.normalize()
        hit = 0.0
        for d in dirs:
            if d.dot(n) < 0:
                d = -d
            o = p + n * 0.002
            loc, _, _, dd = tree.ray_cast(o, d, dist)
            if loc is not None:
                hit += 1 - 0.5 * dd / dist
            elif d.z < -0.05 and 0 < -o.z / d.z < dist:
                hit += 0.6
        k = 1 - strength * min(1, hit / len(dirs) * 1.25)
        c = me.c[i]
        # tint the shadow warm so creases never turn grey
        me.c[i] = (c[0] * (k ** 0.8), c[1] * k, c[2] * (k ** 1.15), c[3])


def export(me, path, ao=0.42, ao_dist=0.07, sharp=58):
    _ao(me, ao, ao_dist)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data = bpy.data.meshes.new("m")
    data.from_pydata(me.v, [], me.f)
    used = sorted(set(me.m))
    for slot in used:
        mat = bpy.data.materials.new(MATS[slot])
        mat.use_nodes = True
        data.materials.append(mat)
    for poly, m in zip(data.polygons, me.m):
        poly.material_index = used.index(m)
        poly.use_smooth = True
    col = data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for i, c in enumerate(me.c):
        col.data[i].color = c
    data.color_attributes.active_color = col
    data.set_sharp_from_angle(angle=math.radians(sharp))
    ob = bpy.data.objects.new("food", data)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_vertex_color="ACTIVE",
                              export_normals=True, export_texcoords=False, export_yup=True,
                              export_materials="EXPORT")
