"""
Procedural Blender models for the mod's icons: the technologies and the strain data.
Each icon is one function in ICONS, a small scene lit and drawn like the buildings
(ham_chamber.py), and the prologue's icons reuse the Weber bar (art/parts/weber_bar.py).

Run through just render-icons, or one icon at a time:
  blender -b -P art/icons/icons.py -- --icon gw-weber-bar --out OUT
With --icon list, it prints each icon's kind and name instead.

Each run writes OUT.png, a square render on a transparent background.
finish_icons.py trims it and scales it to 256 px for a technology
(graphics/technology/<name>.png), 64 px for an item (graphics/icons/<name>.png) or 128 px
for an item group (graphics/item-group/<name>.png), the name without its gw- prefix.

Units are metres, z up. A scene is framed by its bounding box, so its size is free.
"""

import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ham-chamber"))
sys.path.insert(0, os.path.join(HERE, "..", "parts"))
import ham_chamber as H  # noqa: E402  (builds the materials and reads the arguments)
import weber_bar as W  # noqa: E402

box, cyl, ring = H.box, H.cyl, H.ring
AXIS_X = (0, math.pi / 2, 0)
AXIS_Y = (math.pi / 2, 0, 0)

M = dict(W.M)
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
    "wave": H.glow("wave", (0.2, 0.7, 1.0), 0.8),
    "star_blue": H.glow("blue star", (0.4, 0.6, 1.0), 2.0),
    "paper": H.material("paper", (0.86, 0.84, 0.76), roughness=0.85),
    "type": H.material("typescript", (0.08, 0.08, 0.1), roughness=0.7),
    "red": H.gritty("red ink", (0.6, 0.03, 0.03), roughness=0.4, dirt=0.05),
    "bead": H.gritty("bead", (0.55, 0.42, 0.12), metallic=0.8, roughness=0.3, dirt=0.1),
    "hot": H.glow("hot spot", (1.0, 0.3, 0.03), 3.0),
    "frost": H.gritty("frost", (0.82, 0.86, 0.9), metallic=0.3, roughness=0.5, dirt=0.1, grain=1.2),
    "helium": H.glow("liquid helium", (0.3, 0.7, 1.0), 1.0),
    "pulse": H.glow("pulse", (1.0, 0.65, 0.1), 2.0),
    "flat": H.glow("quiet trace", (0.2, 1.0, 0.3), 1.2),
    # The strain data's three tiers, in the colours of their science-pack tints.
    "tier1": H.gritty("tier 1 plastic", (0.12, 0.35, 0.85), roughness=0.35, dirt=0.15),
    "tier2": H.gritty("tier 2 plastic", (0.08, 0.6, 0.25), roughness=0.3, dirt=0.15),
    "tier3": H.gritty("tier 3 plastic", (0.22, 0.03, 0.45), roughness=0.3, dirt=0.15),
    "tape": H.gritty("magnetic tape", (0.12, 0.07, 0.04), roughness=0.35, dirt=0.05),
    "label": H.material("label", (0.9, 0.9, 0.86), roughness=0.7),
    "chirp": H.glow("chirp", (0.8, 0.4, 1.0), 2.0),
    "steel": H.gritty("bright steel", (0.6, 0.6, 0.62), metallic=1.0, roughness=0.3, dirt=0.15),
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


def text(name, body, size, loc, mat, rot=(math.pi / 2, 0, 0), extrude=0.05, align="CENTER"):
    curve = bpy.data.curves.new(name, "FONT")
    curve.body = body
    curve.size = size
    curve.extrude = extrude
    curve.bevel_depth = extrude * 0.2
    curve.align_x = align
    curve.align_y = "CENTER"
    o = bpy.data.objects.new(name, curve)
    H.link(o)
    o.location = loc
    o.rotation_euler = rot
    o.data.materials.append(mat)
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


def sheet(name, w, h, loc, rot=(0, 0, 0), mat=None, lines=14, typed=True):
    """A typed page lying in its local xy plane."""
    box(name, (w, h, 0.006), loc, mat or M["paper"], bevel=0, rot=rot)
    if not typed:
        return
    rnd = random.Random(name)
    # Lines of typescript as thin dark bars in the page's frame.
    m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4()
    for i in range(lines):
        length = w * (0.75 if i % 5 != 4 else rnd.uniform(0.3, 0.6))
        y = h / 2 - h * 0.12 - i * (h * 0.76 / lines)
        p = m @ Vector((-w * 0.4 + length / 2, y, 0.004))
        box("typescript", (length, h * 0.012, 0.002), tuple(p), M["type"], bevel=0, rot=rot)


def bar_only(cx, cy, cz, scale=1.0, crystals=True, ends=None):
    """A bare Weber bar, scale times the game's drawing size."""
    r, length = W.BAR_R * scale, W.BAR_L * scale
    cyl("bar", r, length, (cx, cy, cz), M["aluminium"], rot=AXIS_X, verts=96, bevel=0.01)
    for sx in (-1, 1):
        ring("bar end chamfer", r - 0.01, r - 0.08 * scale, 0.02, (cx + sx * length / 2, cy, cz),
             ends or M["aluminium"], rot=AXIS_X, verts=96)
    if crystals:
        n = 14
        for row in (-0.2, 0.2):
            for i in range(n):
                a = 2 * math.pi * (i + 0.5 * (row > 0)) / n
                box("crystal", (0.16 * scale, 0.14 * scale, 0.03 * scale),
                    (cx + row * length / 2, cy + r * math.cos(a), cz + r * math.sin(a)), M["piezo"], bevel=0.003,
                    rot=(a - math.pi / 2, 0, 0))
    return r, length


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


def icon_do_waves_exist():
    """0.4: Einstein and Rosen's withdrawn paper, under a referee's question mark."""
    sheet("paper 1", 2.1, 2.9, (0.15, -0.1, 0.0), rot=(0, 0, math.radians(-8)))
    sheet("paper 2", 2.1, 2.9, (-0.1, 0.1, 0.012), rot=(0, 0, math.radians(5)))
    text("referee question", "?", 2.6, (0.1, -0.2, 1.2), M["red"], rot=(math.radians(70), 0, math.radians(-10)),
         extrude=0.18)
    # A pencil of the referee's.
    cyl("pencil", 0.05, 1.8, (0.9, -1.0, 0.07), M["tier1"], rot=(0, math.pi / 2, math.radians(30)), verts=6)


def icon_chapel_hill():
    """0.5: Feynman's sticky bead, a bead rubbing on a rod as a wave passes."""
    cyl("rod", 0.12, 4.0, (0, 0, 0), M["steel"], rot=AXIS_X, verts=32, bevel=0)
    for x, hot in ((-1.0, False), (1.0, True)):
        torus("bead", 0.26, 0.13, (x, 0, 0), M["bead"], rot=AXIS_X)
        if hot:
            torus("friction", 0.17, 0.08, (x - 0.2, 0, 0), M["hot"], rot=AXIS_X)
    # The passing wave, as rings round the rod.
    for i, x in enumerate((-1.6, -0.5, 0.5, 1.6)):
        s = 0.55 + 0.25 * math.sin(i * 1.7)
        torus("wave ring", s, 0.04, (x * 0.9, 0, 0), M["wave"], rot=(0, math.pi / 2, 0))
    for sx in (-1, 1):
        cyl("rod cap", 0.16, 0.08, (sx * 2.0, 0, 0), M["steel"], rot=AXIS_X, verts=32)


def icon_weber_bar():
    """0.6: the Weber bar on its wire."""
    clamp = W.frame(0.0, top=2.6)
    cz = W.bar(0, 0, 1.35)
    W.suspension(0, 0, cz, clamp)


def coincidence_link(a, b, mat):
    mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, max(a[2], b[2]) + 1.4)
    line("link", [a, mid, b], 0.035, mat, smooth=True)


def icon_bar_coincidence():
    """0.7: two bars far apart, joined by the line that counts coincidences."""
    for cx, cy in ((-2.4, 2.4), (2.4, -2.4)):
        box("pad", (3.6, 1.8, 0.1), (cx, cy, 0.05), M["deck"], bevel=0.02)
        bar_only(cx, cy, 0.85, scale=0.9)
        sphere("event", 0.14, (cx, cy, 1.55), M["pulse"])
    coincidence_link((-2.4, 2.4, 1.55), (2.4, -2.4, 1.55), M["pulse"])


def icon_independent_bars():
    """0.8: four groups' bars side by side, each with a quiet trace."""
    ends = [M["tier1"], M["red"], M["tier2"], M["tier3"]]
    for i in range(4):
        y = -2.4 + i * 1.6
        x = -0.6 + 0.4 * i
        bar_only(x, y, 0.75, scale=0.6 + 0.05 * (i % 2), crystals=True, ends=ends[i])
        box("stand", (1.6, 0.6, 0.35), (x, y, 0.17), M["steel_dark"], bevel=0.02)
        pts = [(x + 1.6 + 0.02 * j, y, 1.2 + 0.04 * math.sin(j * 1.9 + i)) for j in range(40)]
        line("quiet trace", pts, 0.015, M["flat"])


def icon_cryogenic_bars():
    """0.9: a bar in an opened cryostat, cold with liquid helium."""
    r, length = bar_only(0, 0, 1.2, scale=0.8)
    # The cryostat's lower half, cut open along its length.
    bm = bmesh.new()
    seg = 64
    R1, L = 1.0, length + 0.8
    bmesh.ops.create_cone(bm, cap_ends=False, segments=seg, radius1=R1, radius2=R1, depth=L)
    # Keep only the lower half of the shell, so the bar shows.
    # The shell lies along x with its local y upwards, once rotated below.
    gone = [v for v in bm.verts if v.co.y > 0.02]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    me = bpy.data.meshes.new("cryostat")
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new("cryostat", me)
    H.link(o)
    o.rotation_euler = (math.pi / 2, 0, math.pi / 2)
    o.location = (0, 0, 1.2)
    sol = o.modifiers.new("thickness", "SOLIDIFY")
    sol.thickness = 0.08
    o.data.materials.append(M["frost"])
    for p in o.data.polygons:
        p.use_smooth = True
    for sx in (-1, 1):
        ring("cryostat flange", R1 + 0.08, R1 - 0.02, 0.1, (sx * L / 2, 0, 1.2), M["steel"], rot=AXIS_X)
    # The liquid helium in the trough, round the bar's lower side.
    box("helium", (L - 0.1, 1.8, 0.02), (0, 0, 0.85), M["helium"], bevel=0)
    for sx in (-1, 1):
        cyl("cryostat leg", 0.1, 0.5, (sx * L * 0.35, 0, 0.25), M["steel_dark"], verts=24)
    cyl("helium port", 0.14, 0.9, (0.6, 0.6, 2.0), M["steel"], verts=32)
    for i in range(5):
        sphere("vapour", 0.08 + 0.03 * i, (0.6 + 0.05 * i, 0.6, 2.5 + 0.2 * i), M["frost"], segments=16)


# ---------------------------------------------------------------------------
# Strain data
# ---------------------------------------------------------------------------

def icon_basic_strain_data():
    """Tier 1: a roll of strip-chart paper from a Weber bar's recorder, partly unrolled."""
    cyl("roll", 0.6, 1.6, (0, 0.6, 0.6), M["paper"], rot=AXIS_X, verts=64)
    for sx in (-1, 1):
        cyl("roll flange", 0.68, 0.06, (sx * 0.83, 0.6, 0.6), M["tier1"], rot=AXIS_X, verts=64)
    cyl("roll core", 0.15, 1.8, (0, 0.6, 0.6), M["tier1"], rot=AXIS_X, verts=32)
    # The unrolled strip, with its trace, lying towards the viewer.
    box("strip", (1.5, 2.2, 0.01), (0, -0.55, 0.005), M["paper"], bevel=0)
    rnd = random.Random(1)
    pts = []
    for j in range(80):
        y = 0.5 - 2.1 * j / 79
        burst = math.exp(-((j - 50) / 5) ** 2)
        pts.append((0.08 * rnd.uniform(-1, 1) + 0.5 * burst * math.sin(j * 2.2), y, 0.015))
    line("trace", pts, 0.02, M["red"])
    for k in range(5):
        box("chart rule", (0.006, 2.2, 0.002), (-0.6 + 0.3 * k, -0.55, 0.011), M["tier1"], bevel=0)


def icon_intermediate_strain_data():
    """Tier 2: an open reel of magnetic tape, the tape showing between the reel's spokes."""
    cyl("tape pack", 1.15, 0.42, (0, 0, 0.3), M["tape"], verts=96)
    cyl("reel back", 1.45, 0.04, (0, 0, 0.07), M["tier2"], verts=96, bevel=0.005)
    ring("reel rim", 1.45, 1.3, 0.04, (0, 0, 0.53), M["tier2"], verts=96)
    cyl("hub", 0.45, 0.5, (0, 0, 0.3), M["tier2"], verts=64)
    for i in range(3):
        a = 2 * math.pi * i / 3 + math.pi / 6
        box("reel spoke", (0.95, 0.3, 0.04), (0.87 * math.cos(a), 0.87 * math.sin(a), 0.53), M["tier2"],
            bevel=0.01, rot=(0, 0, a))
    cyl("spindle hole", 0.12, 0.6, (0, 0, 0.3), M["steel_dark"], verts=32)
    box("reel label", (0.5, 0.25, 0.01), (0, 0, 0.555), M["label"], bevel=0)
    # A loose end of tape.
    box("tape end", (0.9, 0.02, 0.38), (0.6, -1.15, 0.3), M["tape"], bevel=0)


def icon_cosmological_strain_data():
    """Tier 3: a tape cartridge, its label marked with a chirp."""
    box("cartridge", (2.0, 2.1, 0.45), (0, 0, 0.225), M["tier3"], bevel=0.05)
    box("cartridge shell", (2.02, 2.12, 0.08), (0, 0, 0.3), M["steel_dark"], bevel=0.02)
    box("label", (1.3, 0.05, 0.3), (0, -1.06, 0.22), M["label"], bevel=0)
    box("write protect", (0.15, 0.1, 0.1), (0.8, -1.06, 0.37), M["red"], bevel=0.01)
    box("door", (0.5, 0.06, 0.32), (-0.75, 1.06, 0.22), M["steel"], bevel=0.01)
    pts = []
    for j in range(60):
        t = j / 59
        f = 3 + 22 * t ** 3
        pts.append((-0.6 + 1.2 * t, -1.1, 0.22 + 0.11 * math.sin(f * t * 2 * math.pi) * (0.3 + 0.7 * t)))
    line("chirp", pts, 0.012, M["chirp"])
    cyl("hub", 0.35, 0.05, (0, 0, 0.47), M["steel"], verts=48)


# ---------------------------------------------------------------------------

ICONS = {
    # name: (builder, kind, view): kind is "technology" or "item"; view the camera's
    # direction, from the scene towards the camera.
    "gw-general-relativity": (icon_general_relativity, "technology", (0.3, -1, 0.75)),
    "gw-schwarzschild-solution": (icon_schwarzschild_solution, "technology", (0.2, -1, 0.35)),
    "gw-quadrupole-formula": (icon_quadrupole_formula, "technology", (0.3, -1, 0.9)),
    "gw-do-waves-exist": (icon_do_waves_exist, "technology", (0.25, -1, 1.2)),
    "gw-chapel-hill": (icon_chapel_hill, "technology", (0.35, -1, 0.5)),
    "gw-weber-bar": (icon_weber_bar, "technology", (0.55, -1, 0.75)),
    "gw-bar-coincidence": (icon_bar_coincidence, "technology", (0.55, -1, 0.85)),
    "gw-independent-bars": (icon_independent_bars, "technology", (0.7, -1, 0.85)),
    "gw-cryogenic-bars": (icon_cryogenic_bars, "technology", (0.45, -1, 0.7)),
    "gw-basic-strain-data": (icon_basic_strain_data, "item", (0.45, -1, 0.9)),
    "gw-intermediate-strain-data": (icon_intermediate_strain_data, "item", (0.3, -1, 1.0)),
    "gw-cosmological-strain-data": (icon_cosmological_strain_data, "item", (0.45, -1, 0.9)),
    # The mod's tab in the crafting menu and Factoriopedia.
    "gwifo": (icon_weber_bar, "group", (0.55, -1, 0.75)),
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
