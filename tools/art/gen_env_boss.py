"""Builds the scenery of the boss level into assets/models/boss: the old shrine, the banyan, the
stone wall the ogre leans on, torches, the feast drum and offering table, and the moon.
Run: python3 tools/art/gen_env_boss.py
"""
import math
import os
import random

import numpy as np

from artkit import GLOW, MATTE, METAL, SATIN, Node, cyl, ellipsoid, lathe, rbox, text, torus, tube, write_glb
from gen_env import FONT
from gen_env_xv import ball, box, roof

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets/models/boss")

STONE, STONE_D, STONE_L, MOSS = "#8d8a94", "#6d6a78", "#a9a5ad", "#5f7a4a"
RED, RED_D, GOLD, WOOD = "#a8362c", "#6e241f", "#e0a93a", "#6b4330"


def wall():
    """Two metres of old stone parapet: two courses, a capstone and a bit of moss."""
    rnd = random.Random(4)
    parts = [box(0, 0.27, 0, 2.0, 0.54, 0.30, "#57525f", ao=0.3)]
    for row, (y, offset) in enumerate(((0.14, 0.0), (0.40, 0.25))):
        x = -1.0
        first = offset if offset else 0.5
        width = first
        while x < 0.999:
            w = min(width, 1.0 - x)
            tone = rnd.choice((STONE, STONE_D, STONE, STONE_L))
            parts.append(box(x + w / 2, y, 0.012, w - 0.025, 0.235, 0.34, tone, ao=0.25, r=0.045))
            x += w
            width = 0.5
    for i in range(2):
        parts.append(box(-0.5 + i, 0.63, 0, 0.98, 0.14, 0.46, STONE_L, ao=0.2, r=0.04))
    for _ in range(9):
        parts.append(ball(rnd.uniform(-0.95, 0.95), rnd.choice((0.02, 0.52, 0.70)), rnd.uniform(0.12, 0.2),
                          rnd.uniform(0.05, 0.13), 0.03, 0.05, MOSS, ao=0))
    return parts


def wall_post():
    parts = [box(0, 0.45, 0, 0.34, 0.9, 0.42, STONE_D, r=0.05), box(0, 0.95, 0, 0.46, 0.12, 0.54, STONE_L, r=0.04),
             ball(0, 1.12, 0, 0.14, 0.14, 0.14, STONE, seg=12, rings=8)]
    return parts


def shrine():
    """The old village shrine, about 6 wide and 3.2 tall, on a stone platform with three steps."""
    rnd = random.Random(11)
    parts = [box(0, 0.16, -0.45, 6.2, 0.32, 2.1, STONE_D, ao=0.3, r=0.04),
             box(0, 0.33, -0.45, 6.3, 0.05, 2.2, STONE_L, r=0.015)]
    for i in range(3):
        parts.append(box(0, 0.27 - i * 0.11, 0.72 + i * 0.24, 2.6 + i * 0.35, 0.11, 0.28, (STONE_L, STONE, STONE_L)[i],
                         r=0.025))
    # plastered walls with a dark doorway and two lit lattice windows
    parts.append(box(0, 1.15, -0.95, 5.3, 1.6, 0.9, "#8a6152", ao=0.35))
    parts.append(box(0, 0.98, -0.49, 1.35, 1.25, 0.05, "#2a1618"))
    parts.append(box(0, 0.86, -0.47, 1.05, 0.95, 0.03, "#ff9d45", GLOW, ao=0.6))
    for s in (-1, 0, 1):
        parts.append(box(s * 0.5, 0.95, -0.43, 0.07, 1.2, 0.05, RED_D))
    for s in (-1, 1):
        parts.append(box(s * 1.75, 1.1, -0.49, 0.9, 0.7, 0.04, "#3b2020"))
        parts.append(box(s * 1.75, 1.1, -0.47, 0.76, 0.56, 0.03, "#ffb35a", GLOW, ao=0.5))
        for k in range(-2, 3):
            parts.append(box(s * 1.75 + k * 0.17, 1.1, -0.44, 0.05, 0.6, 0.03, RED_D))
        parts.append(box(s * 1.75, 1.1, -0.43, 0.82, 0.05, 0.03, RED_D))
    # four lacquered pillars on stone feet, with gold bands
    for x in (-2.6, -0.95, 0.95, 2.6):
        parts.append(cyl(x, 0.43, 0.3, 0.19, 0.16, 16, 0.03).paint(STONE_L))
        parts.append(cyl(x, 1.25, 0.3, 0.12, 1.55, 16, 0.02).paint(RED, SATIN, ao=0.3))
        for y in (0.62, 1.82):
            parts.append(torus(x, y, 0.3, 0.125, 0.025, seg=18, sides=6).paint(GOLD, METAL, ao=0))
    parts.append(box(0, 2.05, 0.3, 5.6, 0.16, 0.2, RED_D, SATIN))
    parts.append(box(0, 1.93, 0.36, 5.5, 0.05, 0.05, GOLD, METAL))
    # the tiled roof with upturned corners, and a second small one over the ridge
    parts += roof(0, 2.14, -0.45, 6.6, 2.3, 0.72, "#4f5a66", lift=0.42, hip=0.22, ribs=0.24, ridge="#313a45")
    parts.append(box(0, 2.98, -0.45, 2.0, 0.34, 0.5, "#8a6152"))
    parts += roof(0, 3.12, -0.45, 2.8, 1.2, 0.36, "#4f5a66", lift=0.26, hip=0.2, ribs=0.22, ridge="#313a45")
    # ridge ends curl up like dragon tails, a pearl in the middle
    for s in (-1, 1):
        parts.append(tube([(s * 0.95, 3.47, -0.45), (s * 1.2, 3.55, -0.45), (s * 1.27, 3.75, -0.45),
                           (s * 1.12, 3.82, -0.45)], [0.07, 0.065, 0.045, 0.02], 10).paint("#d9b45a", SATIN))
    parts.append(ball(0, 3.62, -0.45, 0.14, 0.14, 0.14, "#ffd76a", GLOW, seg=12, rings=8))
    # moss and fallen tiles: it is an old place
    for _ in range(30):
        parts.append(ball(rnd.uniform(-3.0, 3.0), 0.36, rnd.uniform(-0.2, 0.6), rnd.uniform(0.06, 0.16), 0.025,
                          0.07, MOSS, ao=0))
    return parts


def _leaves(rnd, centre, rx, ry, rz, n, colours):
    parts = []
    for _ in range(n):
        u = np.array([rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)])
        u /= np.linalg.norm(u)
        p = np.array(centre) + u * (rx, ry, rz) * rnd.uniform(0.35, 0.85)
        r = rnd.uniform(0.34, 0.56)
        parts.append(ellipsoid(*p, r, r * 0.72, r, seg=10, rings=7).paint(rnd.choice(colours), ao=0.5))
    return parts


def banyan(seed=3):
    """Cây đa: a thick trunk of twisted stems, hanging roots and a wide dark crown."""
    rnd = random.Random(seed)
    bark, bark_d = "#7c6a5a", "#5d4d43"
    parts = [tube([(0, 0, 0), (0.05, 0.8, 0), (-0.04, 1.6, -0.05), (0.02, 2.4, -0.1)], [0.52, 0.40, 0.36, 0.30], 16)
             .paint(bark, ao=0.3)]
    for k in range(7):
        a = math.tau * k / 7 + 0.3
        x, z = math.cos(a), math.sin(a)
        parts.append(tube([(x * 0.85, 0.0, z * 0.7), (x * 0.45, 0.28, z * 0.4), (x * 0.34, 1.2, z * 0.3),
                           (x * 0.28, 2.1, z * 0.22)], [0.07, 0.12, 0.09, 0.08], 8).paint(rnd.choice((bark, bark_d)), ao=0.25))
    for s, h in ((-1, 2.45), (1, 2.25)):
        parts.append(tube([(0, 1.7, -0.1), (s * 0.8, h, 0.05), (s * 1.6, h + 0.25, 0.1)], [0.22, 0.15, 0.08], 10)
                     .paint(bark_d, ao=0.2))
    greens = ("#3f6b4c", "#35604a", "#4a7a50", "#2f5443")
    parts += _leaves(rnd, (0.0, 2.95, -0.1), 1.7, 0.7, 1.0, 55, greens)
    parts += _leaves(rnd, (-1.45, 2.65, 0.15), 0.8, 0.45, 0.6, 14, greens)
    parts += _leaves(rnd, (1.45, 2.5, 0.15), 0.8, 0.45, 0.6, 14, greens)
    # hanging roots
    for _ in range(26):
        x = rnd.choice((-1, 1)) * rnd.uniform(0.45, 1.9)
        z = rnd.uniform(-0.1, 0.55)
        top = rnd.uniform(2.3, 2.6)
        end = rnd.uniform(0.6, 1.6)
        parts.append(tube([(x, top, z), (x + rnd.uniform(-0.07, 0.07), (top + end) / 2, z + 0.03),
                           (x + rnd.uniform(-0.1, 0.1), end, z + 0.02)], [0.028, 0.02, 0.006], 4)
                     .paint("#a89277", ao=0.1))
    # red ribbons tied to the trunk, as people do
    for y in (0.95, 1.08):
        parts.append(torus(0.01, y, -0.01, 0.43, 0.035, seg=26, sides=5).paint(RED, ao=0))
    return parts


def tree(seed):
    """A dark forest tree for the far edge."""
    rnd = random.Random(seed)
    parts = [cyl(0, 0.55, 0, 0.13, 1.1, 8, 0.01).paint("#4a3f42")]
    parts += _leaves(rnd, (0, 1.45, 0), 0.8, 0.6, 0.6, 14, ("#263f45", "#2b4a47", "#213741"))
    return parts


def torch():
    """Bamboo torch on a stone, the flame is added by the game."""
    parts = [cyl(0, 0.07, 0, 0.17, 0.14, 12, 0.03).paint(STONE_D),
             tube([(0, 0.1, 0), (0, 1.35, 0)], [0.055, 0.045], 8).paint("#a5834a", ao=0.3)]
    for y in (0.5, 0.95):
        parts.append(torus(0, y, 0, 0.055, 0.014, seg=14, sides=5).paint("#7a5c30", ao=0))
    parts.append(lathe([(0.0, 1.32), (0.07, 1.33), (0.15, 1.52), (0.125, 1.53), (0.05, 1.42), (0.0, 1.42)], 14)
                 .paint("#8c6a38", ao=0.2))
    parts.append(ball(0, 1.50, 0, 0.09, 0.05, 0.09, "#ff8a2a", GLOW, seg=10, rings=6))
    return parts


def drum():
    """The big festival drum on its stand."""
    body = lathe([(0.0, -0.45), (0.40, -0.45), (0.52, -0.15), (0.52, 0.15), (0.40, 0.45), (0.0, 0.45)], 28, sharp=40)
    parts = [body.rot(rz=90).paint(RED, SATIN, ao=0.3).move(0, 0.85, 0)]
    for s in (-1, 1):
        parts.append(cyl(0, 0, 0, 0.385, 0.05, 28, 0.015).rot(rz=90).move(s * 0.46, 0.85, 0).paint("#f0ddb0"))
        parts.append(torus(0, 0, 0, 0.41, 0.035, seg=28, sides=6).rot(rz=90).move(s * 0.45, 0.85, 0).paint(GOLD, METAL))
        for z in (-0.3, 0.3):
            parts.append(tube([(s * 0.3, 0.55, z * 0.6), (s * 0.45, 0.0, z)], 0.04, 6).paint(WOOD))
    return parts


def feast_table():
    """Offerings for the village feast: bánh chưng, fruit, a boiled chicken and incense."""
    parts = [box(0, 0.62, 0, 1.9, 0.09, 0.7, RED_D, SATIN, r=0.025),
             box(0, 0.50, 0.33, 1.8, 0.18, 0.03, RED, SATIN), box(0, 0.50, 0.35, 1.7, 0.03, 0.02, GOLD, METAL)]
    for x in (-0.85, 0.85):
        for z in (-0.27, 0.27):
            parts.append(box(x, 0.3, z, 0.08, 0.6, 0.08, WOOD))
    for x, y in ((-0.68, 0.73), (-0.44, 0.73), (-0.56, 0.86)):
        parts.append(box(x, y, 0.0, 0.22, 0.13, 0.22, "#5b8a3e", r=0.02))
        parts.append(box(x, y, 0.0, 0.235, 0.14, 0.03, "#e8d9a0"))
        parts.append(box(x, y, 0.0, 0.03, 0.14, 0.235, "#e8d9a0"))
    for x, z, c in ((0.52, 0.0, "#f4b23c"), (0.7, 0.08, "#e8622f"), (0.68, -0.12, "#8fbf3c"), (0.6, -0.02, "#f4d23c")):
        parts.append(ball(x, 0.76, z, 0.11, 0.1, 0.11, c, SATIN, seg=10, rings=7))
    parts.append(cyl(0.02, 0.69, 0.02, 0.26, 0.04, 18, 0.01).paint("#e8e2d4", SATIN))
    parts.append(ball(0.0, 0.79, 0.0, 0.18, 0.11, 0.13, "#f2c25c", SATIN, seg=14, rings=9))
    parts.append(ball(0.16, 0.86, 0.03, 0.07, 0.07, 0.06, "#f2c25c", SATIN, seg=10, rings=7))
    parts.append(cyl(0.28, 0.73, -0.2, 0.09, 0.14, 14, 0.02).paint(GOLD, METAL))
    for k, dx in enumerate((-0.04, 0.0, 0.04)):
        parts.append(tube([(0.28 + dx, 0.8, -0.2), (0.28 + dx * 2.2, 1.12, -0.2)], 0.007, 4).paint("#c4744a"))
        parts.append(ball(0.28 + dx * 2.2, 1.13, -0.2, 0.018, 0.022, 0.018, "#ff6a2a", GLOW, seg=6, rings=4))
    return parts


def moon():
    """A full moon facing +Z, with the pale patches of the old man under the banyan."""
    parts = [ellipsoid(0, 0, 0, 0.78, 0.78, 0.08, seg=22, rings=12).paint("#a9a687", GLOW, ao=0)]
    for x, y, rx, ry in ((-0.25, 0.18, 0.2, 0.17), (0.2, 0.3, 0.12, 0.1), (0.12, -0.2, 0.26, 0.2),
                         (-0.3, -0.28, 0.1, 0.09), (0.38, 0.02, 0.09, 0.11)):
        parts.append(ellipsoid(x, y, 0.062, rx, ry, 0.03, seg=14, rings=8).paint("#938c6c", GLOW, ao=0))
    return [p.rot(rx=-50) for p in parts]  # square to the camera, so it looks round


MODELS = {"wall": wall, "wall_post": wall_post, "shrine": shrine, "banyan": banyan, "tree0": lambda: tree(1),
          "tree1": lambda: tree(2), "torch": torch, "drum": drum, "feast_table": feast_table, "moon": moon}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in MODELS.items():
        root = Node("Prop")
        root.add(*make())
        print(name, write_glb(f"{OUT}/{name}.glb", root), end="; ")
