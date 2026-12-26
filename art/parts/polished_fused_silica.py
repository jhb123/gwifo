"""
Icon of a polished fused silica substrate, gw-polished-fused-silica
(parts/polished_fused_silica.lua): a clear, pale blue disc with a bright face. Run through
just render-parts polished_fused_silica.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    disc(MAT["silica"], thick=0.7, rim=MAT["silica_rough"])


run(build)
