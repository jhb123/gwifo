"""
Procedural Blender model of LISA Pathfinder, gw-lisa-pathfinder (parts/lisa_pathfinder.lua):
an octagonal spacecraft with a solar top, a gold test mass showing through a port. It goes
into orbit rather than into the world, so it has only an icon.

Run through just render-parts lisa_pathfinder (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ICON_ONLY = True

# The angle that turns a coated face towards the icon camera, which looks from (0.55, -1, 0.75).
FACE = math.atan2(1, -0.55)


def build():
    cyl("craft body", 1.0, 0.55, (0, 0, 0), M["foil"], verts=8, bevel=0.02)
    cyl("solar top", 1.02, 0.06, (0, 0, 0.3), M["solar"], verts=8, bevel=0)
    d = Vector((math.cos(FACE), math.sin(FACE), 0))
    box("test mass", (0.3, 0.3, 0.3), tuple(d * 0.85), M["gold"], bevel=0.02, rot=(0, 0, FACE))
    cyl("thruster", 0.08, 0.2, tuple(d * -0.2 + Vector((0, 0, -0.35))), M["steel_dark"], verts=12)


run(build)
