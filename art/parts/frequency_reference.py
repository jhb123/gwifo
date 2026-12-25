"""
Procedural Blender model of the frequency reference cavity, gw-frequency-reference
(parts/frequency_reference.lua): a cavity of ultra-stable glass in a white thermal enclosure
on its cabinet, to which the laser is locked. It stands on one tile.

Run through just render-parts frequency_reference (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    box("cabinet", (0.95, 1.1, 0.7), (0, 0, 0.35), M["cabinet"], bevel=0.03)
    box("enclosure", (0.9, 1.2, 0.55), (0, 0.05, 0.98), M["white"], bevel=0.05)
    box("enclosure band", (0.92, 0.05, 0.12), (0, -0.56, 0.98), M["blue_paint"], bevel=0.01)
    cyl("cavity window", 0.14, 0.02, (0, -0.565, 1.1), M["silica"], rot=AXIS_Y, verts=24, bevel=0)
    cyl("lock lamp", 0.05, 0.03, (0.3, -0.565, 0.55), M["lamp"], rot=AXIS_Y, verts=16, bevel=0)
    for i in range(3):
        box("cabinet vent", (0.6, 0.01, 0.03), (-0.1, -0.555, 0.2 + i * 0.08), M["panel"], bevel=0)
    line("fibre", [(-0.35, -0.3, 1.25), (-0.4, -0.5, 1.4), (-0.45, -0.7, 0.12)], 0.025, M["orange_paint"],
         smooth=True)


run(build, tiles=1)
