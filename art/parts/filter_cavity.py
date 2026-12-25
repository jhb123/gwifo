"""
Procedural Blender model of the filter cavity, gw-filter-cavity (parts/filter_cavity.lua): two
small vacuum chambers, one for each of the cavity's mirrors, joined by a length of beam tube cut
open to show the squeezed light inside, the violet band of squeezing on each chamber. It goes
in the vertex chamber, so it has only an icon. The kilometre one (km_filter_cavity.py) builds on
it.

Run through just render-parts filter_cavity (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ICON_ONLY = True


def cavity(length=2.6, paint=None, rings=0.45, tube_r=0.28, chamber_r=0.5):
    """The two mirror chambers at x = -length/2 and length/2, and the tube between them."""
    z = 0.75
    for s in (-1, 1):
        x = s * length / 2
        chamber((x, 0, 0), r=chamber_r, h=2 * chamber_r, mat=paint or M["steel"])
        ring("squeezing band", chamber_r + 0.02, chamber_r - 0.03, 0.12, (x, 0, chamber_r), M["violet_paint"], verts=48)
        cyl("viewport", 0.12, 0.04, (x, -chamber_r, z), M["silica"], rot=AXIS_Y, verts=24, bevel=0)
    # The tube, its front half cut away, and the beam inside it.
    half = length / 2 - chamber_r
    open_cylinder("filter cavity tube", tube_r, 2 * half, (0, 0, z), M["tube"], axis="x")
    for k in range(int(2 * half / rings) + 1):
        x = -half + k * rings
        ring("stiffener", tube_r + 0.04, tube_r - 0.01, 0.05, (x, 0, z), M["steel"], rot=AXIS_X, verts=48)
    beam([(-length / 2, 0, z), (length / 2, 0, z)], 0.07, M["beam_violet"])
    for s in (-1, 1):
        cyl("tube support", 0.06, z - tube_r, (s * half * 0.5, 0.0, (z - tube_r) / 2), M["steel_dark"], verts=16)


def build():
    cavity()


if __name__ == "__main__":
    run(build)
