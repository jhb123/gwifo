"""
Icon of a polished sapphire substrate, gw-polished-sapphire (parts/polished_sapphire.lua): a
deep blue disc with a bright face. Run through just render-parts polished_sapphire.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    disc(MAT["sapphire"], thick=0.6, rim=MAT["sapphire_rough"])


run(build)
