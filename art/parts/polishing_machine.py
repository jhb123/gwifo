"""
Procedural Blender model of the polishing machine, gw-polishing-machine
(parts/polishing_machine.lua): a cabinet with a turning lap of pitch on top, a blank riding
on it under a weight, held by an overarm that sweeps it to and fro, a tank that drips rouge
onto the lap, and a control panel at the front. It stands on three tiles by three.

Run through just render-parts polishing_machine (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

PITCH = H.gritty("polishing pitch", (0.12, 0.07, 0.04), roughness=0.3, dirt=0.2)
ROUGE = H.gritty("rouge", (0.62, 0.08, 0.05), roughness=0.8, dirt=0.2)
CABINET = H.gritty("machine cream", (0.72, 0.68, 0.56), roughness=0.45, paint=True, wear=0.5, dirt=0.5)


def build():
    top = 0.95
    box("cabinet", (3.0, 3.8, top), (0, 0, top / 2), CABINET, bevel=0.04)
    box("cabinet plinth", (3.0, 3.8, 0.1), (0, 0, 0.05), M["frame"], bevel=0.02)
    # The lap, its splash ring, and rouge worked into it.
    lx, ly = 0, -0.3
    cyl("lap spindle", 0.3, 0.1, (lx, ly, top + 0.05), M["steel_dark"], verts=32)
    cyl("lap", 1.1, 0.12, (lx, ly, top + 0.16), PITCH, verts=96)
    for k in range(5):
        box("lap groove", (2.1, 0.03, 0.01), (lx, ly - 0.8 + k * 0.4, top + 0.225), M["panel"], bevel=0)
    torus("rouge track", 0.6, 0.06, (lx, ly, top + 0.22), ROUGE, scale=(1, 1, 0.3))
    ring("splash ring", 1.3, 1.24, 0.3, (lx, ly, top + 0.15), M["white"], verts=96)
    # The blank under its weight, and the overarm that holds it.
    wx, wy = 0.3, -0.2
    cyl("blank", 0.42, 0.18, (wx, wy, top + 0.31), M["silica"], verts=64)
    cyl("weight", 0.28, 0.3, (wx, wy, top + 0.55), M["steel_dark"], verts=32)
    rod("spindle", (wx, wy, top + 0.7), (wx, wy, 2.3), 0.05, M["steel"])
    box("column", (0.35, 0.35, 2.4 - top), (-1.1, 1.45, (2.4 + top) / 2), M["frame"], bevel=0.03)
    rod("overarm", (-1.1, 1.45, 2.35), (wx, wy, 2.35), 0.1, M["frame"])
    box("arm head", (0.3, 0.3, 0.3), (wx, wy, 2.35), M["orange_paint"], bevel=0.03)
    # The rouge tank and its drip pipe.
    cyl("rouge tank", 0.3, 0.7, (1.05, 1.45, top + 0.35), M["white"], verts=32)
    s = sphere("rouge in tank", 0.29, (1.05, 1.45, top + 0.72), ROUGE)
    s.scale = (1, 1, 0.2)
    line("drip pipe", [(1.05, 1.45, top + 0.75), (1.05, 0.6, top + 0.9), (0.6, -0.1, top + 0.6)], 0.03, M["steel"])
    # Control panel at the front.
    box("control panel", (0.9, 0.12, 0.5), (-0.85, -1.95, 0.6), M["cabinet"], bevel=0.02, rot=(math.radians(-20), 0, 0))
    box("panel screen", (0.5, 0.02, 0.25), (-0.95, -2.02, 0.63), M["meter"], bevel=0, rot=(math.radians(-20), 0, 0))
    cyl("running lamp", 0.05, 0.03, (-0.5, -2.03, 0.6), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)


run(build, tiles=3)
