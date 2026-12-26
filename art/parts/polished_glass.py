"""
Icon of a polished glass substrate, gw-polished-glass (parts/polished_glass.lua): a clear green
disc with a bright face. Run through just render-parts polished_glass.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    disc(MAT["glass"], thick=0.35, rim=MAT["glass_rough"])


run(build)
