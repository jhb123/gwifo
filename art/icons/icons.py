"""
Procedural Blender models for the mod's icons: the technologies and the strain data.
Each icon is one function in ICONS, a small scene lit and drawn like the buildings
(ham_chamber.py), and the prologue's icons reuse the Weber bar (art/parts/weber_bar.py).
The prologue and the strain data are here; era1.py, era2.py, era3.py and kagra.py hold
the rest, and kit.py the materials and shapes they share.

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

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F401,F403  (the materials M and the shapes)
from kit import H, W, M, AXIS_X, line, sphere, torus, text, surface_grid, well, ellipse, sheet, bar_only  # noqa: E402
import era1  # noqa: E402
import era2  # noqa: E402
import era3  # noqa: E402
import kagra  # noqa: E402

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
# The kilometre detector's components, which go inside its chambers
# ---------------------------------------------------------------------------

def icon_seismic_isolation_stack():
    """Initial LIGO's passive stack: steel plates on springs, three layers of them, under
    the optics table."""
    w, d = 2.2, 1.6
    z = 0.0
    for k in range(3):
        box("stack plate", (w - 0.15 * k, d - 0.1 * k, 0.26), (0, 0, z + 0.13), M["steel"], bevel=0.03)
        z += 0.26
        if k == 2:
            break
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * (w / 2 - 0.35 - 0.07 * k), sy * (d / 2 - 0.3 - 0.05 * k)
                H.helix("stack spring", 0.13, 0.42, 4.5, 0.035, M["spring"], (x, y, z + 0.21), (0, 0, 0))
                cyl("spring seat", 0.17, 0.04, (x, y, z + 0.02), M["rubber"], verts=24)
                cyl("spring seat", 0.17, 0.04, (x, y, z + 0.4), M["rubber"], verts=24)
        z += 0.42
    # The optics table on top, with an optic on it so it reads as what the stack holds up.
    table(w - 0.2, d - 0.1, z + 0.18)
    mirror((0.2, 0.0, z + 0.62), r=0.3, thick=0.18, axis="y", mount=z + 0.18)


def icon_beam_splitter():
    """A beamsplitter in its mount at 45 degrees, one beam in and two out at right angles."""
    a = math.radians(45)
    o = cyl("splitter", 0.75, 0.16, (0, 0, 1.0), M["silica"], rot=(0, math.pi / 2, a), verts=64, bevel=0.01)
    cyl("splitter coating", 0.69, 0.012, (-0.085 * math.cos(a), -0.085 * math.sin(a), 1.0), M["coating_gold"],
        rot=(0, math.pi / 2, a), verts=64, bevel=0)
    ring("splitter cell", 0.8, 0.72, 0.12, (0, 0, 1.0), M["steel_dark"], rot=(0, math.pi / 2, a), verts=64)
    rod("splitter post", (0, 0, 0.1), (0, 0, 0.25), 0.09, M["steel"])
    cyl("post foot", 0.4, 0.1, (0, 0, 0.05), M["steel_dark"], verts=32)
    box("splitter fork", (0.16, 0.16, 0.2), (0, 0, 0.27), M["steel_dark"], bevel=0.02)
    # In from the west; through to the east and reflected to the north.
    beam([(-1.3, 0, 1.0), (0, 0, 1.0)], 0.08)
    beam([(0, 0, 1.0), (1.2, 0, 1.0)], 0.065)
    beam([(0, 0, 1.0), (0, 1.2, 1.0)], 0.065)
    return o


def icon_test_mass():
    """An initial LIGO test mass: a fused silica cylinder slung in a single loop of wire,
    with the magnets that steer it glued to its back."""
    r, t = 0.9, 0.9
    cyl("test mass", r, t, (0, 0, 1.2), M["silica"], rot=AXIS_Y, verts=64, bevel=0.02)
    cyl("coating", r * 0.92, 0.012, (0, -t / 2 - 0.006, 1.2), M["coating"], rot=AXIS_Y, verts=64, bevel=0)
    # The wire sling: down one side, under the mass, and up the other, to the clamp above.
    pts = []
    for i in range(33):
        ang = math.pi * i / 32
        pts.append((-(r + 0.03) * math.cos(ang), 0.0, 1.2 - (r + 0.03) * math.sin(ang)))
    line("sling", [(-0.3, 0.0, 2.7)] + pts + [(0.3, 0.0, 2.7)], 0.03, M["steel"])
    box("wire clamp", (0.9, 0.3, 0.2), (0, 0, 2.75), M["steel_dark"], bevel=0.03)
    # Magnets on the back face, which coils on the cage beside it push.
    for ang in (45, 135, 225, 315):
        a = math.radians(ang)
        cyl("magnet", 0.09, 0.14, (0.62 * math.cos(a), t / 2 + 0.06, 1.2 + 0.62 * math.sin(a)), M["magnet"],
            rot=AXIS_Y, verts=16)
    # A side magnet, which the side coil uses.
    cyl("side magnet", 0.09, 0.14, (r + 0.06, 0, 1.2), M["magnet"], rot=AXIS_X, verts=16)


def icon_photodetector():
    """A photodetector: a diode in an anodised housing behind a lens tube, the beam going
    in at the front and the signal out on a cable."""
    box("detector body", (1.0, 1.0, 1.0), (0, 0.2, 0.75), M["blue_paint"], bevel=0.06)
    box("detector lid", (1.04, 1.04, 0.08), (0, 0.2, 1.25), M["steel_dark"], bevel=0.02)
    cyl("lens tube", 0.26, 0.7, (0, -0.6, 0.75), M["steel_dark"], rot=AXIS_Y, verts=48)
    ring("lens tube ring", 0.3, 0.2, 0.08, (0, -0.94, 0.75), M["steel"], rot=AXIS_Y, verts=48)
    cyl("lens", 0.2, 0.02, (0, -0.95, 0.75), M["silica"], rot=AXIS_Y, verts=48, bevel=0)
    beam([(0, -2.2, 0.75), (0, -0.95, 0.75)], 0.06)
    # The diode's signal out of the side through a connector.
    cyl("connector", 0.11, 0.25, (0.62, 0.2, 0.9), M["gold"], rot=AXIS_X, verts=24)
    line("signal cable", [(0.75, 0.2, 0.9), (1.1, 0.2, 0.85), (1.2, -0.3, 0.3), (1.0, -0.8, 0.08)], 0.06,
         M["cable"], smooth=True)
    cyl("power lamp", 0.07, 0.03, (-0.3, -0.31, 1.0), M["lamp"], rot=AXIS_Y, verts=16, bevel=0)
    rod("detector post", (0, 0.2, 0.0), (0, 0.2, 0.25), 0.12, M["steel"])
    cyl("post foot", 0.4, 0.06, (0, 0.2, 0.03), M["steel_dark"], verts=32)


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
    "gw-seismic-isolation-stack": (icon_seismic_isolation_stack, "item", (0.55, -1, 0.7)),
    "gw-beam-splitter": (icon_beam_splitter, "item", (0.45, -1, 0.75)),
    # Seen from behind, where the magnets are.
    "gw-test-mass": (icon_test_mass, "item", (0.75, 1, 0.5)),
    "gw-photodetector": (icon_photodetector, "item", (0.7, -1, 0.6)),
    # The mod's tab in the crafting menu and Factoriopedia.
    "gwifo": (icon_weber_bar, "group", (0.55, -1, 0.75)),
}
# The technologies of eras 1 to 3 and the KAGRA track, each in a module of its own.
for era in (era1, era2, era3, kagra):
    ICONS.update(era.ICONS)


def camera(objs, direction, fill=0.95, res=512):
    """An orthographic camera along direction, framed on objs."""
    # Bring scales set after an object was made, and the text's layout, up to date first.
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type in ("MESH", "CURVE", "FONT")
           for c in o.evaluated_get(graph).bound_box]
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
