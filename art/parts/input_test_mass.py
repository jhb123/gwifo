"""
Procedural Blender model of the input test mass, gw-input-test-mass
(parts/input_test_mass.lua): the mirror at the near end of an arm, which the laser passes
through into the arm. It is never placed, so it has only an icon.

Run through just render-parts input_test_mass (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.8, 0.45, FACE, face=M["silica"])
    d = Vector((math.cos(FACE), math.sin(FACE), 0))
    beam([tuple(d * -1.4), tuple(d * 1.4)], 0.08)


run(build)
