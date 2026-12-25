"""
Procedural Blender model of the sapphire test mass, gw-sapphire-test-mass
(parts/sapphire_test_mass.lua): a crystal of sapphire for a cold mirror. It is never placed,
so it has only an icon.

Run through just render-parts sapphire_test_mass (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.85, 0.85, FACE, body=M["sapphire"], face=M["sapphire"], cell=False)


run(build)
