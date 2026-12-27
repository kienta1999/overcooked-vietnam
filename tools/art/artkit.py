"""Small mesh kit for the procedural world art.

All coordinates are Godot coordinates: +Y up, +Z front. Every vertex carries an sRGB colour and a
material code in UV.x (read by assets/shaders/world_toon.gdshader). UV.y marks the parts that take
their colour from a cook's seat: 1 the shirt, 2 its darker trim,
3 and 4 two aprons that would look like another seat's shirt and so change outside their own. Output is a .glb with a node tree.
"""
import json
import math
import struct

import numpy as np

MATTE, SATIN, METAL, GLOW, WET = 0, 1, 2, 3, 4


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


class Mesh:
    def __init__(self, pos, nrm, idx, col=None, mat=None):
        self.pos = np.asarray(pos, float).reshape(-1, 3)
        self.nrm = np.asarray(nrm, float).reshape(-1, 3)
        self.idx = np.asarray(idx, int).reshape(-1, 3)
        n = len(self.pos)
        self.col = np.ones((n, 3)) if col is None else col
        self.mat = np.zeros(n) if mat is None else mat
        self.tint = 0.0
        self._orient()

    def _orient(self):
        if not len(self.idx):
            return
        a, b, c = (self.pos[self.idx[:, i]] for i in range(3))
        face = np.cross(b - a, c - a)
        avg = self.nrm[self.idx].sum(axis=1)
        flip = (face * avg).sum(axis=1) < 0
        self.idx[flip] = self.idx[flip][:, [0, 2, 1]]

    def paint(self, colour, mat=MATTE, ao=0.14):
        """Flat colour with a soft darkening toward the bottom of the part (fake occlusion)."""
        c = rgb(colour) if isinstance(colour, str) else np.asarray(colour)
        y = self.pos[:, 1]
        span = max(y.max() - y.min(), 1e-5)
        t = np.clip((y - y.min()) / span, 0, 1)
        shade = 1.0 - ao * (1.0 - t) ** 1.6
        self.col = np.clip(c[None, :] * shade[:, None], 0, 1)
        self.mat = np.full(len(self.pos), float(mat))
        return self

    def seat(self, part=1, mat=MATTE, ao=0.14):
        """Painted white with the same shading; the shader multiplies in the colour that the
        seat's material has for this part (1 shirt, 2 shirt trim, 3 and 4 aprons)."""
        self.paint("#ffffff", mat, ao)
        self.tint = float(part)
        return self

    def move(self, x=0.0, y=0.0, z=0.0):
        self.pos = self.pos + np.array([x, y, z])
        return self

    def scale(self, x, y=None, z=None):
        s = np.array([x, x if y is None else y, x if z is None else z], float)
        self.pos = self.pos * s
        self.nrm = self.nrm / s
        self.nrm /= np.maximum(np.linalg.norm(self.nrm, axis=1), 1e-9)[:, None]
        self._orient()
        return self

    def rot(self, rx=0.0, ry=0.0, rz=0.0):
        """Degrees, applied X then Y then Z around the origin."""
        for axis, a in ((0, rx), (1, ry), (2, rz)):
            if a == 0:
                continue
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            i, j = [(1, 2), (2, 0), (0, 1)][axis]
            for arr in (self.pos, self.nrm):
                u, v = arr[:, i].copy(), arr[:, j].copy()
                arr[:, i] = c * u - s * v
                arr[:, j] = s * u + c * v
        return self


def _grid(rows, cols, wrap=False):
    idx = []
    for r in range(rows - 1):
        for c in range(cols if wrap else cols - 1):
            a, b = r * cols + c, r * cols + (c + 1) % cols
            d, e = a + cols, b + cols
            idx += [(a, b, e), (a, e, d)]
    return idx


def rbox(cx, cy, cz, sx, sy, sz, r=0.04, seg=2):
    """Rounded box centred at (cx, cy, cz)."""
    if r < 0.02:
        seg = 1
    if r < 0.013:
        r = 0.0
    half = np.array([sx, sy, sz]) / 2.0
    r = min(r, half.min() * 0.999)
    inner = half - r
    pos, nrm, idx = [], [], []
    for axis in range(3):
        for sign in (-1, 1):
            u_ax, v_ax = [a for a in range(3) if a != axis]

            def samples(h, i):
                if r <= 1e-5:
                    return [-h, h]
                arc = [math.sin(k / seg * math.pi / 2) for k in range(seg + 1)]
                return [-i - r * a for a in arc[::-1]] + [i + r * a for a in arc]

            us, vs = samples(half[u_ax], inner[u_ax]), samples(half[v_ax], inner[v_ax])
            base = len(pos)
            for v in vs:
                for u in us:
                    p = np.zeros(3)
                    p[axis], p[u_ax], p[v_ax] = sign * half[axis], u, v
                    q = np.clip(p, -inner, inner)
                    d = p - q
                    ln = np.linalg.norm(d)
                    if ln > 1e-9:
                        n = d / ln
                        p = q + n * r
                    else:
                        n = np.zeros(3)
                        n[axis] = sign
                    pos.append(p)
                    nrm.append(n)
            idx += [(a + base, b + base, c + base) for a, b, c in _grid(len(vs), len(us))]
    return Mesh(pos, nrm, idx).move(cx, cy, cz)


def lathe(profile, seg=24, sharp=50.0):
    """Surface of revolution around Y. profile: [(radius, y)] ordered bottom-outside to top to inside."""
    pts = [np.array(p, float) for p in profile]
    seg_n = []
    for a, b in zip(pts, pts[1:]):
        d = b - a
        n = np.array([d[1], -d[0]])
        seg_n.append(n / max(np.linalg.norm(n), 1e-9))
    rings = []  # (radius, y, nr, ny, joins_previous)
    for i, p in enumerate(pts):
        before = seg_n[i - 1] if i > 0 else None
        after = seg_n[i] if i < len(seg_n) else None
        if before is None:
            rings.append((p, after, False))
        elif after is None:
            rings.append((p, before, True))
        elif math.degrees(math.acos(np.clip(before @ after, -1, 1))) > sharp:
            rings.append((p, before, True))
            rings.append((p, after, False))
        else:
            n = before + after
            rings.append((p, n / np.linalg.norm(n), True))
    pos, nrm = [], []
    for p, n, _ in rings:
        for k in range(seg):
            a = 2 * math.pi * k / seg
            s, c = math.sin(a), math.cos(a)
            pos.append((p[0] * s, p[1], p[0] * c))
            nrm.append((n[0] * s, n[1], n[0] * c))
    idx = []
    for r in range(1, len(rings)):
        if not rings[r][2]:
            continue
        for k in range(seg):
            a, b = (r - 1) * seg + k, (r - 1) * seg + (k + 1) % seg
            idx += [(a, b, b + seg), (a, b + seg, a + seg)]
    return Mesh(pos, nrm, idx)


def cyl(cx, cy, cz, r, h, seg=24, bevel=0.015, r_top=None):
    """Capped cylinder (or cone frustum) with soft edges, centred at (cx, cy, cz)."""
    rt = r if r_top is None else r_top
    seg = min(seg, 8 if r < 0.05 else (12 if r < 0.12 else 24))
    b = min(bevel, h * 0.45, r * 0.6, max(rt, 1e-3) * 0.9)
    y0, y1 = -h / 2, h / 2
    prof = [(0, y0), (r - b, y0), (r - b * 0.3, y0 + b * 0.3), (r, y0 + b),
            (rt, y1 - b), (rt - b * 0.3, y1 - b * 0.3), (rt - b, y1), (0, y1)]
    return lathe(prof, seg, sharp=60).move(cx, cy, cz)


def ellipsoid(cx, cy, cz, rx, ry, rz, seg=20, rings=14, lat0=-90, lat1=90):
    # fewer segments on small shapes: nobody sees them and they add up
    big = max(rx, ry, rz)
    if big < 0.03:
        seg, rings = min(seg, 6), min(rings, 4)
    elif big < 0.07:
        seg, rings = min(seg, 8), min(rings, 5)
    elif big < 0.13:
        seg, rings = min(seg, 12), min(rings, 7)
    else:
        seg, rings = min(seg, 22), min(rings, 12)
    pos, nrm = [], []
    for i in range(rings + 1):
        la = math.radians(lat0 + (lat1 - lat0) * i / rings)
        for k in range(seg):
            lo = 2 * math.pi * k / seg
            u = np.array([math.cos(la) * math.sin(lo), math.sin(la), math.cos(la) * math.cos(lo)])
            pos.append(u * (rx, ry, rz))
            n = u / (rx, ry, rz)
            nrm.append(n / np.linalg.norm(n))
    return Mesh(pos, nrm, _grid(rings + 1, seg, wrap=True)).move(cx, cy, cz)


def tube(path, radius, sides=10, caps=True):
    """Round tube along a polyline. radius: float or one value per point."""
    path = [np.array(p, float) for p in path]
    if np.max(radius) < 0.015:
        sides, caps = min(sides, 4), False
    elif np.max(radius) < 0.035:
        sides = min(sides, 6)
    radii = radius if isinstance(radius, (list, tuple)) else [radius] * len(path)
    if caps:
        t0 = path[1] - path[0]
        t0 /= np.linalg.norm(t0)
        t1 = path[-1] - path[-2]
        t1 /= np.linalg.norm(t1)
        head = [(path[0] - t0 * radii[0] * 0.8, radii[0] * 0.3), (path[0] - t0 * radii[0] * 0.5, radii[0] * 0.8)]
        tail = [(path[-1] + t1 * radii[-1] * 0.5, radii[-1] * 0.8), (path[-1] + t1 * radii[-1] * 0.8, radii[-1] * 0.3)]
        path = [h[0] for h in head] + path + [t[0] for t in tail]
        radii = [h[1] for h in head] + list(radii) + [t[1] for t in tail]
    pos, nrm = [], []
    prev = None
    for i, p in enumerate(path):
        t = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        ref = prev if prev is not None else np.array([1.0, 0, 0] if abs(t[0]) < 0.9 else [0, 0, 1.0])
        x = ref - t * (ref @ t)
        x /= np.linalg.norm(x)
        prev = x
        y = np.cross(t, x)
        for k in range(sides):
            a = 2 * math.pi * k / sides
            d = x * math.cos(a) + y * math.sin(a)
            pos.append(p + d * radii[i])
            nrm.append(d)
    return Mesh(pos, nrm, _grid(len(path), sides, wrap=True))


def torus(cx, cy, cz, R, r, seg=28, sides=8, arc=360.0):
    seg = min(seg, max(12, int(R * 70)))
    path = [(R * math.sin(math.radians(arc * k / seg)), 0, R * math.cos(math.radians(arc * k / seg)))
            for k in range(seg + 1)]
    return tube(path, r, sides, caps=arc < 360).move(cx, cy, cz)


def prism(outline, y0, y1):
    """Extruded star-shaped polygon in XZ (fan from centroid), flat shaded."""
    pts = [np.array(p, float) for p in outline]
    c = sum(pts) / len(pts)
    pos, nrm, idx = [], [], []

    def tri(a, b, d, n):
        base = len(pos)
        pos.extend([a, b, d])
        nrm.extend([n, n, n])
        idx.append((base, base + 1, base + 2))

    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        a0, a1 = (a[0], y0, a[1]), (a[0], y1, a[1])
        b0, b1 = (b[0], y0, b[1]), (b[0], y1, b[1])
        tri((c[0], y1, c[1]), a1, b1, (0, 1, 0))
        e = b - a
        n = np.array([e[1], 0, -e[0]])
        n /= np.linalg.norm(n)
        if n @ np.array([(a[0] + b[0]) / 2 - c[0], 0, (a[1] + b[1]) / 2 - c[1]]) < 0:
            n = -n
        tri(a0, b0, b1, n)
        tri(a0, b1, a1, n)
    return Mesh(pos, nrm, idx)


_FONTS = {}


def text(string, size, depth, font_path, bold=0.0):
    """Extruded text in the XY plane facing +Z, centred on the origin."""
    import bpy

    if font_path not in _FONTS:
        _FONTS[font_path] = bpy.data.fonts.load(font_path)
    cu = bpy.data.curves.new("t", "FONT")
    cu.body = string
    cu.font = _FONTS[font_path]
    cu.size = size
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.extrude = depth / 2
    cu.offset = bold * size
    cu.resolution_u = 2
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    me.calc_loop_triangles()
    pos, nrm, idx = [], [], []
    for t in me.loop_triangles:
        base = len(pos)
        # Blender text lies in its XY plane with +Z out: same axes we want.
        pos.extend(tuple(me.vertices[v].co) for v in t.vertices)
        nrm.extend([tuple(t.normal)] * 3)
        idx.append((base, base + 1, base + 2))
    bpy.data.objects.remove(ob)
    return Mesh(pos, nrm, idx)


class Node:
    def __init__(self, name, at=(0, 0, 0), parts=(), children=()):
        self.name, self.at = name, at
        self.parts, self.children = list(parts), list(children)

    def add(self, *meshes):
        self.parts.extend(meshes)
        return self

    def child(self, node):
        self.children.append(node)
        return node


def write_glb(path, root):
    blob = bytearray()
    views, accessors, meshes, nodes = [], [], [], []

    def accessor(arr, ctype, atype, target, minmax=False):
        while len(blob) % 4:
            blob.append(0)
        data = arr.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        blob.extend(data)
        acc = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr), "type": atype}
        if minmax:
            acc["min"], acc["max"] = arr.min(axis=0).tolist(), arr.max(axis=0).tolist()
        accessors.append(acc)
        return len(accessors) - 1

    def emit(node):
        entry = {"name": node.name, "translation": [float(v) for v in node.at]}
        me = len(nodes)
        nodes.append(entry)
        if node.parts:
            pos = np.concatenate([p.pos for p in node.parts]).astype("<f4")
            nrm = np.concatenate([p.nrm for p in node.parts])
            length = np.linalg.norm(nrm, axis=1)
            nrm[length < 1e-6] = (0, 1, 0)
            nrm = (nrm / np.maximum(length, 1e-6)[:, None]).astype("<f4")
            nrm[length < 1e-6] = (0, 1, 0)
            col = np.concatenate([p.col for p in node.parts])
            col = np.concatenate([col, np.ones((len(col), 1))], axis=1).astype("<f4")
            uv = np.zeros((len(pos), 2), "<f4")
            uv[:, 0] = np.concatenate([p.mat for p in node.parts])
            uv[:, 1] = np.concatenate([np.full(len(p.pos), p.tint) for p in node.parts])
            offs, total = [], 0
            for p in node.parts:
                offs.append(p.idx + total)
                total += len(p.pos)
            idx = np.concatenate(offs).astype("<u4")
            # glTF front faces are counter-clockwise, which is what Mesh._orient produces.
            prim = {"attributes": {"POSITION": accessor(pos, 5126, "VEC3", 34962, True),
                                   "NORMAL": accessor(nrm, 5126, "VEC3", 34962),
                                   "COLOR_0": accessor(col, 5126, "VEC4", 34962),
                                   "TEXCOORD_0": accessor(uv, 5126, "VEC2", 34962)},
                    "indices": accessor(idx.reshape(-1), 5125, "SCALAR", 34963)}
            meshes.append({"name": node.name, "primitives": [prim]})
            entry["mesh"] = len(meshes) - 1
        if node.children:
            entry["children"] = [emit(c) for c in node.children]
        return me

    emit(root)
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nodes,
           "meshes": meshes, "accessors": accessors, "bufferViews": views,
           "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    blob += b"\0" * (-len(blob) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    return sum(len(p.idx) for n in _walk(root) for p in n.parts)


def _walk(n):
    yield n
    for c in n.children:
        yield from _walk(c)
