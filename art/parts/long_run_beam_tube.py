"""
Procedural Blender model of the long-run beam tube, gw-long-run-beam-tube
(parts/long_run_beam_tube.lua): lengths of beam tube made in bulk, with their flanges. It is
placed as a tube and drawn as one, so it has only an icon.

Run through just render-parts long_run_beam_tube (art/parts/_kit.py describes the views).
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
    for k, (x, y) in enumerate(((0, 0), (0.5, 0.7))):
        tube((x - 1.4, y, 0.3 + k * 0.62), (x + 1.4, y, 0.3 + k * 0.62), 0.3, rings=0.5)
        for s in (-1, 1):
            ring("flange", 0.38, 0.26, 0.08, (x + s * 1.4, y, 0.3 + k * 0.62), M["steel_dark"], rot=AXIS_X)


run(build)
