"""
Procedural Blender model of the Pockels cell, gw-pockels-cell (parts/pockels_cell.lua): a black
anodised cylinder on a post holder, with a window at each end that the red laser beam passes
through, and the radio-frequency connector on top that drives its crystal. It goes in the
laser's bay, so it has only an icon.

Run through just render-parts pockels_cell (art/parts/_kit.py describes the views).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ANODISED = H.material("black anodising", (0.04, 0.04, 0.05), roughness=0.35, metallic=0.6)
LABEL = H.material("red band", (0.75, 0.08, 0.06), roughness=0.5)

ICON_ONLY = True


def build():
    z = 1.0
    box("base", (0.9, 1.0, 0.1), (0, 0, 0.05), M["steel_dark"], bevel=0.02)
    cyl("post", 0.12, z - 0.4, (0, 0, 0.1 + (z - 0.4) / 2), M["steel"], verts=24)
    box("v-block", (0.55, 0.5, 0.25), (0, 0, z - 0.32), M["steel_dark"], bevel=0.02)
    cyl("housing", 0.36, 1.6, (0, 0, z), ANODISED, rot=AXIS_Y, verts=64, bevel=0.03)
    for sy in (-1, 1):
        ring("end cap", 0.38, 0.2, 0.08, (0, sy * 0.8, z), M["steel"], rot=AXIS_Y, verts=64)
        cyl("window", 0.2, 0.02, (0, sy * 0.83, z), M["silica"], rot=AXIS_Y, verts=48, bevel=0)
    ring("band", 0.37, 0.355, 0.12, (0, 0.35, z), LABEL, rot=AXIS_Y, verts=64)
    cyl("connector", 0.08, 0.3, (0, -0.1, z + 0.45), M["silver"], verts=24)
    cyl("connector nut", 0.11, 0.08, (0, -0.1, z + 0.38), M["steel"], verts=6)
    beam([(0, 1.4, z), (0, -1.4, z)], 0.05, M["beam"])


run(build)
