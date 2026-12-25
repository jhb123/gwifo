"""
Procedural Blender model of the tunnel, gw-tunnel (parts/tunnel.lua): a block of rock with
a concrete-lined tunnel through it. It is laid as a floor tile, so it has only an icon.

Run through just render-parts tunnel (art/parts/_kit.py describes the views).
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
    rock_block(2.0, 2.0, 1.8, z_top=1.8)
    d = Vector((math.cos(FACE), math.sin(FACE), 0))
    o = cyl("tunnel arch", 0.55, 0.05, (0.15, -1.01, 0.75), M["tunnel"], rot=AXIS_Y, verts=32, bevel=0)
    box("tunnel low", (1.1, 0.05, 0.6), (0.15, -1.01, 0.3), M["tunnel"], bevel=0)
    ring("tunnel lining", 0.62, 0.55, 0.06, (0.15, -1.02, 0.75), M["concrete"], rot=AXIS_Y, verts=32)


run(build)
