"""
Procedural Blender model of the output mode cleaner, gw-output-mode-cleaner
(parts/output_mode_cleaner.lua): Advanced LIGO's small bow-tie cavity, four mirrors glued to a
fused silica breadboard, with the beam's path between them and the two readout photodiodes in
their gold housings at its end. It goes in the vertex chamber, so it has only an icon.

Run through just render-parts output_mode_cleaner (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ICON_ONLY = True


def build():
    # The glass breadboard on its steel base plate.
    box("base plate", (3.0, 1.5, 0.12), (0, 0, 0.06), M["steel_dark"], bevel=0.02)
    box("breadboard", (2.7, 1.2, 0.3), (0, 0, 0.27), M["silica"], bevel=0.03)
    z = 0.62
    # The bow-tie: two flat mirrors at the front, two curved ones at the back, the beam
    # crossing between them.
    corners = [(-0.85, -0.35), (0.85, -0.35), (-0.85, 0.35), (0.85, 0.35)]
    for x, y in corners:
        box("mirror mount", (0.26, 0.26, 0.3), (x, y, 0.57), M["steel"], bevel=0.02)
        mirror((x, y, z + 0.08), r=0.15, thick=0.08, axis=math.atan2(-y, -x) + math.pi, cell=False)
    path = [(-0.85, -0.35, z + 0.08), (0.85, -0.35, z + 0.08), (-0.85, 0.35, z + 0.08), (0.85, 0.35, z + 0.08),
            (-0.85, -0.35, z + 0.08)]
    beam(path, 0.035)
    beam([(-1.6, -0.35, z + 0.08), (-0.85, -0.35, z + 0.08)], 0.045)
    # The two readout photodiodes beside the cavity, in gold-plated housings.
    for k, y in enumerate((-0.3, 0.3)):
        box("photodiode housing", (0.34, 0.3, 0.36), (1.25, y, 0.6), M["gold"], bevel=0.03)
        cyl("photodiode window", 0.08, 0.02, (1.08, y, 0.62), M["silica"], rot=AXIS_X, verts=24, bevel=0)
    beam([(0.85, 0.35, z + 0.08), (1.08, 0.3, 0.62)], 0.03)
    # The cables of the photodiodes and the mirrors' actuators.
    line("photodiode cable", [(1.42, -0.3, 0.6), (1.6, -0.4, 0.4), (1.55, -0.65, 0.15)], 0.03, M["cable"], smooth=True)


run(build)
