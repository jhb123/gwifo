"""
Procedural Blender model of the squeezed-light source, gw-squeezer (parts/squeezer.lua): an
optical table under a clear cover, where a crystal turns green light into squeezed light.
It goes in the laser's bay, so it has only an icon.

Run through just render-parts squeezer (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

GLASS = H.material("cover", (0.3, 0.5, 0.9), roughness=0.05, alpha=0.4)


ICON_ONLY = True


def build():
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl("table leg", 0.1, 0.8, (sx * 0.6, sy * 1.15, 0.4), M["steel"], verts=16)
    box("table", (1.5, 2.6, 0.15), (0, 0, 0.88), M["panel"], bevel=0.02)
    z = 1.05
    box("pump laser", (0.4, 0.8, 0.22), (-0.45, 0.7, z + 0.11), M["white"], bevel=0.02)
    beam([(-0.45, 0.3, z + 0.12), (-0.45, -0.2, z + 0.12), (0.1, -0.2, z + 0.12)], 0.03, M["beam_green"])
    box("crystal oven", (0.25, 0.25, 0.2), (0.2, -0.2, z + 0.1), M["copper"], bevel=0.02)
    beam([(0.32, -0.2, z + 0.12), (0.45, -0.2, z + 0.12), (0.45, -1.1, z + 0.12)], 0.03, M["beam_violet"])
    for x, y in ((-0.45, -0.2), (0.45, -0.2)):
        cyl("steering mirror", 0.06, 0.04, (x, y, z + 0.12), M["coating_gold"], rot=(0, math.pi / 2, math.pi / 4),
            verts=16)
    box("cover", (1.45, 2.5, 0.5), (0, 0, z + 0.25), GLASS, bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("cover post", (0.04, 0.04, 0.5), (sx * 0.72, sy * 1.24, z + 0.25), M["silver"], bevel=0)


run(build, tiles=2)
