"""
Procedural Blender model of the power-recycling mirror, gw-power-recycling-mirror
(parts/power_recycling_mirror.lua): a mirror with a gold-coloured coating in its cell. It is
never placed, so it has only an icon.

Run through just render-parts power_recycling_mirror (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.8, 0.4, FACE, face=M["coating_gold"])


run(build)
