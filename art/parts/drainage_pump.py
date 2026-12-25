"""
Procedural Blender model of the drainage pump, gw-drainage-pump (parts/drainage_pump.lua):
a motor and pump on a skid over a sump in the tunnel floor, with its outlet pipe. It stands
on one tile.

Run through just render-parts drainage_pump (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    box("sump grate", (1.1, 1.1, 0.04), (0, 0, 0.02), M["panel"], bevel=0)
    for k in range(6):
        box("grate bar", (1.1, 0.04, 0.05), (0, -0.45 + k * 0.18, 0.03), M["steel_dark"], bevel=0)
    box("skid", (0.8, 1.2, 0.12), (0, 0, 0.12), M["frame"], bevel=0.02)
    cyl("motor", 0.25, 0.7, (0, 0.2, 0.45), M["blue_paint"], rot=AXIS_Y, verts=32)
    for k in range(5):
        ring("motor fin", 0.27, 0.24, 0.04, (0, -0.05 + k * 0.12, 0.45), M["blue_paint"], rot=AXIS_Y, verts=32)
    cyl("pump casing", 0.3, 0.3, (0, -0.35, 0.45), M["steel"], rot=AXIS_Y, verts=32)
    rod("outlet", (0, -0.35, 0.75), (0, -0.35, 1.1), 0.09, M["steel"])
    rod("outlet run", (0, -0.35, 1.1), (0.45, -0.35, 1.1), 0.09, M["steel"])
    cyl("running lamp", 0.04, 0.03, (0.2, -0.36, 0.25), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)


run(build, tiles=1)
