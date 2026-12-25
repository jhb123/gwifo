"""
Procedural Blender model of the long-run beam tube, gw-long-run-beam-tube
(parts/long_run_beam_tube.lua): lengths of beam tube made in bulk, with their flanges. Cosmic
Explorer's horizon study asks for cheaper vacuum per kilometre: a thinner wall of coated mild
steel in place of stainless, which needs a stiffening ring every quarter tile where the
kilometre tube has one every half tile. Its tubes are ham_chamber.py's, in that style.

Run through just render-parts long_run_beam_tube (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

TUBE_SPRITES = True

# Coated mild steel, a dull green-grey, where the kilometre tube is bare stainless.
COATED = H.gritty("coated mild steel", (0.2, 0.25, 0.23), metallic=0.3, roughness=0.6, paint=True, wear=0.3,
                  streaks=0.3, dirt=0.6)

# The angle that turns a coated face towards the icon camera, which looks from (0.55, -1, 0.75).
FACE = math.atan2(1, -0.55)


def build():
    for k, (x, y) in enumerate(((0, 0), (0.5, 0.7))):
        tube((x - 1.4, y, 0.3 + k * 0.62), (x + 1.4, y, 0.3 + k * 0.62), 0.3, mat=COATED, rings=0.3)
        for s in (-1, 1):
            ring("flange", 0.38, 0.26, 0.08, (x + s * 1.4, y, 0.3 + k * 0.62), M["steel_dark"], rot=AXIS_X)


def tube_style():
    """The kilometre tube's drawing, in coated mild steel with twice the stiffening rings."""
    H.M["tube"] = COATED

    def straight(d):
        h = H.HALF[d]
        rings = (0.0,) if H.PAD < 0 else (-h, -h / 2, 0.0, h / 2, h)
        H.along(d, lambda: (H.tube_run(-H.edge(d), H.edge(d)), [H.stiffener(x) for x in rings]))
        H.support_at(0, 0, H.DIRS[d])

    H.straight = straight


run(build, tube_style=tube_style)
