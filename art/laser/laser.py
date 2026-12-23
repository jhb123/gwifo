"""
Procedural Blender models of the kilometre detector's laser and of the era 3 laser,
for the mod's game art. The prototype's argon-ion laser is in ham_chamber.py. The
materials, cameras and render passes come from ham_chamber.py too, so the lasers are
lit and drawn like the chambers.
Each laser is one stand-alone unit, with no table or optics round it.

Run through just render-lasers, or one view at a time:
  blender -b -P art/laser/laser.py -- --view sprite-laser --laser mephisto --out OUT

Lasers (--laser):
  mephisto   era 2, 2x2. A Mephisto non-planar ring oscillator, the Nd:YAG laser at
             1064 nm that seeds the LIGO and Virgo lasers. After the Coherent datasheet
             (MC-013-13-0M0522 Rev. H): head 200 x 150 x 113 mm, beam 73 mm above the
             base, three feet, a black housing with a red channel along the top, red
             fins at the back, a red front disc round the aperture, and an emission LED
             at the top left of the front.
  amplified  era 3, 3x3. A high-power laser made up for the game, with no moving
             parts: a polished silver housing with electric-blue trim, three glowing
             pump modules, a finned heat exchanger, and translucent coolant lines,
             among them two thick pipes, each a tile wide, out to the back edge of the
             footprint.

Views:
  sprite-laser  the laser on its footprint. Writes OUT-main.png, OUT-shadow.png,
                OUT-glow.png (the LEDs, windows and coolant) and OUT.json, as the chamber
                views do; make_sprites.py turns them into game sprites.
  icon-laser    a 3/4 view for the item icon, OUT.png.

The game draws the lasers far larger than life, so that each fills its footprint: the
Mephisto head is drawn 20 times its size, 4 m long. A tile is sqrt(2) times deeper than
it is wide in the model (ham_chamber.py), so a head is stretched front to back to cover
its footprint. Units are metres, z up, floor at z = 0, and each laser's front faces
south, towards the player.
"""

import math
import os
import sys

import bpy

sys.dont_write_bytecode = True   # no __pycache__ in art/ham-chamber
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ham-chamber"))
import ham_chamber as H  # noqa: E402  (builds the materials and reads the arguments)

VIEWS = ("sprite-laser", "icon-laser")
LASERS = {"mephisto": 2, "amplified": 3}   # footprint in tiles
VIEW = H.opts["view"]
KIND = H.opts.get("laser", "mephisto")
if VIEW not in VIEWS:
    sys.exit(f"unknown view {VIEW}; choose one of {', '.join(VIEWS)}")
if KIND not in LASERS:
    sys.exit(f"unknown laser {KIND}; choose one of {', '.join(LASERS)}")

TX, TY = H.TILE_X, H.TILE_Y
box, cyl, ring = H.box, H.cyl, H.ring

# ---------------------------------------------------------------------------
# Materials
# ---------------------------------------------------------------------------

M = dict(H.M)
M.update({
    "black": H.gritty("anodised black", (0.028, 0.028, 0.032), metallic=0.4, roughness=0.42, dirt=0.25, grain=0.5),
    "red": H.gritty("anodised red", (0.42, 0.018, 0.02), metallic=0.55, roughness=0.32, dirt=0.2, grain=0.5),
    "chrome": H.gritty("polished steel", (0.62, 0.62, 0.62), metallic=1.0, roughness=0.18, dirt=0.15),
    "yellow": H.gritty("warning label", (0.85, 0.62, 0.03), roughness=0.5, dirt=0.2),
    "glass": H.material("dark glass", (0.02, 0.03, 0.04), roughness=0.05),
    "cable": H.gritty("cable", (0.02, 0.02, 0.02), roughness=0.7, dirt=0.3),
    # Glowing parts. The Nd:YAG lasers' 1064 nm is invisible, so they show only their LEDs.
    "led": H.glow("emission LED", (1.0, 0.4, 0.0), 2.0),
    # The era 3 laser is polished silver with electric-blue trim, so that it reads apart
    # from the Mephisto, and its windows, status strip and coolant glow cyan.
    "electric": H.gritty("electric blue paint", (0.0, 0.16, 0.85), metallic=0.3, roughness=0.35, paint=True,
                         wear=0.35, dirt=0.4),
    "silver": H.gritty("polished silver", (0.9, 0.91, 0.93), metallic=1.0, roughness=0.26, dirt=0.1, grain=0.3),
    # Translucent coolant lines: a clear shell round a glowing core.
    "coolant_shell": H.material("coolant shell", (0.6, 0.85, 1.0), roughness=0.05, alpha=0.3),
    "pump_glow": H.glow("pump light", (0.0, 0.75, 1.0), 0.7),
    "strip": H.glow("status strip", (0.0, 0.8, 1.0), 0.6),
    "coolant": H.glow("coolant", (0.0, 0.5, 1.0), 0.45),
    "coolant_out": H.glow("warm coolant", (0.1, 0.12, 1.0), 0.45),
    "meter": H.glow("flow meter", (0.0, 0.9, 1.0), 0.7),
})


def elbow(name, points, r, mat):
    """A rigid bend through points, as a curve of straight segments with a round
    section and open ends, to butt against straight pipes."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = r
    curve.bevel_resolution = 8
    spline = curve.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    o = bpy.data.objects.new(name, curve)
    H.link(o)
    o.data.materials.append(mat)
    return o


def hose(name, points, r, mat):
    """A flexible line through points, as a smooth curve with a round section."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = r
    curve.bevel_resolution = 3
    curve.use_fill_caps = True
    spline = curve.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    spline.order_u = 3
    spline.use_endpoint_u = True
    spline.resolution_u = 16
    o = bpy.data.objects.new(name, curve)
    H.link(o)
    o.data.materials.append(mat)
    return o


AXIS_Y = (math.pi / 2, 0, 0)
AXIS_X = (0, math.pi / 2, 0)


# ---------------------------------------------------------------------------
# The Mephisto head, and the amplified Mephisto in its style
# ---------------------------------------------------------------------------

def mephisto_head(s, stretch=1.0, dims=(200, 150, 113), beam=73):
    """
    A Mephisto-style head on the floor, centred on the origin, front to the south,
    drawn s times life size and stretched front to back by stretch. dims is (length,
    width, height) in millimetres and beam the height of the aperture above the base,
    after the datasheet's drawing. Returns the position of the connector at the back.
    """
    L, W, Ht = dims
    k = s / 1000
    ky = k * stretch

    def P(x, y, z):
        return (x * k, y * ky, z * k)

    def S(x, y, z):
        return (x * k, y * ky, z * k)

    bev = 1.5 * k
    hx, front, back = W / 2, -L / 2, L / 2
    sink = 0.19 * L                 # depth of the finned heat sink at the back
    body0, body1 = front + 8, back - sink
    foot = 14
    channel = 0.17 * W              # half width of the red channel along the top
    # Three feet: one at the front and two at the back, a kinematic mount.
    for fx, fy in ((0, front + 0.15 * L), (-0.37 * W, back - 0.2 * L), (0.37 * W, back - 0.2 * L)):
        cyl("head foot", 11 * k, foot * k, P(fx, fy, foot / 2), M["chrome"], verts=24, bevel=bev)
        cyl("head foot pad", 16 * k, 3 * k, P(fx, fy, 1.5), M["black"], verts=24, bevel=bev)
    # The two black blocks either side of the red channel.
    for sx in (-1, 1):
        box("head block", S(hx - channel, body1 - body0, Ht - foot),
            P(sx * (hx + channel) / 2, (body0 + body1) / 2, (foot + Ht) / 2), M["black"], bevel=bev * 1.5)
    box("head channel", S(2 * channel, body1 - body0, Ht - foot - 9),
        P(0, (body0 + body1) / 2, (foot + Ht - 9) / 2), M["red"], bevel=bev)
    box("head front plate", S(W, 8, Ht - foot), P(0, front + 4, (foot + Ht) / 2), M["black"], bevel=bev)
    # The front disc round the aperture, with its six screws and the shutter lug above.
    disc_r = 0.22 * W
    cyl("head disc", disc_r * k, 8 * ky, P(0, front - 4, beam), M["red"], rot=AXIS_Y, verts=64, bevel=bev)
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        cyl("head disc screw", 2.6 * k, 3 * ky, P(0.78 * disc_r * math.cos(a), front - 9, beam + 0.78 * disc_r *
                                                   math.sin(a)), M["chrome"], rot=AXIS_Y, verts=8, bevel=0)
    ring("head aperture", 9 * k, 4.5 * k, 5 * ky, P(0, front - 10, beam), M["black"], rot=AXIS_Y, verts=32)
    cyl("head aperture window", 4.6 * k, 2 * ky, P(0, front - 9, beam), M["glass"], rot=AXIS_Y, verts=24)
    box("head shutter lug", S(0.15 * W, 7, 9), P(0, front - 3, beam + disc_r + 6), M["red"], bevel=bev)
    # The emission LED, top left of the front, drawn larger than life so it shows.
    cyl("head emission LED", 5 * k, 3 * ky, P(-0.37 * W, front - 1.5, Ht - 13), M["led"], rot=AXIS_Y, verts=16,
        bevel=0)
    # The heat sink: a black core with red fins down each side.
    core = 0.3 * W
    box("head sink core", S(2 * core, sink, Ht - foot - 3), P(0, back - sink / 2, (foot + Ht - 3) / 2),
        M["black"], bevel=bev)
    n = max(3, int((hx - core) / 4.5))
    for sx in (-1, 1):
        for i in range(n):
            x = sx * (core + 2 + i * (hx - core - 2) / (n - 1))
            box("head fin", S(2.2, sink - 2, Ht - foot - 2), P(x, back - sink / 2, (foot + Ht - 2) / 2 + 1),
                M["red"], bevel=0.3 * k)
    box("head warning label", S(0.8, 0.15 * L, 0.18 * Ht), P(-hx - 0.4, front + 0.25 * L, 0.6 * Ht),
        M["yellow"], bevel=0)
    box("head warning label", S(0.2 * W, 0.08 * L, 0.8), P(-0.33 * W, front + 0.12 * L, Ht + 0.4),
        M["yellow"], bevel=0)
    return P(0, back, 40), k


# ---------------------------------------------------------------------------
# The three lasers
# ---------------------------------------------------------------------------

def build_mephisto():
    """Era 2: the Mephisto head, 2x2, with its umbilical down to the floor."""
    (cx, cy, cz), k = mephisto_head(19.5, stretch=1.0)
    cyl("umbilical connector", 9 * k, 14 * k, (cx + 0.6, cy + 7 * k, cz), M["chrome"], rot=AXIS_Y, verts=24)
    hose("umbilical", [(cx + 0.6, cy + 14 * k, cz), (cx + 0.6, cy + 0.25, cz), (cx + 0.75, cy + 0.32, 0.25),
                       (cx + 1.0, cy + 0.3, 0.06)], 0.07, M["cable"])


def build_amplified():
    """
    Era 3: a high-power laser, 3x3, made up for the game rather than drawn after one
    product, and with no moving parts. A polished silver housing with electric-blue trim
    stands on a plinth and carries three pump modules on its back. Translucent coolant
    lines join each module to a finned heat exchanger, and two thick translucent pipes,
    each a tile wide, carry the coolant in from the back edge of the footprint and out
    again, bending into the heat exchanger's sides.
    """
    hx, hy = 3 * TX / 2 - 0.12, 3 * TY / 2 - 0.12
    # The plinth, with hazard-striped front and back edges, like the chambers' deck.
    box("plinth", (2 * hx, 2 * hy, 0.22), (0, 0, 0.11), M["deck"], bevel=0.03)
    for sy in (-1, 1):
        box("plinth edge", (2 * hx, 0.22, 0.012), (0, sy * (hy - 0.11), 0.226), M["hazard"], bevel=0.003)
    top = 0.22
    # The housing: an electric-blue body with gunmetal skirts and a gunmetal spine.
    lx, ly0, ly1, lh = 0.0, -2.6, 0.75, 1.3
    box("housing", (3.3, ly1 - ly0, lh), (lx, (ly0 + ly1) / 2, top + lh / 2), M["silver"], bevel=0.08)
    box("housing skirt", (3.4, ly1 - ly0 + 0.08, 0.2), (lx, (ly0 + ly1) / 2, top + 0.1), M["electric"], bevel=0.03)
    box("housing spine", (0.5, ly1 - ly0 + 0.02, 0.08), (lx, (ly0 + ly1) / 2, top + lh + 0.02), M["electric"],
        bevel=0.02)
    for sx in (-1, 1):
        for i in range(8):
            box("housing louvre", (0.02, 0.22, 0.05), (lx + sx * 1.651, ly0 + 0.45 + i * 0.33, top + 0.55),
                M["electric"], bevel=0)
            box("housing louvre", (0.02, 0.22, 0.05), (lx + sx * 1.651, ly0 + 0.45 + i * 0.33, top + 0.75),
                M["electric"], bevel=0)
    # The front: an electric-blue bezel round the aperture, a status strip and a warning label.
    fz = top + 0.62
    cyl("front bezel", 0.5, 0.1, (lx, ly0 - 0.05, fz), M["electric"], rot=AXIS_Y, verts=64, bevel=0.01)
    ring("front bezel ring", 0.42, 0.3, 0.03, (lx, ly0 - 0.11, fz), M["strip"], rot=AXIS_Y, verts=64)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        cyl("front bezel screw", 0.03, 0.04, (lx + 0.46 * math.cos(a), ly0 - 0.11, fz + 0.46 * math.sin(a)),
            M["chrome"], rot=AXIS_Y, verts=8, bevel=0)
    box("status strip", (2.4, 0.02, 0.05), (lx, ly0 - 0.01, top + lh - 0.15), M["strip"], bevel=0)
    box("front warning label", (0.4, 0.01, 0.22), (lx - 1.15, ly0 - 0.005, top + 0.6), M["yellow"], bevel=0)
    ring("aperture rim", 0.28, 0.16, 0.06, (lx, ly0 - 0.13, fz), M["silver"], rot=AXIS_Y, verts=48)
    cyl("aperture window", 0.17, 0.02, (lx, ly0 - 0.11, fz), M["glass"], rot=AXIS_Y, verts=48, bevel=0)
    # Three pump modules across the top, each glowing through a window in its front, and
    # each fed by a rigid coolant pipe from the heat exchanger.
    mz = top + lh
    for i, my in enumerate((-2.0, -1.05, -0.1)):
        box("pump module", (2.2, 0.6, 0.36), (lx, my, mz + 0.18), M["silver"], bevel=0.05)
        box("pump module cap", (1.9, 0.44, 0.06), (lx, my + 0.02, mz + 0.39), M["electric"], bevel=0.02)
        box("pump window", (1.6, 0.02, 0.09), (lx, my - 0.305, mz + 0.18), M["pump_glow"], bevel=0)
        for sx in (-1, 1):
            x = lx + sx * 0.85
            cyl("coolant riser", 0.07, 0.25, (x, my + 0.18, mz + 0.48), M["chrome"], verts=24)
            run, mid = 1.6 - my, (my + 0.18 + 1.6) / 2 + 0.09
            cyl("coolant pipe", 0.08, run, (x, mid, mz + 0.6), M["coolant_shell"], rot=AXIS_Y, verts=24, bevel=0)
            cyl("coolant core", 0.025, run, (x, mid, mz + 0.6), M["coolant"], rot=AXIS_Y, verts=16, bevel=0)
            ring("coolant band", 0.09, 0.075, 0.05, (x, my + 0.5, mz + 0.6), M["electric"], rot=AXIS_Y, verts=24)
    # The heat exchanger behind the housing, with a stack of radiator fins on top.
    ey0, ey1, eh = 0.95, 2.95, 1.75
    box("heat exchanger", (1.9, ey1 - ey0, eh), (0, (ey0 + ey1) / 2, top + eh / 2), M["silver"], bevel=0.06)
    box("heat exchanger band", (1.92, ey1 - ey0 + 0.02, 0.18), (0, (ey0 + ey1) / 2, top + eh - 0.3), M["electric"],
        bevel=0.02)
    box("fin tray", (1.7, ey1 - ey0 - 0.2, 0.06), (0, (ey0 + ey1) / 2, top + eh + 0.03), M["electric"], bevel=0.02)
    for i in range(15):
        box("radiator fin", (1.55, 0.025, 0.28), (0, ey0 + 0.2 + i * (ey1 - ey0 - 0.4) / 14, top + eh + 0.2),
            M["chrome"], bevel=0.004)
    # The coolant column on the heat exchanger's front corner, lit cyan.
    rx, ry = 1.35, ly1 - 0.3
    cyl("column base", 0.2, 0.1, (rx, ry, mz + 0.05), M["electric"], verts=48)
    cyl("column coolant", 0.13, 0.5, (rx, ry, mz + 0.35), M["coolant"], verts=48, bevel=0)
    cyl("column cap", 0.2, 0.1, (rx, ry, mz + 0.65), M["electric"], verts=48)
    box("flow meter body", (0.34, 0.2, 0.34), (-1.35, ry, mz + 0.17), M["silver"], bevel=0.03)
    cyl("flow meter face", 0.12, 0.02, (-1.35, ry - 0.11, mz + 0.2), M["meter"], rot=AXIS_Y, verts=32, bevel=0)
    # The two thick coolant pipes, each a tile wide. Each comes in at the back edge of
    # the footprint, in the middle of an outer tile, and bends into the side of the heat
    # exchanger. Cool coolant flows in on the west, bright cyan, and leaves warmer on the
    # east, deeper blue; chevrons on top of each pipe show which way it flows.
    pr, bend = 0.55, 0.62
    pz = top + pr + 0.05
    ye = 2.15                       # where each pipe starts to bend
    for side, core, inflow in ((-1, M["coolant"], True), (1, M["coolant_out"], False)):
        x = side * TX
        cyl("fluid pipe", pr, hy - ye, (x, (ye + hy) / 2, pz), M["coolant_shell"], rot=AXIS_Y, verts=64, bevel=0)
        cyl("fluid pipe core", 0.28 * pr, hy - ye, (x, (ye + hy) / 2, pz), core, rot=AXIS_Y, verts=32, bevel=0)
        cx = x - side * bend
        pts = [(cx + side * bend * math.cos(t), ye + bend * math.sin(t), pz)
               for t in (-math.pi / 2 * i / 16 for i in range(17))]
        elbow("fluid pipe elbow", pts, pr, M["coolant_shell"])
        elbow("fluid pipe elbow core", pts, 0.28 * pr, core)
        wall = side * 0.96
        ring("fluid pipe flange", pr + 0.1, pr - 0.05, 0.1, (wall + side * 0.05, ye - bend, pz), M["electric"],
             rot=AXIS_X, verts=64)
        H.bolt_circle("fluid pipe wall", pr + 0.05, 12, (wall + side * 0.11, ye - bend, pz), "x", M["chrome"],
                      head=0.03, depth=0.03)
        ring("fluid pipe flange", pr + 0.1, pr - 0.05, 0.1, (x, hy - 0.05, pz), M["electric"], rot=AXIS_Y, verts=64)
        H.bolt_circle("fluid pipe edge", pr + 0.05, 12, (x, hy - 0.11, pz), "y", M["chrome"], head=0.03, depth=0.03)
        ring("fluid pipe band", pr + 0.015, pr - 0.02, 0.08, (x, ye + 0.05, pz), M["chrome"], rot=AXIS_Y, verts=64)
        box("fluid pipe saddle", (0.9, 0.18, pz - pr - top + 0.1), (x, (ye + hy) / 2, top + (pz - pr - top + 0.1) / 2),
            M["steel_dark"], bevel=0.01)
        # Chevrons on top: towards the laser on the inlet, away from it on the outlet.
        point = -1 if inflow else 1
        for k in range(2):
            cy = (ye + hy) / 2 + (k - 0.5) * 0.36
            for arm in (-1, 1):
                box("flow chevron", (0.05, 0.26, 0.012),
                    (x + arm * 0.085, cy - point * 0.06, pz + pr + 0.006), M["strip"], bevel=0,
                    rot=(0, 0, arm * point * math.radians(40)))


BUILDERS = {"mephisto": build_mephisto, "amplified": build_amplified}


def main():
    import json
    out = H.opts["out"]
    H.build_floor()
    objs = H.new_objects(BUILDERS[KIND])
    H.setup_render()
    if VIEW == "icon-laser":
        H.icon_camera(objs)
        H.scene.render.filepath = out + ".png"
        bpy.ops.render.render(write_still=True)
        return
    frame = H.screen_frame(objs)
    info = {"view": VIEW, "laser": KIND, "tiles": LASERS[KIND], "tile": H.TILE, "px_per_m": H.PX_PER_M,
            "supersample": H.SUPERSAMPLE, "cells": {KIND: {"offset": [0, 0], "frame": frame}}, "frame": frame}
    H.sprite_camera(frame)
    info["render_size"] = [H.scene.render.resolution_x, H.scene.render.resolution_y]
    H.render_passes(out)
    with open(out + ".json", "w") as f:
        json.dump(info, f, indent=1)


main()
print("Rendered", H.opts["out"])
