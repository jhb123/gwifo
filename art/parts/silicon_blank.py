"""
Icon of a silicon blank, gw-silicon-blank (parts/silicon_blank.lua): a grey single-crystal
ingot pulled from the melt, its seed cone at the top. Run through just render-parts silicon_blank.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    o = boule(MAT["silicon_rough"], r=0.6, h=1.8, cone=0.45)
    for k in range(4):
        a = k * math.pi / 2
        rod("growth ridge", (0.6 * math.cos(a), 0.6 * math.sin(a), -0.9), (0.6 * math.cos(a), 0.6 * math.sin(a), 0.9),
            0.03, MAT["silicon"])


run(build)
