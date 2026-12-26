"""
Procedural Blender model of the damaged Type-A tower, gw-type-a-tower-damaged: the tower of
art/parts/type_a_tower.py after an earthquake (scripts/detector/underground.lua), leaning,
with its top flange sprung, its railing bent down, its viewport dark, and a red tag. It is
an item only, swapped into a station by the earthquake and repaired by hand, so it has only
an icon.

Run through just render-parts type_a_tower_damaged (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)
import type_a_tower  # noqa: E402


ICON_ONLY = True
TAG = H.material("damage tag", (0.9, 0.08, 0.04), roughness=0.4, emission=(0.9, 0.05, 0.02))


def build():
    before = set(bpy.data.objects)
    type_a_tower.build()
    lean = math.radians(18)
    for o in set(bpy.data.objects) - before:
        if o.name.startswith("base"):
            continue
        if o.name.startswith("viewport"):
            o.data.materials.clear()
            o.data.materials.append(M["frame"])
        if o.name.startswith("railing"):
            # The railing hangs down on the side it leans to.
            o.rotation_euler.x += math.radians(14)
        # Lean the tower about its foot.
        x, y, z = o.location
        o.location = (x + z * math.sin(lean), y, z * math.cos(lean))
        o.rotation_euler.y += lean
    # A warning tag hung on the ladder, and a sprung flange.
    box("damage tag", (0.9, 0.08, 0.6), (0.6, -1.55, 1.4), TAG, bevel=0.03)
    ring("sprung flange", 1.32, 1.05, 0.14, (0.75, 0, 5.4), M["blue_paint"], verts=48)


run(build, tiles=3)
