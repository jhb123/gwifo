"""
Icon of a sputtering target, gw-sputtering-target (parts/sputtering_target.lua): a steel backing
plate with a ring of dark tantala and a disc of white silica, the ion beam's track worn into
them. Run through just render-parts sputtering_target.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True
TANTALA = H.gritty("tantala", (0.25, 0.2, 0.32), metallic=0.4, roughness=0.4, dirt=0.1)


def build():
    cyl("backing plate", 1.0, 0.18, (0, 0, 0.09), M["steel"], verts=64, bevel=0.02)
    for k in range(8):
        a = k * math.pi / 4
        cyl("bolt", 0.05, 0.05, (0.92 * math.cos(a), 0.92 * math.sin(a), 0.2), M["steel_dark"], verts=12)
    ring("tantala ring", 0.82, 0.42, 0.14, (0, 0, 0.25), TANTALA, verts=64)
    cyl("silica disc", 0.4, 0.14, (0, 0, 0.25), MAT["silica_rough"], verts=64, bevel=0.01)
    torus("erosion track", 0.62, 0.05, (0, 0, 0.32), M["coating"])


run(build)
