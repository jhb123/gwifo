"""
Procedural Blender model of the kilometre filter cavity, gw-km-filter-cavity
(parts/km_filter_cavity.lua): the filter cavity of filter_cavity.py drawn longer, with blue
chambers and a wider tube, for the lower loss that lets more than 10 dB of squeezing through.
It goes in the vertex chamber, so it has only an icon.

Run through just render-parts km_filter_cavity (art/parts/_kit.py describes the views).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)
from filter_cavity import cavity  # noqa: E402

ICON_ONLY = True


def build():
    cavity(length=3.6, paint=M["blue_paint"], rings=0.5, tube_r=0.36, chamber_r=0.72)


run(build)
