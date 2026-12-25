"""
Procedural Blender model of the gamma-ray burst monitor, gw-grb-monitor
(parts/grb_monitor.lua): a satellite with scintillation detectors round its body. It goes
into orbit rather than into the world, so it has only an icon.

Run through just render-parts grb_monitor (art/parts/_kit.py describes the views).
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
    satellite((0, 0, 0), 0.8)
    for x, y in ((-0.25, -0.38), (0.25, -0.38), (0, 0.38)):
        cyl("scintillator", 0.13, 0.12, (x, y, 0.47), M["silver"], verts=24)
        cyl("scintillator face", 0.1, 0.02, (x, y, 0.54), M["beam_violet"], verts=24, bevel=0)


run(build)
