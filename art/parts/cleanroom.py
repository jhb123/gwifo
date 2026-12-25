"""
Procedural Blender model of the cleanroom, gw-cleanroom (parts/cleanroom.lua): a soft-walled
cleanroom, its frame hung with clear curtains and its roof lined with filter fans, round a
test mass on its stand. It stands on three tiles by three.

Run through just render-parts cleanroom (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

CURTAIN = H.material("curtain", (0.85, 0.95, 1.0), roughness=0.1, alpha=0.25)


def build():
    w, d, h = 3.2, 5.2, 2.5
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("post", (0.1, 0.1, h), (sx * w / 2, sy * d / 2, h / 2), M["white"], bevel=0.01)
    for sy in (-1, 1):
        box("beam", (w, 0.1, 0.1), (0, sy * d / 2, h), M["white"], bevel=0.01)
    for sx in (-1, 1):
        box("beam", (0.1, d, 0.1), (sx * w / 2, 0, h), M["white"], bevel=0.01)
    box("roof", (w, d, 0.06), (0, 0, h + 0.03), M["white"], bevel=0.01)
    for i in range(2):
        for j in range(3):
            x, y = -0.75 + i * 1.5, -1.6 + j * 1.6
            box("filter fan", (1.0, 1.0, 0.3), (x, y, h + 0.2), M["cabinet"], bevel=0.02)
            for k in range(4):
                box("fan grille", (0.8, 0.03, 0.02), (x, y - 0.3 + k * 0.2, h + 0.36), M["panel"], bevel=0)
    # Curtains in strips, with the front ones drawn back.
    for sx in (-1, 1):
        for k in range(10):
            box("curtain strip", (0.02, 0.5, h - 0.4), (sx * w / 2, -d / 2 + 0.3 + k * 0.51, h / 2 + 0.2), CURTAIN,
                bevel=0)
    for k in range(6):
        box("curtain strip", (0.5, 0.02, h - 0.4), (-w / 2 + 0.3 + k * 0.52, d / 2, h / 2 + 0.2), CURTAIN, bevel=0)
    for k in (0, 1, 4, 5):
        box("curtain strip", (0.5, 0.02, h - 0.4), (-w / 2 + 0.3 + k * 0.52, -d / 2, h / 2 + 0.2), CURTAIN, bevel=0)
    cyl("stand", 0.12, 0.9, (0, 0.3, 0.45), M["steel"], verts=16)
    mirror((0, 0.3, 1.25), 0.38, 0.3, FACE_SPRITE, cell=False)
    cyl("lamp", 0.06, 0.04, (0.9, -d / 2 + 0.05, h - 0.2), M["lamp"], rot=AXIS_Y, verts=12, bevel=0)


# A face towards the sprite's camera, to the south.
FACE_SPRITE = math.pi / 2
run(build, tiles=3)
