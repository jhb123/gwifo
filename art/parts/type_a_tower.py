"""
Procedural Blender model of the Type-A suspension tower, gw-type-a-tower
(parts/type_a_tower.lua): KAGRA's tall vacuum tower for the 13.5 metre Type-A suspension
that hangs a sapphire mirror, with its work platform and ladder. It goes in a station, so it
has only an icon. art/parts/type_a_tower_damaged.py builds on it.

Run through just render-parts type_a_tower (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


ICON_ONLY = True


def build():
    box("base", (3.0, 4.6, 0.3), (0, 0, 0.15), M["concrete"], bevel=0.03)
    r, h = 1.15, 7.0
    cyl("tower", r, h, (0, 0, 0.3 + h / 2), M["white"], verts=64, bevel=0.02)
    for k in range(1, 7):
        ring("tower flange", r + 0.07, r - 0.05, 0.1, (0, 0, 0.3 + h * k / 7), M["blue_paint"], verts=64)
    s = sphere("tower top", r, (0, 0, 0.3 + h), M["white"])
    s.scale = (1, 1, 0.35)
    z = 2.6
    ring("platform", r + 0.45, r, 0.1, (0, 0, z), M["frame"], verts=64)
    for k in range(16):
        a = k * math.pi / 8
        rod("railing post", ((r + 0.42) * math.cos(a), (r + 0.42) * math.sin(a), z),
            ((r + 0.42) * math.cos(a), (r + 0.42) * math.sin(a), z + 0.7), 0.025, M["orange_paint"])
    torus("railing", r + 0.42, 0.03, (0, 0, z + 0.7), M["orange_paint"])
    for x in (0.45, 0.75):
        rod("ladder rail", (x, -1.45, 0.3), (x, -1.45, z), 0.025, M["frame"])
    for k in range(7):
        rod("ladder rung", (0.45, -1.45, 0.5 + k * 0.3), (0.75, -1.45, 0.5 + k * 0.3), 0.018, M["frame"])
    cyl("viewport", 0.14, 0.05, (-0.4, -r - 0.01, 1.4), M["beam"], rot=AXIS_Y, verts=24, bevel=0)


if __name__ == "__main__":
    run(build, tiles=3)
