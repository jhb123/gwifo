"""
Procedural Blender model of the fused silica test mass, gw-fused-silica-test-mass
(parts/fused_silica_test_mass.lua): a cylinder of fused silica with a coated face and the
ears its fibres are welded to. It is never placed, so it has only an icon.

Run through just render-parts fused_silica_test_mass (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.9, 0.75, FACE, cell=False)
    d = (math.cos(FACE), math.sin(FACE))
    for s in (-1, 1):
        box("silica ear", (0.14, 0.3, 0.3), (-d[1] * s * 0.92, d[0] * s * 0.92, 0.25), M["silica"], bevel=0.02,
            rot=(0, 0, FACE))


run(build)
