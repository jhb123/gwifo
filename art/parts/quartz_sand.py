"""
Icon of quartz sand, gw-quartz-sand (parts/quartz_sand.lua): a heap of pale sand, ground from
stone in the grinding mill. Run through just render-parts quartz_sand.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    pile(MAT["sand"], r=1.1, h=0.85, grains=90, grain_mat=MAT["sand_dark"])


run(build)
