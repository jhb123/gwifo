"""
Procedural Blender model of the signal-recycling mirror, gw-signal-recycling-mirror
(parts/signal_recycling_mirror.lua): a mirror with a violet coating in its cell, and the
signal it sends back. It is never placed, so it has only an icon.

Run through just render-parts signal_recycling_mirror (art/parts/_kit.py describes the views).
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
    mirror((0, 0, 0), 0.8, 0.4, FACE, face=M["coating"])
    d = Vector((math.cos(FACE), math.sin(FACE), 0))
    beam([tuple(d * 1.6 + Vector((0, 0, 0.25))), tuple(d * 0.3), tuple(d * 1.6 + Vector((0, 0, -0.25)))], 0.06,
         M["beam_violet"])


run(build)
