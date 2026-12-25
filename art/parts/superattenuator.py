"""
Procedural Blender model of the superattenuator, gw-superattenuator
(parts/superattenuator.lua): Virgo's tall vacuum tower, which holds a chain of filters
above the test mass. It stands on two tiles by two.

Run through just render-parts superattenuator (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    box("base", (1.5, 2.6, 0.3), (0, 0, 0.15), M["concrete"], bevel=0.03)
    h = 5.2
    cyl("tower", 0.78, h, (0, 0, 0.3 + h / 2), M["white"], verts=48, bevel=0.02)
    for k in range(1, 5):
        ring("tower flange", 0.84, 0.74, 0.1, (0, 0, 0.3 + h * k / 5), M["steel_dark"], verts=48)
    s = sphere("tower top", 0.78, (0, 0, 0.3 + h), M["white"])
    s.scale = (1, 1, 0.4)
    cyl("viewport", 0.12, 0.05, (0, -0.79, 1.2), M["beam"], rot=AXIS_Y, verts=24, bevel=0)
    rod("ladder rail", (0.55, -0.62, 0.3), (0.55, -0.62, 4.0), 0.025, M["frame"])
    rod("ladder rail", (0.3, -0.75, 0.3), (0.3, -0.75, 4.0), 0.025, M["frame"])
    for k in range(12):
        rod("ladder rung", (0.3, -0.75, 0.5 + k * 0.3), (0.55, -0.62, 0.5 + k * 0.3), 0.018, M["frame"])


run(build, tiles=2)
