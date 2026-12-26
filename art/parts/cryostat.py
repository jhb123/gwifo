"""
Procedural Blender model of the cryostat, gw-cryostat (parts/cryostat.lua): the steel
vessel round a cold test mass, with radiation shields inside, on its legs, and a frosted
cold head on top. It goes in a cryogenic station, so it has only an icon.

Run through just render-parts cryostat (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


ICON_ONLY = True


def build():
    for sx in (-1, 1):
        for sy in (-1, 1):
            rod("leg", (sx * 1.0, sy * 1.6, 0), (sx * 0.95, sy * 1.0, 0.8), 0.09, M["frame"])
    r, h = 1.55, 2.3
    cyl("vessel", r, h, (0, 0, 0.8 + h / 2), M["steel"], verts=64, bevel=0.02)
    for z in (0.95, 0.8 + h - 0.15):
        ring("vessel flange", r + 0.08, r - 0.05, 0.12, (0, 0, z), M["steel_dark"], verts=64)
    s = sphere("vessel top", r, (0, 0, 0.8 + h), M["steel"])
    s.scale = (1, 1, 0.3)
    cyl("beam port", 0.35, 0.3, (0, -r - 0.05, 1.9), M["steel"], rot=AXIS_Y, verts=32)
    ring("beam port flange", 0.45, 0.3, 0.08, (0, -r - 0.2, 1.9), M["steel_dark"], rot=AXIS_Y, verts=32)
    top = 0.8 + h + 0.45
    for x in (-0.6, 0.6):
        cyl("cold head", 0.22, 0.8, (x, 0.3, top), M["frost"], verts=32)
        cyl("cold head motor", 0.28, 0.4, (x, 0.3, top + 0.55), M["cabinet"], verts=32)
    frost((0, -0.3, 2.0), 1.2, n=30, seed=4)
    cyl("cold lamp", 0.07, 0.04, (0.9, -r + 0.25, 2.8), M["cold"], rot=AXIS_Y, verts=16, bevel=0)


run(build, tiles=3)
