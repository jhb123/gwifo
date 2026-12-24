"""
Procedural Blender model of a Weber bar, the gw-weber-bar machine (0.6), for the mod's
game art. After Weber, Phys. Rev. Lett. 22, 1320 (1969): an aluminium cylinder 153 cm long
and 66 cm across, about 1.4 tonnes, ringing at 1661 Hz, hung by a single wire round its
middle from a frame that stands on stacks of steel and rubber, which filter the ground's
vibration. Piezoelectric crystals bonded round the bar's waist turn its strain into a
voltage, and an amplifier writes it to a strip-chart recorder.
The vacuum tank round the bar is left off, so that the game shows the bar itself.

Run through just render-parts, or one view at a time:
  blender -b -P art/parts/weber_bar.py -- --view sprite --out OUT

Views:
  sprite        the bar on its 3x3 footprint. Writes OUT-main.png, OUT-shadow.png,
                OUT-glow.png (the recorder's lamp and the amplifier's meter) and OUT.json,
                as the chamber views do; make_sprites.py turns them into game sprites.
  icon          a 3/4 view for the item icon, OUT.png.

The game draws the bar 1.8 times its size, 2.75 m long, so that it fills its footprint
and its frame still keeps clear of a player beside it (check_footprint). Units
are metres, z up, floor at z = 0, and the bar's axis runs east to west, with the front
of the recorder to the south, towards the player.

art/icons/icons.py imports this module for the technology icons of the prologue, so it
renders nothing unless it is run itself.
"""

import math
import os
import random
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ham-chamber"))
import ham_chamber as H  # noqa: E402  (builds the materials and reads the arguments)

TX, TY = H.TILE_X, H.TILE_Y
box, cyl, ring = H.box, H.cyl, H.ring
AXIS_X = (0, math.pi / 2, 0)
AXIS_Y = (math.pi / 2, 0, 0)
SCALE = 1.8                 # the game's drawing scale
# Half the side of the collision box, in tiles, as for an assembling machine. The player can
# walk up to it, so everything that stands up stays inside it (check_footprint). The game
# draws the whole machine over a player who stands beside its north half, so a tall part
# near a side would seem to pass in front of them: tall parts keep within SIDE of the
# centre from east to west, clear of a player at the side.
BOX = 1.2
SIDE = 1.05
BAR_L = 1.53 * SCALE        # Weber 1969
BAR_R = 0.33 * SCALE

M = dict(H.M)
M.update({
    "aluminium": H.gritty("machined aluminium", (0.78, 0.78, 0.8), metallic=1.0, roughness=0.42, dirt=0.15,
                          grain=0.4),
    "frame": H.gritty("frame paint", (0.13, 0.2, 0.21), roughness=0.45, paint=True, wear=0.5, dirt=0.5),
    "piezo": H.gritty("piezoelectric ceramic", (0.12, 0.12, 0.13), roughness=0.6, dirt=0.2),
    "electrode": H.gritty("silver electrode", (0.85, 0.82, 0.72), metallic=1.0, roughness=0.3, dirt=0.1),
    "wire": H.material("suspension wire", (0.7, 0.7, 0.72), metallic=1.0, roughness=0.3),
    "cable": H.gritty("cable", (0.02, 0.02, 0.02), roughness=0.7, dirt=0.3),
    "cabinet": H.gritty("instrument grey", (0.32, 0.33, 0.33), roughness=0.5, paint=True, wear=0.4, dirt=0.4),
    "panel": H.gritty("panel black", (0.03, 0.03, 0.035), roughness=0.45, dirt=0.2),
    "paper": H.material("chart paper", (0.85, 0.82, 0.7), roughness=0.8),
    "ink": H.material("chart ink", (0.5, 0.03, 0.03), roughness=0.6),
    "knob": H.material("knob", (0.05, 0.05, 0.05), roughness=0.4),
    "lamp": H.glow("running lamp", (0.2, 1.0, 0.3), 2.5),
    "meter": H.glow("meter face", (1.0, 0.75, 0.35), 0.8),
})


def wire_path(name, points, r, mat, smooth=False):
    """A thin round line through points."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = r
    curve.bevel_resolution = 3
    curve.use_fill_caps = True
    spline = curve.splines.new("NURBS" if smooth else "POLY")
    spline.points.add(len(points) - 1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    if smooth:
        spline.order_u = 3
        spline.use_endpoint_u = True
        spline.resolution_u = 16
    o = bpy.data.objects.new(name, curve)
    H.link(o)
    o.data.materials.append(mat)
    return o


def stack(x, y, z0, layers=4, w=0.32):
    """An isolation stack: steel blocks on rubber pads, narrowing upwards. Returns its top."""
    z = z0
    for i in range(layers):
        rubber, steel = 0.05, 0.09
        k = 1 - 0.06 * i
        box("stack rubber", (w * k * 0.9, w * k * 0.9, rubber), (x, y, z + rubber / 2), M["rubber"], bevel=0.01)
        z += rubber
        box("stack steel", (w * k, w * k, steel), (x, y, z + steel / 2), M["steel_dark"], bevel=0.008)
        z += steel
    return z


def bar(cx=0.0, cy=0.0, cz=None, crystals=True):
    """The aluminium bar along x with its band of crystals. Returns the axis height."""
    cz = cz if cz is not None else 1.35
    cyl("bar", BAR_R, BAR_L, (cx, cy, cz), M["aluminium"], rot=AXIS_X, verts=96, bevel=0.01)
    for sx in (-1, 1):
        ring("bar end chamfer", BAR_R - 0.01, BAR_R - 0.08, 0.02, (cx + sx * BAR_L / 2, cy, cz), M["aluminium"],
             rot=AXIS_X, verts=96)
        cyl("bar end centre", 0.05, 0.02, (cx + sx * BAR_L / 2, cy, cz), M["steel_dark"], rot=AXIS_X, verts=24)
    if crystals:
        # Two rows of crystals either side of the wire, each tile with a silver electrode
        # and a lead to a ring of solder tags.
        n = 18
        for row in (-0.22, 0.22):
            for i in range(n):
                a = 2 * math.pi * (i + 0.5 * (row > 0)) / n
                y, z = cy + BAR_R * math.cos(a), cz + BAR_R * math.sin(a)
                rot = (a - math.pi / 2, 0, 0)
                box("crystal", (0.16, 0.13, 0.03), (cx + row * SCALE, y, z), M["piezo"], bevel=0.004, rot=rot)
                box("electrode", (0.12, 0.09, 0.006), (cx + row * SCALE, cy + (BAR_R + 0.017) * math.cos(a),
                                                        cz + (BAR_R + 0.017) * math.sin(a)), M["electrode"],
                    bevel=0, rot=rot)
        for row in (-0.1, 0.1):
            ring("solder ring", BAR_R + 0.012, BAR_R - 0.01, 0.02, (cx + row * SCALE, cy, cz), M["electrode"],
                 rot=AXIS_X, verts=96)
    return cz


def suspension(cx, cy, cz, top):
    """The wire loop round the bar's middle, hung from a clamp at height top."""
    for dx in (-0.035, 0.035):
        pts = [(cx + dx, cy - BAR_R - 0.006, top)]
        for i in range(25):
            a = math.pi + math.pi * i / 24      # under the bar, from the south side to the north
            pts.append((cx + dx, cy + (BAR_R + 0.006) * math.cos(a), cz + (BAR_R + 0.006) * math.sin(a)))
        pts.append((cx + dx, cy + BAR_R + 0.006, top))
        wire_path("suspension wire", pts, 0.008, M["wire"])


def frame(cy=0.0, top=2.5):
    """The portal frame over the bar on its four stacks, with the clamp for the wire.
    Returns the height of the clamp's underside."""
    fx, fy = 1.5, 1.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            z = stack(sx * fx, cy + sy * fy, 0.0)
            box("frame foot", (0.36, 0.36, 0.04), (sx * fx, cy + sy * fy, z + 0.02), M["frame"], bevel=0.01)
            box("frame post", (0.16, 0.16, top - z), (sx * fx, cy + sy * fy, (top + z) / 2), M["frame"], bevel=0.012)
        box("frame side beam", (0.18, 2 * fy + 0.16, 0.18), (sx * fx, cy, top), M["frame"], bevel=0.012)
        # Diagonal braces in the side frames.
        for sy in (-1, 1):
            length = math.hypot(fy, 0.9)
            box("frame brace", (0.08, length, 0.06), (sx * fx, cy + sy * fy / 2, top - 0.45), M["frame"],
                bevel=0.006, rot=(sy * math.atan2(0.9, fy), 0, 0))
    box("frame top beam", (2 * fx + 0.18, 0.2, 0.2), (0, cy, top + 0.12), M["frame"], bevel=0.012)
    box("wire clamp", (0.22, 2 * BAR_R + 0.2, 0.1), (0, cy, top - 0.03), M["steel_dark"], bevel=0.01)
    for sy in (-1, 1):
        cyl("wire clamp screw", 0.025, 0.12, (0, cy + sy * (BAR_R + 0.07), top + 0.03), M["spring"], verts=12)
    return top - 0.08


def recorder(x, y):
    """The amplifier and strip-chart recorder on their cabinet, front to the south."""
    w, d, h = 1.1, 0.7, 1.15
    z0 = 0.0
    box("cabinet", (w, d, h), (x, y, z0 + h / 2), M["cabinet"], bevel=0.02)
    box("cabinet plinth", (w + 0.04, d + 0.04, 0.06), (x, y, z0 + 0.03), M["panel"], bevel=0.01)
    front = y - d / 2
    # The recorder: a sloping desk on top with the paper running under a pen.
    box("recorder desk", (w - 0.08, d - 0.1, 0.18), (x, y + 0.02, z0 + h + 0.09), M["panel"], bevel=0.015,
        rot=(math.radians(-14), 0, 0))
    box("chart paper", (w - 0.26, 0.42, 0.01), (x, y - 0.02, z0 + h + 0.19), M["paper"], bevel=0,
        rot=(math.radians(-14), 0, 0))
    # The trace: a noisy line with a burst in it, drawn as short ink strokes.
    rnd = random.Random(1969)
    n = 40
    prev = None
    for i in range(n + 1):
        t = i / n
        burst = math.exp(-((t - 0.62) / 0.05) ** 2)
        off = (rnd.uniform(-1, 1) * 0.02 + burst * 0.09 * math.sin(i * 2.4))
        p = (x - (w - 0.32) / 2 + t * (w - 0.32), off)
        if prev:
            mx, my = (p[0] + prev[0]) / 2, (p[1] + prev[1]) / 2
            length = math.hypot(p[0] - prev[0], p[1] - prev[1])
            ang = math.atan2(p[1] - prev[1], p[0] - prev[0])
            ys = y - 0.02 + my * math.cos(math.radians(14))
            zs = z0 + h + 0.196 + my * math.sin(math.radians(14))
            box("chart trace", (length + 0.004, 0.008, 0.004), (mx, ys, zs), M["ink"], bevel=0,
                rot=(math.radians(-14), 0, ang))
        prev = p
    cyl("chart roll", 0.05, w - 0.22, (x, y + 0.2, z0 + h + 0.24), M["paper"], rot=AXIS_X, verts=24)
    # The amplifier's front: a meter, knobs, and the running lamp.
    box("meter bezel", (0.3, 0.02, 0.22), (x - 0.25, front - 0.01, z0 + h - 0.25), M["panel"], bevel=0.005)
    box("meter face", (0.24, 0.01, 0.15), (x - 0.25, front - 0.021, z0 + h - 0.24), M["meter"], bevel=0)
    for i in range(3):
        cyl("knob", 0.04, 0.04, (x + 0.08 + i * 0.13, front - 0.02, z0 + h - 0.25), M["knob"], rot=AXIS_Y, verts=16)
    cyl("running lamp", 0.035, 0.03, (x + 0.42, front - 0.015, z0 + h - 0.1), M["lamp"], rot=AXIS_Y, verts=16,
        bevel=0)
    for i in range(4):
        box("cabinet vent", (w - 0.3, 0.01, 0.025), (x, front - 0.005, z0 + 0.25 + i * 0.08), M["panel"], bevel=0)
    return (x - w / 2 + 0.1, y - 0.1, z0 + 0.5)


def build_weber():
    """The whole machine on a 3x3 footprint. It stands on the ground with no plinth: the
    game draws the machine over a player north of its centre, so a plinth would cover
    their feet."""
    cy = -0.3
    clamp = frame(cy)
    cz = bar(0, cy, 1.4)
    suspension(0, cy, cz, clamp)
    # The amplifier behind the bar on the east, with its cable to the crystals.
    cable_end = recorder(1.0, 2.25)
    wire_path("signal cable", [(0.12 * SCALE, cy + 0.1, cz + BAR_R + 0.02), (0.5, cy + 0.6, cz + 0.5),
                               (0.75, 1.2, 0.9), cable_end], 0.025, M["cable"], smooth=True)
    # A dewar of the era's liquid nitrogen for the amplifier's front end, at the front.
    dx, dy = -1.0, -2.3
    cyl("dewar", 0.28, 0.9, (dx, dy, 0.45), M["spring"], verts=48, bevel=0.02)
    cyl("dewar neck", 0.1, 0.12, (dx, dy, 0.96), M["steel_dark"], verts=24)
    ring("dewar band", 0.29, 0.27, 0.05, (dx, dy, 0.35), M["frame"], verts=48)


def check_footprint(objs, top=0.2):
    """Exit with an error if any object taller than top metres reaches beyond SIDE tiles
    from the centre to the east or west, or BOX tiles to the north or south, where the
    player would seem to walk into it."""
    from mathutils import Vector
    bad = []
    for o in objs:
        if o.type not in ("MESH", "CURVE"):
            continue
        pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
        if max(p.z for p in pts) <= top:
            continue
        x = max(abs(p.x) for p in pts) / TX
        y = max(abs(p.y) for p in pts) / TY
        if x > SIDE + 1e-3:
            bad.append(f"{o.name} reaches {x:.2f} tiles to the side")
        if y > BOX + 1e-3:
            bad.append(f"{o.name} reaches {y:.2f} tiles to the north or south")
    if bad:
        sys.exit(f"beyond {SIDE} tiles to the side or {BOX} north or south: " + "; ".join(sorted(set(bad))))


def main():
    import json
    view = H.opts["view"]
    views = ("sprite", "icon")
    if view not in views:
        sys.exit(f"unknown view {view}; choose one of {', '.join(views)}")
    out = H.opts["out"]
    H.build_floor()
    objs = H.new_objects(build_weber)
    check_footprint(objs)
    H.setup_render()
    if view == "icon":
        H.icon_camera([o for o in objs if not o.name.startswith("stack")])
        H.scene.render.filepath = out + ".png"
        bpy.ops.render.render(write_still=True)
        return
    frame_ = H.screen_frame(objs)
    info = {"view": view, "tiles": 3, "tile": H.TILE, "px_per_m": H.PX_PER_M, "supersample": H.SUPERSAMPLE,
            "cells": {"weber-bar": {"offset": [0, 0], "frame": frame_}}, "frame": frame_}
    H.sprite_camera(frame_)
    info["render_size"] = [H.scene.render.resolution_x, H.scene.render.resolution_y]
    H.render_passes(out)
    with open(out + ".json", "w") as f:
        json.dump(info, f, indent=1)


if __name__ == "__main__":
    main()
    print("Rendered", H.opts["out"])
