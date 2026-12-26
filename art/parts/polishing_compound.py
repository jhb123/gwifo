"""
Icon of polishing compound, gw-polishing-compound (parts/polishing_compound.lua): an open tin
of dark red jeweller's rouge, its lid propped beside it. Run through just render-parts polishing_compound.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _optics import *  # noqa: E402,F401,F403

ICON_ONLY = True


def build():
    ring("tin", 0.9, 0.84, 0.8, (0, 0, 0.4), MAT["tin"], verts=64)
    cyl("tin base", 0.9, 0.05, (0, 0, 0.02), MAT["tin"], verts=64)
    ring("tin label", 0.91, 0.88, 0.45, (0, 0, 0.38), MAT["label"], verts=64)
    ring("tin rim", 0.92, 0.82, 0.06, (0, 0, 0.8), MAT["tin"], verts=64)
    s = sphere("rouge in tin", 0.83, (0, 0, 0.68), MAT["rouge"])
    s.scale = (1, 1, 0.2)
    # The lid, propped against the tin.
    cyl("lid", 0.92, 0.08, (0.55, 0.9, 0.7), MAT["tin"], rot=(math.radians(70), 0, math.radians(20)), verts=64)


run(build)
