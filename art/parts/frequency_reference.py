"""
Procedural Blender model of the frequency reference cavity, gw-frequency-reference
(parts/frequency_reference.lua): a spacer of ultra-stable glass with a mirror bonded to each
end, inside a small steel vacuum can with a window and its own ion pump, on a breadboard, with
the fibre that brings the laser's light to it. It goes in the laser's bay, so it has only an
icon.

Run through just render-parts frequency_reference (art/parts/_kit.py describes the views).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

ULE = H.material("ultra-stable glass", (0.75, 0.85, 0.95), roughness=0.05, transmission=0.6)
GLASS = H.glow("window light", (0.55, 0.8, 1.0), 1.2)

ICON_ONLY = True


def build():
    box("breadboard", (2.2, 1.5, 0.12), (0, 0, 0.06), M["steel_dark"], bevel=0.02)
    for x in (-0.8, -0.4, 0.0, 0.4, 0.8):
        for y in (-0.5, 0.0, 0.5):
            cyl("tapped hole", 0.03, 0.01, (x, y, 0.125), M["panel"], verts=12, bevel=0)
    # The vacuum can, lying along x, on two V-blocks.
    for x in (-0.55, 0.55):
        box("v-block", (0.22, 0.8, 0.3), (x, 0, 0.27), M["steel"], bevel=0.02)
    cyl("vacuum can", 0.42, 1.7, (0, 0, 0.75), M["steel"], rot=AXIS_X, verts=48)
    for x in (-0.86, 0.86):
        cyl("can flange", 0.47, 0.08, (x, 0, 0.75), M["steel"], rot=AXIS_X, verts=48)
    # A window on the front of the can shows the glass spacer inside.
    cyl("window flange", 0.24, 0.08, (0, -0.42, 0.75), M["steel"], rot=AXIS_Y, verts=32)
    cyl("window", 0.18, 0.02, (0, -0.47, 0.75), GLASS, rot=AXIS_Y, verts=32, bevel=0)
    cyl("spacer", 0.12, 1.2, (0, -0.36, 0.75), ULE, rot=AXIS_X, verts=32)
    # The ion pump that keeps the can's vacuum, on top.
    cyl("pump neck", 0.08, 0.2, (0.45, 0, 1.22), M["steel"], verts=24)
    box("ion pump", (0.42, 0.34, 0.28), (0.45, 0, 1.44), M["blue_paint"], bevel=0.03)
    # The fibre from the laser, into the end flange.
    line("fibre", [(-0.92, -0.2, 0.75), (-1.0, -0.4, 0.5), (-1.05, -0.65, 0.14)], 0.035, M["orange_paint"],
         smooth=True)
    cyl("lock lamp", 0.06, 0.03, (0.75, -0.62, 0.15), M["lamp"], verts=16, bevel=0)


run(build, tiles=1)
