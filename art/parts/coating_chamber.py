"""
Procedural Blender model of the coating chamber, gw-coating-chamber (parts/coating_chamber.lua):
an ion-beam sputtering chamber, a steel box on a frame with a round door to the south whose
viewport glows with plasma while it works, an ion gun on its west side, a turbo pump on top,
a cryopump behind, and a rack of controls. It stands on three tiles by three.

Run through just render-parts coating_chamber (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)


def build():
    z0, h, w = 0.45, 2.1, 2.6
    zc = z0 + h / 2
    # The frame and the chamber on it.
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("leg", (0.14, 0.14, z0), (sx * 1.1, sy * 1.1, z0 / 2), M["frame"], bevel=0.01)
    box("chamber", (w, w, h), (0, 0, zc), M["steel"], bevel=0.12)
    for k in range(3):
        box("stiffener", (w + 0.04, 0.08, 0.08), (0, -0.9 + k * 0.9, z0 + h), M["steel_dark"], bevel=0.01)
    # The door to the south, with its bolts, hinge and plasma viewport.
    cyl("door", 0.95, 0.16, (0, -w / 2 - 0.08, zc), M["steel"], rot=AXIS_Y, verts=64, bevel=0.02)
    for k in range(20):
        a = k * math.pi / 10
        cyl("door bolt", 0.035, 0.06, (0.88 * math.cos(a), -w / 2 - 0.18, zc + 0.88 * math.sin(a)), M["steel_dark"],
            rot=AXIS_Y, verts=8)
    box("hinge", (0.12, 0.2, 0.9), (-1.0, -w / 2 - 0.1, zc), M["steel_dark"], bevel=0.02)
    cyl("viewport rim", 0.3, 0.06, (0.2, -w / 2 - 0.19, zc + 0.25), M["steel_dark"], rot=AXIS_Y, verts=32)
    cyl("viewport", 0.22, 0.02, (0.2, -w / 2 - 0.23, zc + 0.25), M["beam_violet"], rot=AXIS_Y, verts=32, bevel=0)
    # The ion gun on the west, aimed into the chamber.
    cyl("ion gun", 0.2, 0.35, (-1.45, 0.3, zc + 0.3), M["steel"], rot=AXIS_X, verts=32)
    cyl("ion gun cap", 0.24, 0.08, (-1.6, 0.3, zc + 0.3), M["violet_paint"], rot=AXIS_X, verts=32)
    # Turbo pump on top, cryopump behind.
    cyl("pump flange", 0.38, 0.08, (0.5, 0.4, z0 + h + 0.04), M["steel_dark"], verts=32)
    cyl("turbo pump", 0.3, 0.55, (0.5, 0.4, z0 + h + 0.35), M["white"], verts=32)
    cyl("turbo top", 0.22, 0.12, (0.5, 0.4, z0 + h + 0.68), M["steel"], verts=32)
    cyl("cryopump", 0.32, 0.8, (-0.5, w / 2 + 0.35, zc - 0.2), M["white"], verts=32)
    rod("cryopump neck", (-0.5, w / 2, zc + 0.1), (-0.5, w / 2 + 0.35, zc + 0.1), 0.15, M["steel"])
    # The control rack, north-east, with its lamps.
    box("rack", (0.8, 0.6, 1.9), (0.85, 2.0, 0.95), M["cabinet"], bevel=0.02)
    for k in range(4):
        box("rack unit", (0.7, 0.02, 0.25), (0.85, 1.69, 0.5 + k * 0.38), M["panel"], bevel=0)
        cyl("rack lamp", 0.03, 0.02, (1.1, 1.68, 0.5 + k * 0.38), M["lamp"], rot=AXIS_Y, verts=10, bevel=0)
    line("gas line", [(0.85, 1.7, 1.9), (0.85, 1.4, 2.4), (-0.3, 0.6, z0 + h + 0.05)], 0.03, M["copper"])


run(build, tiles=3)
