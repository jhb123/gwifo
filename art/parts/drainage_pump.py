"""
Procedural Blender model of the drainage pump, gw-drainage-pump (parts/drainage_pump.lua):
the pump stands in the tunnel's sump below ground, so all that shows is its access, flush with
the rock: a steel grate over the sump in a concrete collar, the hinged inspection lid of the
pump's shaft beside it, the cap of its rising main, and a running lamp let into the collar.
Nothing stands above 0.1 m, and the script draws it on the ground, where the player walks over
it. It covers one tile. The item's icon shows the pump itself, on its skid over the grate.

Run through just render-parts drainage_pump (art/parts/_kit.py describes the views).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

WET = H.material("sump water", (0.03, 0.06, 0.08), roughness=0.05)


def build():
    w, d = 1.45, 2.1
    box("collar", (w, d, 0.06), (0, 0, 0.03), M["concrete"], bevel=0.02)
    box("sump water", (0.9, 1.0, 0.01), (0, 0.35, 0.055), WET, bevel=0)
    box("grate frame", (1.0, 1.1, 0.03), (0, 0.35, 0.07), M["steel_dark"], bevel=0.005)
    for k in range(9):
        box("grate bar", (0.03, 1.0, 0.03), (-0.4 + k * 0.1, 0.35, 0.08), M["steel"], bevel=0)
    box("inspection lid", (0.9, 0.55, 0.03), (0, -0.55, 0.07), M["blue_paint"], bevel=0.01)
    for k in range(4):
        box("lid tread", (0.8, 0.04, 0.01), (0, -0.73 + k * 0.12, 0.09), M["steel_dark"], bevel=0)
    cyl("rising main cap", 0.1, 0.04, (0.55, -0.85, 0.08), M["steel"], verts=24)
    cyl("running lamp", 0.05, 0.02, (-0.55, -0.88, 0.07), M["lamp"], verts=12, bevel=0)


def icon_build():
    """The item: the pump itself, its motor on a skid over the grate, as it goes down the shaft."""
    build()
    box("skid", (0.8, 1.2, 0.12), (0, 0, 0.16), M["frame"], bevel=0.02)
    cyl("motor", 0.25, 0.7, (0, 0.2, 0.49), M["blue_paint"], rot=AXIS_Y, verts=32)
    for k in range(5):
        ring("motor fin", 0.27, 0.24, 0.04, (0, -0.05 + k * 0.12, 0.49), M["blue_paint"], rot=AXIS_Y, verts=32)
    cyl("pump casing", 0.3, 0.3, (0, -0.35, 0.49), M["steel"], rot=AXIS_Y, verts=32)
    rod("outlet", (0, -0.35, 0.79), (0, -0.35, 1.1), 0.09, M["steel"])


run(build, tiles=1, icon_build=icon_build)
