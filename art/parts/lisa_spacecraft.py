"""
Procedural Blender model of a LISA spacecraft, gw-lisa-spacecraft (parts/lisa_spacecraft.lua):
a squat drum with a solar top and two telescopes, 60 degrees apart, that point at the other
two spacecraft. It goes into orbit rather than into the world, so it has only an icon.

Run through just render-parts lisa_spacecraft (art/parts/_kit.py describes the views).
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
    cyl("craft body", 0.9, 0.5, (0, 0, 0), M["foil"], verts=16, bevel=0.02)
    cyl("solar top", 0.92, 0.06, (0, 0, 0.28), M["solar"], verts=16, bevel=0)
    for a in (FACE - math.radians(30), FACE + math.radians(30)):
        d = Vector((math.cos(a), math.sin(a), 0))
        rod("telescope", tuple(d * 0.6), tuple(d * 1.3), 0.17, M["silver"])
        beam([tuple(d * 1.3), tuple(d * 2.0)], 0.04)


run(build)
