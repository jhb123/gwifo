"""
Procedural Blender model of the seismometer, gw-seismometer (parts/seismometer.lua): a
broadband seismometer under its insulating bell on a concrete pier, with its cable. It
stands on one tile.

Run through just render-parts seismometer (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    box("pier", (1.0, 1.0, 0.15), (0, 0, 0.075), M["concrete"], bevel=0.02)
    s = sphere("bell", 0.42, (0, 0.05, 0.15), M["silver"])
    s.scale = (1, 1, 1.15)
    ring("bell rim", 0.45, 0.4, 0.06, (0, 0.05, 0.17), M["steel_dark"], verts=48)
    for a in range(3):
        ang = a * 2.1 + 0.4
        cyl("levelling foot", 0.06, 0.08, (0.36 * math.cos(ang), 0.05 + 0.36 * math.sin(ang), 0.19), M["gold"],
            verts=12)
    cyl("running lamp", 0.04, 0.03, (0.18, -0.33, 0.42), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)
    line("cable", [(0.3, 0.2, 0.25), (0.45, 0.45, 0.18), (0.5, 0.75, 0.17)], 0.03, M["cable"], smooth=True)


run(build, tiles=1)
