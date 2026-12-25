"""
Procedural Blender model of the high quantum efficiency InGaAs photodetector,
gw-ingaas-photodetector (parts/ingaas_photodetector.lua): the photodetector's upgrade, a black
anodised housing with a gold front plate, its lid cut away to show the InGaAs photodiode on its
cooled mount, the beam going in at the front. It goes in the vertex chamber, so it has only
an icon.

Run through just render-parts ingaas_photodetector (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ICON_ONLY = True

INGAAS = H.material("InGaAs die", (0.5, 0.25, 0.85), metallic=0.5, roughness=0.12)
GOLD_PLATE = H.gritty("gold anodised plate", (0.8, 0.55, 0.12), metallic=0.4, roughness=0.35, dirt=0.1)


def build():
    # The housing, open at the top, so that the diode shows.
    box("housing floor", (1.1, 1.1, 0.12), (0, 0.2, 0.31), M["panel"], bevel=0.02)
    for sx in (-1, 1):
        box("housing side", (0.1, 1.1, 0.5), (sx * 0.5, 0.2, 0.5), M["panel"], bevel=0.02)
    box("housing back", (1.1, 0.1, 0.5), (0, 0.7, 0.5), M["panel"], bevel=0.02)
    box("front plate", (1.12, 0.1, 0.78), (0, -0.35, 0.62), GOLD_PLATE, bevel=0.02)
    # The photodiode: a gold TO can on a copper cooling block, its InGaAs die behind a window.
    box("cooling block", (0.5, 0.45, 0.22), (0, 0.05, 0.48), M["copper"], bevel=0.02)
    cyl("diode can", 0.2, 0.22, (0, 0.05, 0.7), M["gold"], verts=32)
    box("InGaAs die", (0.24, 0.24, 0.04), (0, 0.05, 0.83), INGAAS, bevel=0)
    cyl("diode window ring", 0.21, 0.03, (0, 0.05, 0.82), M["steel"], verts=32, bevel=0)
    # The lens tube on the front plate, and the beam into it.
    cyl("lens tube", 0.22, 0.6, (0, -0.68, 0.62), M["steel_dark"], rot=AXIS_Y, verts=48)
    ring("lens tube ring", 0.26, 0.17, 0.06, (0, -0.97, 0.62), GOLD_PLATE, rot=AXIS_Y, verts=48)
    cyl("lens", 0.17, 0.02, (0, -0.98, 0.62), M["silica"], rot=AXIS_Y, verts=48, bevel=0)
    beam([(0, -2.1, 0.62), (0, -0.98, 0.62)], 0.06)
    # The signal out of the side.
    cyl("connector", 0.1, 0.22, (0.66, 0.2, 0.7), M["gold"], rot=AXIS_X, verts=24)
    line("signal cable", [(0.77, 0.2, 0.7), (1.05, 0.2, 0.65), (1.12, -0.3, 0.3), (0.95, -0.75, 0.08)], 0.06,
         M["cable"], smooth=True)
    rod("post", (0, 0.2, 0.0), (0, 0.2, 0.25), 0.12, M["steel"])
    cyl("post foot", 0.4, 0.06, (0, 0.2, 0.03), M["steel_dark"], verts=32)


run(build)
