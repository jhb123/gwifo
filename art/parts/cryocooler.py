"""
Procedural Blender model of the cryocooler, gw-cryocooler (parts/cryocooler.lua): a
helium compressor and a pulse-tube cold head on its frame, joined by flexible hoses. It
goes in a cryogenic station, so it has only an icon.

Run through just render-parts cryocooler (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


ICON_ONLY = True


def build():
    box("compressor", (1.5, 1.1, 1.2), (0, 0.9, 0.6), M["white"], bevel=0.05)
    for k in range(6):
        box("compressor vent", (1.0, 0.01, 0.04), (0, 0.345, 0.3 + k * 0.12), M["panel"], bevel=0)
    cyl("running lamp", 0.05, 0.03, (0.55, 0.34, 1.0), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)
    for sx in (-1, 1):
        box("frame leg", (0.08, 0.08, 1.6), (sx * 0.45, -0.7, 0.8), M["frame"], bevel=0.01)
    box("frame top", (1.0, 0.3, 0.1), (0, -0.7, 1.6), M["frame"], bevel=0.01)
    cyl("cold head motor", 0.22, 0.4, (0, -0.7, 1.85), M["cabinet"], verts=32)
    cyl("first stage", 0.18, 0.5, (0, -0.7, 1.3), M["copper"], verts=24)
    cyl("second stage", 0.12, 0.45, (0, -0.7, 0.8), M["gold"], verts=24)
    frost((0, -0.7, 0.75), 0.25, n=10, seed=3)
    for sx in (-1, 1):
        line("helium hose", [(sx * 0.12, -0.7, 2.0), (sx * 0.3, -0.2, 2.1), (sx * 0.35, 0.35, 1.0)], 0.05,
             M["cable"], smooth=True)


run(build, tiles=2)
