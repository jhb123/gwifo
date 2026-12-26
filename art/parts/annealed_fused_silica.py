"""
Icon of annealed fused silica, gw-annealed-fused-silica (parts/annealed_fused_silica.lua): the
frosted boule of a fused silica blank standing on a firebrick setter, still glowing a dull
orange from the annealing furnace. Run through just render-parts annealed_fused_silica.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True

FIREBRICK = H.gritty("firebrick", (0.55, 0.32, 0.18), roughness=0.95, dirt=0.4, grain=2.5)
HOT = H.glow("annealing glow", (1.0, 0.42, 0.08), 2.5)


def build():
    box("setter", (1.9, 1.9, 0.3), (0, 0, -1.0), FIREBRICK, bevel=0.04)
    boule(MAT["silica_rough"], r=0.62, h=1.2, cone=0.0001)
    # The heat still in it, brightest at its foot where it stood on the hearth.
    ring("glow", 0.64, 0.5, 0.35, (0, 0, -0.45), HOT, verts=48)
    torus("glow rim", 0.66, 0.05, (0, 0, -0.62), HOT)


run(build)
