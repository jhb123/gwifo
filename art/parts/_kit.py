"""
Shared code for the part models in art/parts/. A file whose name starts with "_" is not a
part, and just render-parts skips it.

A part model builds its scene in one function and hands it to run(), which renders the
view that --view asks for:
  sprite   the part on its footprint, as weber_bar.py does: OUT-main.png, OUT-shadow.png,
           OUT-glow.png if anything glows, and OUT.json, for make_sprites.py.
  icon     a 3/4 view for the item icon, OUT.png.
  tubes    for a beam tube, its 16 variants as ham_chamber.py's sprite-tubes view draws them,
           in the part's own style: OUT-main.png, OUT-shadow.png and OUT.json.
A part that is never placed in the world, such as a test mass, sets ICON_ONLY = True at the
top of its file, and just render-parts renders only its icon. A beam tube sets
TUBE_SPRITES = True, and just render-parts renders its tubes and its icon.

Units are metres, z up, floor at z = 0; one tile is H.TILE_X across and H.TILE_Y deep.
The materials and shapes come from art/icons/kit.py.
"""

import json
import os
import sys

import bpy

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ham-chamber"))
sys.path.insert(0, os.path.join(HERE, "..", "icons"))
import ham_chamber as H  # noqa: E402  (builds the materials and reads the arguments)
from kit import *  # noqa: E402,F401,F403  (the materials M and the shapes)
from kit import M, Vector  # noqa: E402

TX, TY = H.TILE_X, H.TILE_Y


def limits(tiles):
    """How far from the centre, in tiles, a part of a tiles x tiles building may stand up:
    (to the north or south, to the east or west). As for the Weber bar (weber_bar.py): the
    player walks up to the collision box, which stops 0.15 tiles short of the footprint, so
    what stands up keeps a further 0.15 inside it, and keeps another 0.15 clear of the east
    and west sides, where the game draws the building over a player beside its north half.
    A 1x1 building has no room for that, and keeps inside its collision box."""
    if tiles <= 1:
        return 0.35, 0.35
    box_ = tiles / 2 - 0.3
    return box_, box_ - 0.15


def check_footprint(objs, tiles, top=0.2, reach=None):
    """Exit with an error if anything taller than top metres stands beyond limits(tiles),
    or beyond reach = (north-south, east-west) if given. Objects whose names start with
    "joins" are left out: they meet the next tile, as a tube does."""
    nb, side = reach or limits(tiles)
    bad = []
    for o in objs:
        if o.type not in ("MESH", "CURVE") or o.name.startswith("joins"):
            continue
        pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
        if max(p.z for p in pts) <= top:
            continue
        x = max(abs(p.x) for p in pts) / TX
        y = max(abs(p.y) for p in pts) / TY
        if x > side + 1e-3:
            bad.append(f"{o.name} reaches {x:.2f} tiles to the side")
        if y > nb + 1e-3:
            bad.append(f"{o.name} reaches {y:.2f} tiles to the north or south")
    if bad:
        sys.exit(f"beyond {side} tiles to the side or {nb} north or south: " + "; ".join(sorted(set(bad))))


def fit_icon(objs, fill=0.95):
    """Widen the icon camera if anything spills out of its frame, as a tall part does,
    and centre the part on screen. A part that fits keeps the camera's own framing."""
    bpy.context.view_layer.update()
    cam = H.scene.camera
    inv = cam.matrix_world.inverted()
    pts = [inv @ (o.matrix_world @ Vector(c)) for o in objs if o.type in ("MESH", "CURVE") for c in o.bound_box]
    w = max(p.x for p in pts) - min(p.x for p in pts)
    h = max(p.y for p in pts) - min(p.y for p in pts)
    if max(w, h) / fill <= cam.data.ortho_scale:
        return
    cam.data.ortho_scale = max(w, h) / fill
    cam.data.shift_x = (max(p.x for p in pts) + min(p.x for p in pts)) / 2 / cam.data.ortho_scale
    cam.data.shift_y = (max(p.y for p in pts) + min(p.y for p in pts)) / 2 / cam.data.ortho_scale


def run(build, tiles=1, icon_build=None, reach=None, tube_style=None):
    """Render the view that --view asks for. build makes the part on its footprint;
    icon_build, if given, makes the icon's scene instead. tube_style, for a beam tube, changes
    ham_chamber.py's materials and shapes before its tubes are drawn."""
    view = H.opts["view"]
    if view not in ("sprite", "icon", "tubes"):
        sys.exit(f"unknown view {view}; choose sprite, icon or tubes")
    out = H.opts["out"]
    if view == "tubes":
        if tube_style is None:
            sys.exit("this part has no tube_style, so it has no tubes view")
        H.VIEW = "sprite-tubes"
        H.build_floor()
        tube_style()
        H.build_sprites()
        return
    H.build_floor()
    if view == "icon":
        objs = H.new_objects(icon_build or build)
        bpy.context.view_layer.update()
        H.setup_render()
        H.icon_camera(objs)
        fit_icon(objs)
        H.scene.render.filepath = out + ".png"
        bpy.ops.render.render(write_still=True)
        return
    objs = H.new_objects(build)
    bpy.context.view_layer.update()
    check_footprint(objs, tiles, reach=reach)
    H.setup_render()
    frame = H.screen_frame(objs)
    name = os.path.splitext(os.path.basename(sys.argv[sys.argv.index("-P") + 1]))[0]
    info = {"view": view, "tiles": tiles, "tile": H.TILE, "px_per_m": H.PX_PER_M, "supersample": H.SUPERSAMPLE,
            "cells": {name: {"offset": [0, 0], "frame": frame}}, "frame": frame}
    H.sprite_camera(frame)
    info["render_size"] = [H.scene.render.resolution_x, H.scene.render.resolution_y]
    H.render_passes(out)
    with open(out + ".json", "w") as f:
        json.dump(info, f, indent=1)
