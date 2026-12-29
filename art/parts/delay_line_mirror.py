"""
Procedural Blender model of the delay-line mirror, gw-delay-line-mirror
(parts/delay_line_mirror.lua): the near mirror of an arm's Herriott delay line. The beam comes
in through a hole near its rim, and its spots lie in a ring on the coated face. It is never
placed, so it has only an icon.

Run through just render-parts delay_line_mirror (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ICON_ONLY = True

# The angle that turns a coated face towards the icon camera, which looks from (0.55, -1, 0.75).
FACE = math.atan2(1, -0.55)
THICK, SPOTS, RING = 0.35, 7, 0.52


def build():
    mirror((0, 0, 0), 0.8, THICK, FACE)
    out = Vector((-math.cos(FACE), -math.sin(FACE), 0))   # from the coated face, to the camera
    side, up = Vector((-out.y, out.x, 0)), Vector((0, 0, 1))
    for i in range(SPOTS):
        a = math.pi / 2 + i * 2 * math.pi / SPOTS
        at = out * (THICK / 2 + 0.02) + side * (RING * math.cos(a)) + up * (RING * math.sin(a))
        if i == 0:   # the hole that the beam goes through
            cyl("hole", 0.17, 0.03, tuple(at), M["steel_dark"], rot=facing(FACE), verts=32, bevel=0)
            beam([tuple(at), tuple(at + out * 1.1)], 0.07)
        else:
            sphere("beam spot", 0.11, tuple(at), M["beam"], segments=16)


run(build)
