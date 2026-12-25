"""
Procedural Blender model of the gate valve, gw-gate-valve (parts/gate_valve.lua): a valve
body that stands in a beam tube at the tube's height, its gate worked by the handwheel on
its bonnet, on legs down to the ground. It takes the place of one tile of tube, so it may
reach further to the sides than other buildings, and flanges on all four faces meet the
tube whichever way it runs.

Run through just render-parts gate_valve (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    z = H.LINE_Z
    box("valve body", (1.1, 1.1, 1.25), (0, 0, z), M["blue_paint"], bevel=0.05)
    for axis, (dx, dy) in (("x", (1, 0)), ("x", (-1, 0)), ("y", (0, 1)), ("y", (0, -1))):
        ring("valve flange", H.TUBE_R + 0.09, H.TUBE_R - 0.05, 0.08, (dx * 0.58, dy * 0.58, z), M["steel_dark"],
             rot=AXIS_X if axis == "x" else AXIS_Y, verts=64)
    cyl("bonnet", 0.28, 0.9, (0, 0, z + 1.07), M["blue_paint"], verts=32)
    cyl("stem", 0.05, 0.4, (0, 0, z + 1.7), M["spring"], verts=12)
    torus("handwheel", 0.38, 0.05, (0, 0, z + 1.85), M["red"])
    for a in range(3):
        rod("spoke", (0, 0, z + 1.85), (0.38 * math.cos(a * 2.1), 0.38 * math.sin(a * 2.1), z + 1.85), 0.03, M["red"])
    for sx in (-1, 1):
        box("leg", (0.12, 0.5, z - 0.6), (sx * 0.4, 0, (z - 0.6) / 2), M["frame"], bevel=0.02)


run(build, tiles=1, reach=(0.45, 0.45))
