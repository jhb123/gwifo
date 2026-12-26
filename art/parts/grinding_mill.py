"""
Procedural Blender model of the grinding mill, gw-grinding-mill (parts/grinding_mill.lua): a
ball mill, a lined drum that turns on trunnion bearings and tumbles stone with steel balls
until it is sand. A motor and gearbox drive its girth gear from the east; stone goes in by the
hopper at the north end and sand runs out of the trommel at the south. It stands on three
tiles by three.

Run through just render-parts grinding_mill (art/parts/_kit.py describes the views).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _kit import *  # noqa: E402,F401,F403  (H, M, TX, TY, run, and the shapes of art/icons/kit.py)

MILL = H.gritty("mill paint", (0.18, 0.32, 0.14), roughness=0.45, paint=True, wear=0.6, dirt=0.6)
SAND = H.gritty("sand", (0.62, 0.46, 0.22), roughness=0.95, dirt=0.4, grain=3.0)


def build():
    z = 1.2
    # The drum, along the north-south axis, with its liner bands and end heads.
    cyl("drum", 0.82, 2.6, (0, 0, z), MILL, rot=AXIS_Y, verts=64, bevel=0.02)
    for k in range(6):
        ring("drum band", 0.85, 0.8, 0.07, (0, -1.1 + k * 0.44, z), M["steel_dark"], rot=AXIS_Y, verts=64)
    for s in (-1, 1):
        cyl("drum head", 0.7, 0.2, (0, s * 1.38, z), M["steel"], rot=AXIS_Y, verts=48)
        cyl("trunnion", 0.32, 0.5, (0, s * 1.7, z), M["steel"], rot=AXIS_Y, verts=32)
        box("bearing pedestal", (1.0, 0.45, z - 0.25), (0, s * 1.7, (z - 0.25) / 2), M["concrete"], bevel=0.03)
        box("bearing cap", (0.9, 0.42, 0.3), (0, s * 1.7, z - 0.1), M["steel_dark"], bevel=0.03)
    # The girth gear, and its teeth.
    ring("girth gear", 1.0, 0.82, 0.16, (0, 0.55, z), M["steel_dark"], rot=AXIS_Y, verts=96)
    for k in range(36):
        a = k * math.pi / 18
        box("gear tooth", (0.07, 0.16, 0.07), (1.02 * math.cos(a), 0.55, z + 1.02 * math.sin(a)), M["steel_dark"],
            bevel=0, rot=(0, -a, 0))
    # Motor and gearbox on the east, under a guard.
    box("gearbox", (0.5, 0.6, 0.6), (1.15, 0.55, 0.35), M["frame"], bevel=0.03)
    cyl("motor", 0.26, 0.9, (1.2, -0.35, 0.36), M["blue_paint"], rot=AXIS_Y, verts=32)
    for k in range(5):
        ring("motor fin", 0.28, 0.25, 0.04, (1.2, -0.7 + k * 0.17, 0.36), M["blue_paint"], rot=AXIS_Y, verts=32)
    box("gear guard", (0.35, 0.4, 0.9), (0.98, 0.55, 0.9), M["orange_paint"], bevel=0.03)
    cyl("running lamp", 0.05, 0.04, (1.2, 0.24, 0.66), M["lamp"], verts=12, bevel=0)
    # Feed hopper to the north, on its stand.
    cyl("feed spout", 0.18, 0.4, (0, 1.95, z + 0.2), M["steel"], rot=AXIS_Y, verts=24)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.3, radius2=0.6, depth=0.7, location=(0, 1.95, z + 0.75))
    hopper = bpy.context.active_object
    hopper.name = "hopper"
    hopper.data.materials.append(M["steel"])
    for sx in (-1, 1):
        rod("hopper leg", (sx * 0.35, 1.95, 0), (sx * 0.3, 1.95, z + 0.4), 0.05, M["frame"])
    s = sphere("stone in hopper", 0.38, (0, 1.95, z + 1.05), M["rock"])
    s.scale = (1, 1, 0.3)
    # The trommel and chute to the south, with the sand it spills.
    open_cylinder("trommel", 0.4, 0.5, (0, -1.95, z - 0.05), M["steel_dark"], axis="y")
    box("chute", (0.6, 0.5, 0.12), (0, -2.2, 0.55), M["steel"], bevel=0.02, rot=(math.radians(35), 0, 0))
    s = sphere("sand heap", 0.5, (0, -2.3, 0.0), SAND)
    s.scale = (1, 1, 0.3)


run(build, tiles=3)
