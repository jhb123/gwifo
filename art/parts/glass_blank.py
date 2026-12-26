"""
Icon of a glass blank, gw-glass-blank (parts/glass_blank.lua): a thick green disc of cast glass,
its face rough. Run through just render-parts glass_blank.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    rough_disc(MAT["glass_rough"])


run(build)
