"""
Procedural Blender model of the silicon test mass, gw-silicon-test-mass
(parts/silicon_test_mass.lua): a dark crystal of silicon for a cold mirror. It is never
placed, so it has only an icon.

Run through just render-parts silicon_test_mass (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.85, 0.85, FACE, body=M["silicon"], face=M["silicon"], cell=False)


run(build)
