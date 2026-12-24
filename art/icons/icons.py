"""
Procedural Blender models for the mod's icons. Each icon is one function in ICONS, a
small scene lit and drawn like the buildings (ham_chamber.py).

Run through just render-icons, or one icon at a time:
  blender -b -P art/icons/icons.py -- --icon gw-general-relativity --out OUT
With --icon list, it prints each icon's kind and name instead.

Each run writes OUT.png, a square render on a transparent background.
finish_icons.py trims it and scales it to 256 px for a technology
(graphics/technology/<name>.png) or 64 px for an item (graphics/icons/<name>.png), the
name without its gw- prefix.

Units are metres, z up. A scene is framed by its bounding box, so its size is free.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ham-chamber"))
import ham_chamber as H  # noqa: E402  (builds the materials and reads the arguments)

box, cyl, ring = H.box, H.cyl, H.ring
AXIS_X = (0, math.pi / 2, 0)
AXIS_Y = (math.pi / 2, 0, 0)

M = dict(H.M)
M.update({
    "grid": H.glow("spacetime grid", (0.15, 0.6, 1.0), 0.9),
    "grid_dim": H.glow("faint grid", (0.06, 0.25, 0.7), 0.35),
    "sun": H.glow("star", (1.0, 0.55, 0.15), 2.2),
    "planet": H.gritty("planet", (0.45, 0.35, 0.28), roughness=0.7, dirt=0.3),
    "orbit": H.glow("orbit", (1.0, 0.7, 0.25), 1.0),
    "void": H.material("event horizon", (0.0, 0.0, 0.0), roughness=1.0),
    "disc_hot": H.glow("hot disc", (1.0, 0.7, 0.35), 1.6),
    "disc": H.glow("accretion disc", (1.0, 0.3, 0.03), 1.1),
    "photon": H.glow("photon ring", (1.0, 0.9, 0.7), 3.0),
    "star_blue": H.glow("blue star", (0.4, 0.6, 1.0), 2.0),
})


# ---------------------------------------------------------------------------
# Shapes
# ---------------------------------------------------------------------------

def line(name, points, r, mat, smooth=False):
    """A round line through points, smoothed into a curve if smooth."""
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


def sphere(name, r, loc, mat, segments=48):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=segments, ring_count=segments // 2)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def torus(name, major, minor, loc, mat, rot=(0, 0, 0), scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot,
                                     major_segments=96, minor_segments=16)
    o = bpy.context.object
    o.name = name
    o.scale = scale
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def surface_grid(f, half=3.0, lines=11, steps=80, r=0.05, mat=None, z0=0.0):
    """Grid lines over a surface z = f(x, y), as on a picture of curved spacetime."""
    mat = mat or M["grid"]
    for i in range(lines):
        c = -half + 2 * half * i / (lines - 1)
        for along_x in (True, False):
            pts = []
            for j in range(steps + 1):
                u = -half + 2 * half * j / steps
                x, y = (u, c) if along_x else (c, u)
                pts.append((x, y, z0 + f(x, y)))
            line("grid line", pts, r, mat)


def well(depth=1.4, width=0.7):
    """A gravity well: a dip that deepens towards the centre."""
    return lambda x, y: -depth / (1 + (x * x + y * y) / (width * width)) ** 0.8


def ellipse(name, a, b, z, mat, r=0.02, rot=0.0, cx=0.0, cy=0.0, n=96):
    pts = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        x, y = a * math.cos(t), b * math.sin(t)
        pts.append((cx + x * math.cos(rot) - y * math.sin(rot), cy + x * math.sin(rot) + y * math.cos(rot), z))
    return line(name, pts, r, mat)


# ---------------------------------------------------------------------------
# Era 0: the prologue
# ---------------------------------------------------------------------------

def icon_general_relativity():
    """0.1: the Sun's well in spacetime, and Mercury's orbit turning round it."""
    f = well(1.5, 0.8)
    surface_grid(f, half=3.0)
    sphere("sun", 0.55, (0, 0, f(0, 0) + 0.55), M["sun"])
    # Mercury's perihelion advance, drawn as a rosette of ellipses, much exaggerated.
    for k in range(5):
        rot = k * math.radians(22)
        mat = M["orbit"] if k == 4 else M["grid_dim"]
        ellipse("orbit", 1.9, 1.35, f(1.6, 0) + 0.12, mat, r=0.045 if k == 4 else 0.025, rot=rot, cx=0.35 *
                math.cos(rot), cy=0.35 * math.sin(rot))
    rot, t = 4 * math.radians(22), math.radians(-60)
    x, y = 1.9 * math.cos(t), 1.35 * math.sin(t)
    sphere("mercury", 0.22, (0.35 * math.cos(rot) + x * math.cos(rot) - y * math.sin(rot),
                             0.35 * math.sin(rot) + x * math.sin(rot) + y * math.cos(rot), f(1.6, 0) + 0.12),
           M["planet"])


def black_hole(cx=0.0, cy=0.0, cz=0.0, r=0.6, tilt=math.radians(14)):
    sphere("horizon", r, (cx, cy, cz), M["void"])
    torus("photon ring", r * 1.08, r * 0.025, (cx, cy, cz), M["photon"], rot=(math.radians(70), 0, 0))
    ring("disc inner", r * 1.9, r * 1.25, 0.02, (cx, cy, cz), M["disc_hot"], rot=(tilt, 0, 0), verts=96)
    ring("disc outer", r * 3.0, r * 1.9, 0.015, (cx, cy, cz), M["disc"], rot=(tilt, 0, 0), verts=96)


def icon_schwarzschild_solution():
    """0.2: a black hole, its photon ring and its accretion disc, over its well."""
    f = well(2.2, 0.55)
    surface_grid(lambda x, y: max(f(x, y), -1.8), half=3.0, mat=M["grid"], z0=-0.4)
    black_hole(0, 0, 0.6, 0.6)


def ripples(x, y, k=3.2, amp=0.22):
    r = math.hypot(x, y)
    if r < 0.6:
        return -0.35
    ang = math.atan2(y, x)
    # A quadrupole pattern: two arms of a spiral wave, falling off with distance.
    return -0.35 * math.exp(-(r - 0.6) * 2) + amp * math.cos(2 * ang - k * r) / (1 + 0.5 * r)


def icon_quadrupole_formula():
    """0.3: a binary star's spiral wave in spacetime."""
    surface_grid(ripples, half=3.2, lines=13, steps=120, r=0.045)
    for sx, mat, rad in ((1, M["sun"], 0.4), (-1, M["star_blue"], 0.32)):
        sphere("star", rad, (sx * 0.5, 0, rad * 0.3), mat)
    ellipse("binary orbit", 0.5, 0.5, 0.05, M["orbit"], r=0.035)


# ---------------------------------------------------------------------------

ICONS = {
    # name: (builder, kind, view): kind is "technology" or "item"; view the camera's
    # direction, from the scene towards the camera.
    "gw-general-relativity": (icon_general_relativity, "technology", (0.3, -1, 0.75)),
    "gw-schwarzschild-solution": (icon_schwarzschild_solution, "technology", (0.2, -1, 0.35)),
    "gw-quadrupole-formula": (icon_quadrupole_formula, "technology", (0.3, -1, 0.9)),
}


def camera(objs, direction, fill=0.95, res=512):
    """An orthographic camera along direction, framed on objs."""
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type in ("MESH", "CURVE", "FONT") for c in o.bound_box]
    d = Vector(direction).normalized()
    cam_data = bpy.data.cameras.new("camera")
    cam = bpy.data.objects.new("camera", cam_data)
    H.link(cam)
    H.scene.camera = cam
    cam_data.type = "ORTHO"
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) / 2
    cam.location = centre + d * 40
    H.look_at(cam, centre)
    # Frame on the points' extent on screen.
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    sp = [inv @ p for p in pts]
    w = max(p.x for p in sp) - min(p.x for p in sp)
    h = max(p.y for p in sp) - min(p.y for p in sp)
    cam_data.ortho_scale = max(w, h) / fill
    cam_data.shift_x = (max(p.x for p in sp) + min(p.x for p in sp)) / 2 / cam_data.ortho_scale
    cam_data.shift_y = (max(p.y for p in sp) + min(p.y for p in sp)) / 2 / cam_data.ortho_scale
    cam_data.clip_end = 200
    H.scene.render.resolution_x = H.scene.render.resolution_y = res
    H.scene.render.film_transparent = True


def main():
    name = H.opts.get("icon")
    if name == "list":
        # For just render-icons: one line for each icon, with its kind.
        for n, (_, kind, _) in ICONS.items():
            print("ICON", kind, n)
        return
    if name not in ICONS:
        sys.exit(f"unknown icon {name}; choose one of {', '.join(ICONS)}")
    builder, _, direction = ICONS[name]
    H.build_floor()
    objs = H.new_objects(builder)
    H.setup_render()
    bpy.data.objects["floor"].hide_render = True
    camera(objs, direction)
    H.scene.render.filepath = H.opts["out"] + ".png"
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
