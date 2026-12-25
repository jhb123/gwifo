"""
Procedural Blender model of the input mode cleaner, gw-mode-cleaner (parts/mode_cleaner.lua):
a small vacuum chamber that holds the triangle of mirrors, on blue isolation piers, with a
viewport that glows with the laser. It goes in the vertex chamber, so it has only an icon.

Run through just render-parts mode_cleaner (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


ICON_ONLY = True


def build():
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("pier", (0.35, 0.5, 0.6), (sx * 0.5, sy * 0.9, 0.3), M["hepi"], bevel=0.03)
    box("deck", (1.4, 2.4, 0.12), (0, 0, 0.66), M["deck"], bevel=0.02)
    chamber((0, 0, 0.72), 0.78, 1.5)
    cyl("viewport", 0.16, 0.06, (0, -0.79, 1.4), M["steel_dark"], rot=AXIS_Y, verts=24)
    cyl("viewport glass", 0.11, 0.07, (0, -0.8, 1.4), M["beam"], rot=AXIS_Y, verts=24,
        bevel=0)
    for z in (1.0, 1.8):
        cyl("port", 0.12, 0.2, (0.45, -0.7, z), M["steel"], rot=AXIS_Y, verts=16)


run(build, tiles=2)
