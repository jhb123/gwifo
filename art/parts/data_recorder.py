"""
Procedural Blender model of the data recorder, gw-data-recorder (prototypes/entities.lua),
where the kilometre detector writes its strain data: a rack of acquisition electronics with a
trace on its display, a pair of tape reels behind a window, and disk units below. It stands
on one tile. It is no part of parts/, but its model is drawn the same way as theirs, so it
lives here; scripts/gallery.lua shows it by hand.

Run through just render-parts data_recorder (art/parts/_kit.py describes the views).
"""

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

# The rack's size: inside a 1x1 building's limits (_kit.limits), 0.35 tiles from the centre.
W_, D_, HT = 1.05, 1.0, 1.95
FRONT = -D_ / 2


def build():
    box("rack", (W_, D_, HT), (0, 0, HT / 2), M["cabinet"], bevel=0.03)
    box("rack top", (W_ + 0.02, D_ + 0.02, 0.06), (0, 0, HT - 0.03), M["cabinet"], bevel=0.015)
    for sx in (-1, 1):
        box("rack post", (0.06, 0.04, HT - 0.1), (sx * (W_ / 2 - 0.05), FRONT - 0.015, HT / 2), M["steel_dark"],
            bevel=0.01)
    # The display, near the top, with the strain trace on it.
    zs = HT - 0.32
    box("display bezel", (0.8, 0.04, 0.38), (0, FRONT - 0.02, zs), M["steel_dark"], bevel=0.015)
    box("display", (0.7, 0.02, 0.29), (0, FRONT - 0.035, zs), M["screen"], bevel=0)
    rnd = random.Random(4)
    pts = []
    for j in range(40):
        t = j / 39
        burst = math.exp(-((t - 0.7) / 0.08) ** 2)
        pts.append((-0.32 + 0.64 * t, FRONT - 0.05, zs + 0.03 * rnd.uniform(-1, 1) + 0.1 * burst * math.sin(j * 2.3)))
    line("display trace", pts, 0.012, M["trace"])
    # The tape unit: two reels behind a window.
    zt = HT - 0.88
    box("tape panel", (0.9, 0.04, 0.6), (0, FRONT - 0.02, zt), M["panel"], bevel=0.015)
    for sx in (-1, 1):
        x = sx * 0.22
        cyl("tape reel", 0.19, 0.03, (x, FRONT - 0.05, zt + 0.04), M["tape"], rot=AXIS_Y, verts=48, bevel=0)
        ring("reel flange", 0.2, 0.15, 0.02, (x, FRONT - 0.07, zt + 0.04), M["steel"], rot=AXIS_Y, verts=48)
        cyl("reel hub", 0.05, 0.04, (x, FRONT - 0.075, zt + 0.04), M["steel"], rot=AXIS_Y, verts=24, bevel=0)
    box("tape head", (0.14, 0.04, 0.08), (0, FRONT - 0.06, zt - 0.2), M["steel"], bevel=0.01)
    # Disk units below, each with its status lamp.
    for i in range(4):
        z = 0.22 + i * 0.17
        box("disk unit", (0.9, 0.04, 0.14), (0, FRONT - 0.02, z), M["steel_dark"], bevel=0.01)
        for k in range(6):
            box("disk slot", (0.1, 0.01, 0.1), (-0.36 + k * 0.13, FRONT - 0.045, z), M["panel"], bevel=0)
        cyl("disk lamp", 0.022, 0.02, (0.4, FRONT - 0.05, z), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)
    box("rack plinth", (W_ - 0.04, D_ - 0.04, 0.08), (0, 0, 0.04), M["steel_dark"], bevel=0.01)
    # The cable from the interferometer, into the top of the rack.
    line("signal cable", [(0.3, 0.2, HT), (0.3, 0.25, HT + 0.18), (0.3, 0.4, HT + 0.05)], 0.04, M["cable"],
         smooth=True)


run(build, tiles=1)
