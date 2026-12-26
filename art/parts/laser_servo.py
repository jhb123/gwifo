"""
Procedural Blender model of the laser servo, gw-laser-servo (parts/laser_servo.lua): a feedback
circuit board in an open chassis, with chips and op-amps on its traces, and a front panel with
two knobs, for the amplitude and the frequency, a lock lamp and the connectors to the laser.
It goes in the laser's bay, so it has only an icon.

Run through just render-parts laser_servo (art/parts/_kit.py describes the views).
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

BOARD = H.material("circuit board", (0.04, 0.32, 0.12), roughness=0.5)
CHIP = H.material("chip", (0.03, 0.03, 0.035), roughness=0.4)
COPPER = H.material("copper trace", (0.85, 0.55, 0.2), roughness=0.3, metallic=1.0)
GREEN_LAMP = H.glow("lock lamp", (0.2, 1.0, 0.3), 3.0)

ICON_ONLY = True


def build():
    box("chassis", (1.8, 2.2, 0.12), (0, 0, 0.06), M["steel"], bevel=0.02)
    box("board", (1.6, 1.9, 0.06), (0, 0.1, 0.18), BOARD, bevel=0.01)
    for k in range(5):
        box("trace", (1.3, 0.03, 0.01), (0, -0.55 + k * 0.3, 0.215), COPPER, bevel=0)
    for k in range(3):
        box("trace", (0.03, 1.5, 0.01), (-0.5 + k * 0.5, 0.15, 0.215), COPPER, bevel=0)
    for x, y, w, d in ((-0.45, 0.55, 0.45, 0.3), (0.35, 0.55, 0.3, 0.3), (-0.45, -0.1, 0.3, 0.45),
                       (0.35, -0.05, 0.5, 0.35), (0.0, 0.25, 0.22, 0.22)):
        box("chip", (w, d, 0.08), (x, y, 0.25), CHIP, bevel=0.01)
    for x in (-0.6, -0.3, 0.6):
        cyl("capacitor", 0.07, 0.22, (x, 0.85, 0.32), M["blue_paint"], verts=16)
    # The front panel, facing the camera.
    box("front panel", (1.8, 0.1, 0.75), (0, -1.05, 0.42), M["panel"], bevel=0.02)
    for x in (-0.5, 0.05):
        cyl("knob", 0.13, 0.14, (x, -1.16, 0.5), M["steel_dark"], rot=AXIS_Y, verts=24)
        box("knob pointer", (0.03, 0.02, 0.1), (x, -1.24, 0.56), M["white"], bevel=0)
    cyl("lock lamp", 0.06, 0.05, (0.45, -1.12, 0.6), GREEN_LAMP, rot=AXIS_Y, verts=16, bevel=0)
    for x in (0.45, 0.7):
        cyl("connector", 0.06, 0.12, (x, -1.15, 0.28), M["silver"], rot=AXIS_Y, verts=16)


run(build)
