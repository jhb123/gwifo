"""
Icon of a polished silicon substrate, gw-polished-silicon (parts/polished_silicon.lua): a dark,
mirror-bright disc. Run through just render-parts polished_silicon.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    disc(MAT["silicon"], thick=0.6, rim=MAT["silicon_rough"])


run(build)
