"""
Icon of a sapphire blank, gw-sapphire-blank (parts/sapphire_blank.lua): a blue single crystal
grown into a pear-shaped boule. Run through just render-parts sapphire_blank.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    boule(MAT["sapphire_rough"], r=0.75, h=1.1, cone=0.6)
    rod("seed rod", (0, 0, 0.8), (0, 0, 1.5), 0.06, M["steel"])


run(build)
