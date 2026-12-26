"""
Icon of lapped fused silica, gw-lapped-fused-silica (parts/lapped_fused_silica.lua): a disc cut
from the annealed boule and lapped flat, its face still frosted, with the faint rings the lap
leaves and no shine yet. Run through just render-parts lapped_fused_silica.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True

MARKS = H.gritty("lap marks", (0.55, 0.62, 0.72), roughness=0.85, dirt=0.05, grain=2.0)


def build():
    rot = facing(FACE)
    cyl("substrate", 0.9, 0.6, (0, 0, 0), MAT["silica_rough"], rot=rot, verts=96, bevel=0.03)
    ring("ground edge", 0.91, 0.84, 0.61, (0, 0, 0), MARKS, rot=rot, verts=96)
    n, _ = (-math.cos(FACE), -math.sin(FACE)), None
    f = 0.3 + 0.004
    for r in (0.25, 0.45, 0.65):
        torus("lap ring", r, 0.018, (n[0] * f, n[1] * f, 0), MARKS, rot=rot)


run(build)
