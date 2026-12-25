"""
Shared materials and shapes for the icon models (icons.py and the era modules beside it).
Units are metres, z up. Each shape adds its objects to the scene and returns the main one.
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

box, cyl, ring, cone = H.box, H.cyl, H.ring, H.cone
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
# More materials, for the detectors of eras 1 to 3
# ---------------------------------------------------------------------------

M.update({
    "silica": H.material("fused silica", (0.75, 0.86, 0.96), roughness=0.1, transmission=0.3),
    "sapphire": H.material("sapphire", (0.15, 0.35, 0.95), roughness=0.08, transmission=0.45),
    "silicon": H.gritty("silicon", (0.22, 0.24, 0.3), metallic=0.85, roughness=0.22, dirt=0.05),
    "coating": H.gritty("dielectric coating", (0.6, 0.38, 0.85), metallic=0.7, roughness=0.15, dirt=0.02),
    "coating_gold": H.gritty("gold coating", (0.95, 0.72, 0.3), metallic=1.0, roughness=0.2, dirt=0.02),
    "beam": H.glow("laser beam", (1.0, 0.12, 0.05), 1.0),
    "beam_green": H.glow("green beam", (0.25, 1.0, 0.35), 1.4),
    "beam_blue": H.glow("blue-green beam", (0.2, 0.75, 1.0), 1.5),
    "beam_violet": H.glow("violet beam", (0.75, 0.35, 1.0), 1.6),
    "white": H.gritty("white paint", (0.75, 0.76, 0.78), roughness=0.4, paint=True, wear=0.3, dirt=0.3),
    "blue_paint": H.gritty("blue paint", (0.08, 0.2, 0.55), roughness=0.4, paint=True, wear=0.4, dirt=0.3),
    "orange_paint": H.gritty("orange paint", (0.9, 0.35, 0.05), roughness=0.4, paint=True, wear=0.4, dirt=0.3),
    "violet_paint": H.gritty("violet paint", (0.3, 0.08, 0.45), roughness=0.4, paint=True, wear=0.4, dirt=0.3),
    "red_paint": H.gritty("red paint", (0.5, 0.04, 0.03), roughness=0.4, paint=True, wear=0.4, dirt=0.3),
    "copper": H.gritty("copper", (0.85, 0.45, 0.25), metallic=1.0, roughness=0.3, dirt=0.15),
    "gold": H.gritty("gold", (1.0, 0.75, 0.3), metallic=1.0, roughness=0.25, dirt=0.05),
    "navy": H.gritty("navy enamel", (0.02, 0.05, 0.16), roughness=0.25, dirt=0.05),
    "silver": H.gritty("silver", (0.82, 0.83, 0.86), metallic=1.0, roughness=0.22, dirt=0.05),
    "ocean": H.material("ocean", (0.04, 0.18, 0.55), roughness=0.3),
    "land": H.gritty("land", (0.2, 0.42, 0.15), roughness=0.8, dirt=0.3),
    "rock": H.gritty("rock", (0.13, 0.13, 0.135), roughness=0.9, dirt=0.8, grain=1.4),
    "rock_dark": H.gritty("dark rock", (0.06, 0.06, 0.065), roughness=0.9, dirt=0.8, grain=1.4),
    "snow": H.material("snow", (0.92, 0.94, 0.97), roughness=0.6),
    "tunnel": H.material("tunnel dark", (0.01, 0.01, 0.012), roughness=1.0),
    "screen": H.material("screen", (0.01, 0.02, 0.03), roughness=0.3),
    "solar": H.gritty("solar cells", (0.03, 0.07, 0.25), metallic=0.6, roughness=0.2, dirt=0.05),
    "foil": H.gritty("gold foil", (0.75, 0.38, 0.03), metallic=1.0, roughness=0.35, dirt=0.1, grain=2.0),
    "cold": H.glow("cold glow", (0.35, 0.75, 1.0), 1.0),
    "heat": H.glow("heat glow", (1.0, 0.07, 0.0), 0.8),
    "trace": H.glow("trace", (0.3, 0.9, 1.0), 1.2),
    "trace_dim": H.glow("dim trace", (0.4, 0.45, 0.5), 0.6),
    "white_glow": H.glow("white light", (1.0, 0.95, 0.85), 2.2),
    "nd_yag": H.material("Nd:YAG crystal", (0.75, 0.35, 0.7), roughness=0.1, transmission=0.5),
    "rubber_blue": H.gritty("viton", (0.06, 0.08, 0.12), roughness=0.8, dirt=0.3),
    "grass": H.gritty("grass", (0.08, 0.2, 0.05), roughness=0.9, dirt=0.4),
    "star_hot": H.glow("hot star", (1.0, 0.6, 0.2), 1.3),
    "star_cool": H.glow("blue-white star", (0.45, 0.65, 1.0), 1.2),
    "pulsar_beam": H.glow("pulsar beam", (0.5, 0.8, 1.0), 0.9),
    "magnet": H.gritty("magnet red", (0.6, 0.06, 0.05), roughness=0.4, paint=True, wear=0.2, dirt=0.2),
})


# ---------------------------------------------------------------------------
# More shapes
# ---------------------------------------------------------------------------

def rod(name, p0, p1, r, mat, verts=32, bevel=0.0):
    """A cylinder from p0 to p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    o = cyl(name, r, d.length, tuple((p0 + p1) / 2), mat, verts=verts, bevel=bevel)
    o.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    return o


def beam(points, r=0.045, mat=None):
    """A laser beam through points."""
    return line("beam", points, r, mat or M["beam"])


def facing(axis):
    """The rotation that turns a disc's z axis along axis: "x", "y", "z", or an angle in
    the xy plane in radians."""
    if axis == "x":
        return AXIS_X
    if axis == "y":
        return AXIS_Y
    if axis == "z":
        return (0, 0, 0)
    return (0, math.pi / 2, axis)


def mirror(loc, r=0.4, thick=0.22, axis="x", body=None, face=None, mount=None, cell=True):
    """A mirror or test mass: a disc of glass with a coated face, on a post down to
    mount (a height) if mount is given."""
    rot = facing(axis)
    o = cyl("mirror", r, thick, loc, body or M["silica"], rot=rot, verts=64, bevel=0.01)
    d = Euler(rot).to_matrix() @ Vector((0, 0, 1))
    cyl("coating", r * 0.92, 0.012, tuple(Vector(loc) - d * (thick / 2 + 0.004)), face or M["coating"], rot=rot,
        verts=64, bevel=0)
    if cell:
        ring("mirror cell", r + 0.04, r - 0.01, thick * 0.6, loc, M["steel_dark"], rot=rot, verts=64)
    if mount is not None:
        rod("mirror post", (loc[0], loc[1], mount), (loc[0], loc[1], loc[2] - r), 0.06, M["steel"])
        cyl("post foot", 0.16, 0.06, (loc[0], loc[1], mount + 0.03), M["steel_dark"], verts=24)
    return o


def table(w, d, z=0.0, holes=True, cx=0.0, cy=0.0):
    """An optical breadboard centred on (cx, cy), its top at z."""
    box("breadboard", (w, d, 0.18), (cx, cy, z - 0.09), M["panel"], bevel=0.02)
    if holes:
        for i in range(int(w / 0.5)):
            for j in range(int(d / 0.5)):
                cyl("hole", 0.03, 0.01, (cx - w / 2 + 0.25 + i * 0.5, cy - d / 2 + 0.25 + j * 0.5, z), M["steel"],
                    verts=8, bevel=0)


def laser_head(loc, length=1.2, angle=0.0, mat=None, h=0.36):
    """A laser's box, emitting along angle (radians, in the xy plane) from its front."""
    x, y, z = loc
    rot = (0, 0, angle)
    box("laser body", (length, h * 1.2, h), (x, y, z), mat or M["white"], bevel=0.03, rot=rot)
    fx, fy = x + math.cos(angle) * length / 2, y + math.sin(angle) * length / 2
    cyl("laser aperture", h * 0.25, 0.1, (fx, fy, z), M["steel_dark"], rot=(0, math.pi / 2, angle), verts=24)
    box("laser label", (length * 0.4, 0.01, h * 0.3), (x - math.sin(angle) * h * 0.61, y + math.cos(angle) * -h * 0.61,
        z), M["hazard"], bevel=0, rot=rot)
    return (fx, fy, z)


def chamber(loc, r=0.55, h=1.1, mat=None, dome=True):
    """A vacuum chamber: a vertical cylinder with a domed lid."""
    x, y, z = loc
    cyl("chamber", r, h, (x, y, z + h / 2), mat or M["steel"], verts=48, bevel=0.01)
    ring("chamber flange", r + 0.06, r - 0.02, 0.08, (x, y, z + h * 0.78), M["steel_dark"], verts=48)
    if dome:
        s = sphere("chamber dome", r, (x, y, z + h), mat or M["steel"])
        s.scale = (1, 1, 0.55)
    return z + h


def tube(p0, p1, r=0.16, mat=None, rings=0.6):
    """A beam tube from p0 to p1, with a stiffening ring every rings metres."""
    p0, p1 = Vector(p0), Vector(p1)
    o = rod("beam tube", p0, p1, r, mat or M["tube"], verts=32)
    if rings:
        d = p1 - p0
        n = max(1, int(d.length / rings))
        for i in range(1, n):
            c = p0 + d * (i / n)
            rr = rod("tube ring", c - d.normalized() * 0.03, c + d.normalized() * 0.03, r * 1.12, M["steel_dark"],
                     verts=32)
    return o


def l_detector(arm=4.0, r=0.5, mat=None, end_mat=None, tube_r=0.16, ground=True, beams=False, z=0.0):
    """A kilometre detector: a main chamber, two arms of beam tube, and an end station at
    the end of each."""
    if ground:
        box("site", (arm + 1.6, arm + 1.6, 0.1), (arm / 2, arm / 2, z - 0.05), M["panel"], bevel=0.02)
    top = chamber((0, 0, z), r=r * 1.2, h=r * 2.2, mat=mat)
    tz = z + r * 0.9
    tube((r * 1.2, 0, tz), (arm, 0, tz), tube_r)
    tube((0, r * 1.2, tz), (0, arm, tz), tube_r)
    for x, y in ((arm, 0), (0, arm)):
        chamber((x, y, z), r=r, h=r * 2, mat=end_mat or mat)
    if beams:
        beam([(0, 0, top + 0.4), (arm, 0, top + 0.4)], 0.04)
        beam([(0, 0, top + 0.4), (0, arm, top + 0.4)], 0.04)
    return top


def michelson(arm=2.4, z=0.6, cavity=False, prm=False, srm=False, hl=None, base=True, laser_mat=None,
              beam_mat=None, unequal=0.0):
    """A Michelson interferometer on a breadboard: a laser to the west, the beamsplitter at
    the origin, arms to the east and the north, and a photodiode to the south. cavity adds
    input test masses, prm a power-recycling mirror, srm a signal-recycling mirror. hl
    names a mirror to draw in gold: "prm", "srm", "bs", "x" or "y". unequal shortens the
    north arm by that much."""
    bm = beam_mat or M["beam"]
    gold = M["coating_gold"]
    lx = -arm * 0.75
    pz = -arm * 0.6
    if base:
        x0, x1, y0, y1 = lx - 1.0, arm + 0.5, pz - 0.4, arm + 0.4
        table(x1 - x0, y1 - y0, holes=False, cx=(x0 + x1) / 2, cy=(y0 + y1) / 2)
    laser_head((lx - 0.4, 0, z), 0.8, mat=laser_mat)
    bs = cyl("beamsplitter", 0.42, 0.1, (0, 0, z), M["silica"], rot=(0, math.pi / 2, -math.pi / 4), verts=48)
    if hl == "bs":
        bs.data.materials[0] = gold
    rod("beamsplitter post", (0, 0, 0), (0, 0, z - 0.3), 0.05, M["steel"])
    ey = arm - unequal
    mirror((arm, 0, z), 0.42, 0.2, "x", face=gold if hl == "x" else None, mount=0)
    mirror((0, ey, z), 0.42, 0.2, "y", face=gold if hl == "y" else None, mount=0)
    beam([(lx, 0, z), (arm - 0.08, 0, z)], 0.06, bm)
    beam([(0, 0, z), (0, ey - 0.08, z)], 0.06, bm)
    if cavity:
        mirror((arm * 0.35, 0, z), 0.26, 0.14, "x", mount=0)
        mirror((0, arm * 0.35, z), 0.26, 0.14, "y", mount=0)
        beam([(arm * 0.35, 0, z), (arm, 0, z)], 0.08, bm)
        beam([(0, arm * 0.35, z), (0, ey, z)], 0.08, bm)
    if prm:
        mirror((lx * 0.5, 0, z), 0.42, 0.2, "x", face=gold if hl == "prm" else None, mount=0)
        beam([(lx * 0.5, 0, z), (0, 0, z)], 0.12 if hl == "prm" else 0.08, M["white_glow"] if hl == "prm" else bm)
    if srm:
        mirror((0, pz * 0.55, z), 0.42, 0.2, "y", face=gold if hl == "srm" else None, mount=0)
        beam([(0, 0, z), (0, pz * 0.55, z)], 0.1, M["beam_violet"])
    beam([(0, 0, z), (0, pz + 0.1, z)], 0.04, bm)
    box("photodiode", (0.3, 0.2, 0.3), (0, pz, z), M["cabinet"], bevel=0.02)
    cyl("photodiode eye", 0.08, 0.04, (0, pz + 0.11, z), M["lamp"], rot=AXIS_Y, verts=16, bevel=0)
    rod("photodiode post", (0, pz, 0), (0, pz, z - 0.15), 0.05, M["steel"])


def plot(points, mat=None, w=3.0, h=2.0, extra=(), grid=True):
    """A screen standing in the xz plane, facing -y, with axes and a curve through
    points in the unit square. extra holds more (points, material) curves."""
    box("screen", (w + 0.3, 0.12, h + 0.3), (0, 0.06, h / 2), M["cabinet"], bevel=0.03)
    box("screen face", (w, 0.02, h), (0, -0.01, h / 2), M["screen"], bevel=0)
    if grid:
        for i in range(1, 4):
            box("grid", (0.012, 0.01, h * 0.9), (-w / 2 + w * i / 4, -0.025, h / 2), M["trace_dim"], bevel=0)
            box("grid", (w * 0.9, 0.01, 0.012), (0, -0.025, h * i / 4), M["trace_dim"], bevel=0)

    def to3(p):
        return (-w / 2 + 0.1 + p[0] * (w - 0.2), -0.05, 0.1 + p[1] * (h - 0.2))

    line("curve", [to3(p) for p in points], 0.035, mat or M["trace"])
    for pts, m in extra:
        line("curve", [to3(p) for p in pts], 0.03, m)


def noise_curve(floor=0.25, wall=0.15, n=60):
    """A detector's noise curve in log-log axes, in the unit square: the seismic wall on
    the left, a floor, and shot noise rising to the right."""
    pts = []
    for i in range(n + 1):
        x = i / n
        y = floor + wall / max(x, 0.04) ** 1.6 * 0.02 + 0.5 * x ** 2.2
        pts.append((x, min(y, 0.95)))
    return pts


def medal(r=1.6):
    """A milestone's medal: a navy disc in a silver rim, standing in the xz plane and
    facing -y, with ribbon tails below. Its centre is at (0, 0, 0); a motif goes in front,
    at y < -0.1."""
    cyl("medal", r, 0.16, (0, 0.1, 0), M["navy"], rot=AXIS_Y, verts=96, bevel=0.02)
    torus("medal rim", r, 0.12, (0, 0.02, 0), M["silver"], rot=AXIS_Y)
    for i in range(24):
        a = 2 * math.pi * i / 24
        sphere("rim bead", 0.06, (r * 0.86 * math.cos(a), -0.02, r * 0.86 * math.sin(a)), M["silver"], segments=12)
    for sx, mat in ((-1, M["blue_paint"]), (1, M["orange_paint"])):
        box("ribbon", (0.5, 0.05, 1.3), (sx * 0.4, 0.25, -r - 0.35), mat, bevel=0.01, rot=(0, sx * 0.3, 0))


def flat_line(name, pts, r, mat, y=-0.2):
    """A line in the xz plane at depth y, from (x, z) points."""
    return line(name, [(x, y, z) for x, z in pts], r, mat)


def chirp_points(x0=-1.1, x1=1.1, amp=0.7, cycles=7, ring_down=True, n=160):
    """A binary's chirp as (x, z) points: rising in frequency and amplitude to the
    merger, then ringing down."""
    pts = []
    for i in range(n + 1):
        t = i / n
        if t < 0.82:
            u = t / 0.82
            a = amp * (0.25 + 0.75 * u ** 3)
            ph = cycles * 2 * math.pi * (1 - (1 - u) ** 0.6)
        elif ring_down:
            u = (t - 0.82) / 0.18
            a = amp * math.exp(-4 * u)
            ph = cycles * 2 * math.pi + u * 3 * 2 * math.pi
        else:
            break
        pts.append((x0 + (x1 - x0) * t, a * math.sin(ph)))
    return pts


def star(loc, r, mat=None, rays=False):
    """A glowing star."""
    s = sphere("star", r, loc, mat or M["sun"])
    if rays:
        for i in range(8):
            a = 2 * math.pi * i / 8
            d = Vector((math.cos(a), 0, math.sin(a)))
            rod("ray", Vector(loc) + d * r * 1.2, Vector(loc) + d * r * (2.0 if i % 2 else 1.6), r * 0.08, mat or M["sun"],
                verts=8)
    return s


def black_hole_ball(loc, r, ring_mat=None):
    """A black hole as a dark ball in a glowing ring."""
    sphere("horizon", r, loc, M["void"])
    torus("photon ring", r * 1.12, r * 0.07, loc, ring_mat or M["photon"], rot=(math.radians(75), 0, 0))


def neutron_star(loc, r, beams=True, mat=None):
    """A neutron star with its two radio beams, along z."""
    x, y, z = loc
    sphere("neutron star", r, loc, mat or M["star_cool"])
    if beams:
        cone("pulsar beam", 0.0, r * 0.9, r * 3.5, (x, y, z + r * 1.75), M["pulsar_beam"])
        cone("pulsar beam", r * 0.9, 0.0, r * 3.5, (x, y, z - r * 1.75), M["pulsar_beam"])


def satellite(loc, s=1.0, panels=True):
    """A satellite: a gold-foil body with two solar wings."""
    x, y, z = loc
    box("satellite body", (0.9 * s, 0.9 * s, 1.0 * s), loc, M["foil"], bevel=0.03 * s)
    if panels:
        for sx in (-1, 1):
            rod("panel arm", (x + sx * 0.45 * s, y, z), (x + sx * 0.8 * s, y, z), 0.04 * s, M["steel"])
            box("solar wing", (1.6 * s, 0.05 * s, 0.8 * s), (x + sx * 1.6 * s, y, z), M["solar"], bevel=0.01 * s)
            for k in range(1, 4):
                box("wing rib", (0.02 * s, 0.07 * s, 0.8 * s), (x + sx * (0.8 + 0.4 * k) * s, y, z), M["silver"],
                    bevel=0)
    return z + 0.5 * s


def earth(loc, r=1.5):
    """The Earth: a blue ball with a few continents."""
    sphere("earth", r, loc, M["ocean"])
    rnd = random.Random(7)
    for i in range(9):
        a, b = rnd.uniform(0, 2 * math.pi), rnd.uniform(-1.0, 1.0)
        d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
        s = sphere("continent", r * rnd.uniform(0.25, 0.45), tuple(Vector(loc) + d * r * 0.86), M["land"], segments=24)
        s.scale = (1, 1, 0.9)


def mountain(loc, r=2.0, h=1.8, snow=True):
    x, y, z = loc
    o = cone("mountain", r, 0.0, h, (x, y, z + h / 2), M["rock"], verts=7)
    o.rotation_euler = (0, 0, 0.3)
    if snow:
        c = cone("snow cap", r * 0.32, 0.0, h * 0.32, (x, y, z + h * 0.84), M["snow"], verts=7)
        c.rotation_euler = (0, 0, 0.3)
    return o


def rock_block(w=3.4, d=2.0, h=2.4, z_top=0.0, cx=0.0, cy=0.0, grass=True):
    """A block of ground cut away to show what is under it, with a grass top unless
    grass is false."""
    layers = [(M["rock"], 0.45), (M["rock_dark"], 0.3), (M["rock"], 0.25)]
    g = 0.12 if grass else 0.0
    z = z_top - g
    if grass:
        box("grass", (w, d, g), (cx, cy, z_top - g / 2), M["grass"], bevel=0.01)
    for mat, share in layers:
        t = (h - g) * share
        box("stratum", (w, d, t), (cx, cy, z - t / 2), mat, bevel=0.005)
        z -= t
    return z


def pendulum(loc, mass_r=0.45, length=1.6, wires=2, mat=None, frame=True, wire_mat=None):
    """A test mass hung on wires from a frame's crossbar. Returns the mass's centre."""
    x, y, z = loc
    top = z + length
    if frame:
        box("crossbar", (1.6, 0.18, 0.16), (x, y, top + 0.08), M["frame"], bevel=0.02)
        for sx in (-1, 1):
            box("frame leg", (0.14, 0.14, top + 0.16 - (z - mass_r - 0.4)), (x + sx * 0.72, y, (top + 0.16 +
                z - mass_r - 0.4) / 2), M["frame"], bevel=0.02)
        box("frame foot", (1.8, 0.6, 0.1), (x, y, z - mass_r - 0.45), M["frame"], bevel=0.02)
    cz = z
    mirror((x, y, cz), mass_r, mass_r * 0.9, "y", body=mat)
    for sx in ((-1, 1) if wires == 2 else (0,)):
        line("suspension wire", [(x + sx * mass_r * 0.95, y + 0.0, cz), (x + sx * mass_r * 0.6, y, top)], 0.012,
             wire_mat or M["wire"])
    return (x, y, cz)


def coil(loc, r=0.12, length=0.25, axis="y"):
    """A coil-and-magnet actuator."""
    o = cyl("coil", r, length, loc, M["copper"], rot=facing(axis), verts=24)
    cyl("coil core", r * 0.5, length * 1.3, loc, M["steel_dark"], rot=facing(axis), verts=16)
    return o


def ellipse_flat(name, a, b, cx, cz, mat, r=0.04, rot=0.0, y=-0.2, n=72):
    """An ellipse in the xz plane, as for squeezed light's noise in phase space."""
    pts = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        u, v = a * math.cos(t), b * math.sin(t)
        pts.append((cx + u * math.cos(rot) - v * math.sin(rot), cz + u * math.sin(rot) + v * math.cos(rot)))
    return flat_line(name, pts, r, mat, y)


def book(loc, w=1.6, d=2.2, t=0.35, cover=None, rot=0.0):
    """A closed book lying flat."""
    x, y, z = loc
    box("book cover", (w, d, t), (x, y, z + t / 2), cover or M["blue_paint"], bevel=0.03, rot=(0, 0, rot))
    box("book pages", (w - 0.06, d - 0.12, t - 0.08), (x + 0.05, y, z + t / 2), M["paper"], bevel=0.01,
        rot=(0, 0, rot))
    return z + t


def frost(loc, r, n=14, seed=1):
    """Frost crystals scattered on a surface round loc."""
    rnd = random.Random(seed)
    for i in range(n):
        a = rnd.uniform(0, 2 * math.pi)
        p = Vector(loc) + Vector((math.cos(a) * r * rnd.uniform(0.5, 1), math.sin(a) * r * rnd.uniform(0.5, 1),
                                  rnd.uniform(-r, r) * 0.6))
        s = sphere("frost", r * rnd.uniform(0.05, 0.1), tuple(p), M["frost"], segments=8)


def wave_line(name, x0, x1, z, amp, cycles, mat, r=0.04, y=-0.2, n=120):
    pts = [(x0 + (x1 - x0) * i / n, z + amp * math.sin(cycles * 2 * math.pi * i / n)) for i in range(n + 1)]
    return flat_line(name, pts, r, mat, y)


def noisy_line(name, x0, x1, z, amp, mat, r=0.03, y=-0.2, n=80, seed=3):
    rnd = random.Random(seed)
    pts = [(x0 + (x1 - x0) * i / n, z + amp * rnd.uniform(-1, 1)) for i in range(n + 1)]
    return flat_line(name, pts, r, mat, y)


def label(body, size, loc, mat=None, rot=(math.pi / 2, 0, 0), extrude=0.08):
    """Raised lettering, standing in the xz plane facing -y unless rot says otherwise."""
    return text("label", body, size, loc, mat or M["silver"], rot=rot, extrude=extrude)


def open_cylinder(name, r, length, loc, mat, axis="x", verts=48):
    """A thin-walled cylinder with its front half (towards -y, or towards -x for a
    cylinder along y) cut away, to show what is inside."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=False, segments=verts, radius1=r, radius2=r, depth=length)
    # Along z for now: drop the half that will face the camera once turned.
    cut = (lambda v: v.co.y < -0.01) if axis in ("x", "z") else (lambda v: v.co.x < -0.01)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if cut(v)], context="VERTS")
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    H.link(o)
    o.location = loc
    o.rotation_euler = {"x": (0, math.pi / 2, 0), "y": (math.pi / 2, 0, 0), "z": (0, 0, 0)}[axis]
    sol = o.modifiers.new("thickness", "SOLIDIFY")
    sol.thickness = 0.05
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def filled_ellipse(name, a, b, loc, mat, rot=0.0, depth=0.05):
    """A filled ellipse standing in the xz plane, facing -y."""
    o = cyl(name, 1.0, depth, loc, mat, rot=(math.pi / 2, rot, 0), verts=64, bevel=0)
    o.scale = (a, b, 1)
    return o


def snowflake(loc, r=0.6, mat=None):
    """A six-armed snowflake in the xz plane, the mark of something cold."""
    x0, y0, z0 = loc
    mat = mat or M["cold"]
    for k in range(6):
        a = k * math.pi / 3
        d = (math.cos(a), math.sin(a))
        rod("flake arm", (x0, y0, z0), (x0 + d[0] * r, y0, z0 + d[1] * r), r * 0.07, mat, verts=8)
        for t in (0.5, 0.75):
            bx, bz = x0 + d[0] * r * t, z0 + d[1] * r * t
            for s in (-1, 1):
                e = (math.cos(a + s * 0.8), math.sin(a + s * 0.8))
                rod("flake branch", (bx, y0, bz), (bx + e[0] * r * 0.25, y0, bz + e[1] * r * 0.25), r * 0.05, mat,
                    verts=8)
