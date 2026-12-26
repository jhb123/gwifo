"""
Icon of a fused silica blank, gw-fused-silica-blank (parts/fused_silica_blank.lua): a frosted
white boule as it leaves the flame. Run through just render-parts fused_silica_blank.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    boule(MAT["silica_rough"], r=0.7, h=1.4, cone=0.3)


run(build)
