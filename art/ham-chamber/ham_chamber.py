"""
Procedural Blender model of an Advanced LIGO HAM chamber, its HEPI seismic isolation,
and the beam tube, for the mod's game art. After Matichard et al. 2015 (Class. Quantum
Grav. 32 185003, arXiv:1502.06300), fig. 2, and LIGO-D0901094.

Run through just render-art, or one view at a time:
  blender -b -P art/ham-chamber/ham_chamber.py -- --view sprite-chamber --out OUT [--paint yellow] [--cryo 1]

For a quick look at one tube variant, add --only NAME (a key of TUBE_VARIANTS) to the
sprite-tubes view.

Views:
  sprite-chamber  the chamber on its deck with a beam port on each side, for the 5x5
                  vertex chamber (blue paint) and end station (yellow paint)
  sprite-tubes    the 16 beam tube variants
  sprite-lamps    the green and red arm status lamps
  icon-chamber    a 3/4 view of the chamber for the item icon
  icon-tube       a 3/4 view of a tube piece for the item icon
  sprite-pumps    the five pump chambers, each along and across the screen
  icon-pump       a 3/4 view of one pump chamber (--pump turbo|ion|cryo|tsp|neg)
  sprite-bench    the prototype's 1x1 parts (BENCH_PARTS)
  sprite-bench-tubes  the 16 variants of the prototype's beam tube
  icon-bench      a 3/4 view of one of the prototype's parts (--part, or beam-tube)

Each sprite view writes OUT-main.png (the objects), OUT-shadow.png (only their shadow
on the ground), OUT-glow.png (only the glowing parts: the arm lamps) and OUT.json (where each
sprite sits in the render). make_sprites.py turns these into game sprites.

Only what the game can show is modelled: the closed chamber from above. Its insides,
the HAM-ISI table and the suspensions, are left out.

Units are metres, z up, floor at z = 0. Dimensions from D0901094: optic table top
1.529 m above the floor, beam line 0.325 m above the table, small access door 1.537 m
across; the paper gives the chamber as about 2.5 m high and wide. Everything else is
proportioned from the figures. In the game the chamber is drawn CHAMBER_SCALE times
its real size, so it fills a 5x5 entity. The chamber is light tight, so nothing on it
glows.

Materials are procedural and weathered: cavity grime from ambient occlusion, grime
rising from the floor, streaks on steel, chipped paint on edges, and fine bump.
"""

import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

# ---------------------------------------------------------------------------
# Arguments
# ---------------------------------------------------------------------------

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opts = {"view": "sprite-chamber", "out": "//render", "samples": "48"}
for i in range(0, len(argv) - 1, 2):
    opts[argv[i].lstrip("-")] = argv[i + 1]
VIEW = opts["view"]
VIEWS = ("sprite-chamber", "sprite-tubes", "sprite-lamps", "sprite-pumps", "icon-chamber", "icon-tube",
         "icon-pump", "sprite-bench", "sprite-bench-tubes", "icon-bench")
BENCH_VIEW = "bench" in VIEW
# art/laser/laser.py imports this module for its materials and render passes, and
# checks its own views.
if __name__ == "__main__" and VIEW not in VIEWS:
    sys.exit(f"unknown view {VIEW}; choose one of {', '.join(VIEWS)}")

# Game sprites. Factorio's art is a plain orthographic view from the south, 45 degrees
# down: a round storage tank's top is drawn about 0.7 times as tall as it is wide.
# One tile across is 1.6 m, so the 1.2 m tube fills three quarters of a tile and the
# chamber with its piers fits a 3x3 entity. A tile north to south must cover the same
# 64 px on screen, which at 45 degrees takes sqrt(2) times as much ground, so tiles are
# TILE_X across and TILE_Y deep in the model.
TILE = 1.6
TILE_X = TILE
TILE_Y = TILE * math.sqrt(2)
PX_PER_M = 64 / TILE
SUPERSAMPLE = 2
# Noise in the materials repeats every tile, so tube tiles join without a seam.
PERIOD = (TILE_X, TILE_Y)
PAINT = {"blue": (0.04, 0.09, 0.24), "yellow": (0.5, 0.33, 0.02)}[opts.get("paint", "blue")]
# The cryogenic vertex chamber and end station (scripts/detector/cryogenics.lua): the same
# chamber as a pale cryostat vessel, with two pulse-tube cold heads on top, frost where
# the cold reaches the ports, and an ice-blue band round it.
CRYO = opts.get("cryo") == "1"

# ---------------------------------------------------------------------------
# Dimensions
# ---------------------------------------------------------------------------

TABLE_TOP = 1.529           # D0901094
BEAM_Z = TABLE_TOP + 0.325  # D0901094: beam tube centre line above the table
SHELL_R = 1.25              # chamber about 2.5 m high and wide (Matichard 2015)
SHELL_Z = 1.95              # chamber axis height
SHELL_HALF = 0.85           # half length of the cylinder between the end flanges
DOME_DEPTH = 0.42
DOOR_R = 1.537 / 2          # small access door, D0901094
WALL = 0.025


# The real piers stand just beyond the domes. Here they sit in under the shell's lower
# edge, so the chamber can be drawn wide and still fit its footprint.
PIER_X, PIER_Y = 1.42, 0.98
TUBE_Y, TUBE_Z = 0.62, 0.98

# The game draws the chamber larger than life, so that it fills a CHAMBER_SIZE x
# CHAMBER_SIZE entity, and CHAMBER_SCALE gives the factor along x, y and z. The chamber
# is drawn 1.1 times wider than it is deep and tall, which reads as round at the base
# game's 45-degree view.
CHAMBER_SIZE = 5
CHAMBER_SCALE = (2.35, 2.15, 2.15)
DECK = 0.1     # height of the steel deck the chamber stands on
LINE_Z = 3.07  # height of the beam line along the tubes
# The chamber sinks into the deck by SINK (in its own units) so that its beam comes out
# at LINE_Z. Its piers are mostly hidden and the chamber sits low on the deck.
SINK = BEAM_Z - (LINE_Z - DECK) / CHAMBER_SCALE[2]

# ---------------------------------------------------------------------------
# Scene
# ---------------------------------------------------------------------------

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
COLLECTION = scene.collection


def link(obj):
    if obj.name not in COLLECTION.objects:
        COLLECTION.objects.link(obj)
    return obj


# ---------------------------------------------------------------------------
# Materials
# ---------------------------------------------------------------------------

def _node(nt, kind, **inputs):
    n = nt.nodes.new(kind)
    for k, v in inputs.items():
        if k == "operation":
            n.operation = v
        elif k == "data_type":
            n.data_type = v
        elif k == "blend_type":
            n.blend_type = v
        else:
            n.inputs[k].default_value = v
    return n


def _math(nt, op, a, b=None, c=None, clamp=False):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    n.use_clamp = clamp
    for i, v in enumerate((a, b, c)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def _mix(nt, a, b, fac, blend="MIX"):
    n = nt.nodes.new("ShaderNodeMix")
    n.data_type = "RGBA"
    n.blend_type = blend
    for sock, v in (("A", a), ("B", b)):
        if isinstance(v, tuple):
            n.inputs[sock].default_value = (*v, 1.0) if len(v) == 3 else v
        else:
            nt.links.new(v, n.inputs[sock])
    if isinstance(fac, (int, float)):
        n.inputs["Factor"].default_value = fac
    else:
        nt.links.new(fac, n.inputs["Factor"])
    return n.outputs["Result"]


def noise_coords(nt, coord, geo, sxy=1.0, sz=1.0):
    """
    Coordinates for a noise texture, scaled by sxy across and sz up.
    With PERIOD = (px, py) set, x and y wrap round circles px and py long, so the noise
    repeats every px in x and every py in y; the result is 4D, with z folded into W.
    Returns (vector, w); w is None for 3D noise.
    """
    if not PERIOD:
        if sxy == 1.0 and sz == 1.0:
            return coord.outputs["Object"], None
        mapping = _node(nt, "ShaderNodeMapping")
        mapping.inputs["Scale"].default_value = (sxy, sxy, sz)
        nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
        return mapping.outputs["Vector"], None
    sep = _node(nt, "ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs["Vector"])
    kx, ky = 2 * math.pi / PERIOD[0], 2 * math.pi / PERIOD[1]
    rx, ry = sxy / kx, sxy / ky
    ax = _math(nt, "MULTIPLY", sep.outputs["X"], kx)
    ay = _math(nt, "MULTIPLY", sep.outputs["Y"], ky)
    comb = _node(nt, "ShaderNodeCombineXYZ")
    nt.links.new(_math(nt, "MULTIPLY", _math(nt, "COSINE", ax), rx), comb.inputs["X"])
    nt.links.new(_math(nt, "MULTIPLY", _math(nt, "SINE", ax), rx), comb.inputs["Y"])
    nt.links.new(_math(nt, "MULTIPLY", _math(nt, "COSINE", ay), ry), comb.inputs["Z"])
    w = _math(nt, "MULTIPLY_ADD", sep.outputs["Z"], sz, _math(nt, "MULTIPLY", _math(nt, "SINE", ay), ry))
    return comb.outputs["Vector"], w


def noise(nt, coord, geo, scale, detail, roughness, sxy=1.0, sz=1.0):
    n = _node(nt, "ShaderNodeTexNoise", Scale=scale, Detail=detail, Roughness=roughness)
    vec, w = noise_coords(nt, coord, geo, sxy, sz)
    if w is not None:
        n.noise_dimensions = "4D"
        nt.links.new(w, n.inputs["W"])
    nt.links.new(vec, n.inputs["Vector"])
    return n


def material(name, color, metallic=0.0, roughness=0.5, alpha=1.0, emission=None, transmission=0.0):
    """A plain material, for glass, light, and the beam."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
    if transmission > 0 and "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 4.0
    return m


def gritty(name, color, metallic=0.0, roughness=0.55, paint=False, wear=0.6, dirt=0.7, streaks=0.0,
           grain=1.0, base_hook=None, worn=(0.52, 0.5, 0.47)):
    """
    A weathered material in the Factorio manner, built from procedural layers:
      blotches  large noise that varies the colour and roughness of the surface
      cavity    ambient occlusion fills crevices and inside corners with dark grime
      ground    grime that rises from the floor, thickest on low surfaces
      streaks   vertical run-marks, for big steel surfaces
      wear      for paint, chipped edges that show bare metal, from a bevel-normal edge mask
      grain     fine bump for pitted, cast, or brushed texture
    """
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    coord = _node(nt, "ShaderNodeTexCoord")
    geo = _node(nt, "ShaderNodeNewGeometry")

    blotch = noise(nt, coord, geo, 2.5, 12.0, 0.68)
    fine = noise(nt, coord, geo, 90.0 * grain, 6.0, 0.6)

    base = (*color, 1.0)
    col = base
    if base_hook:
        col = base_hook(nt, coord)
    # Blotches: +-18% in value.
    shade = _math(nt, "MULTIPLY_ADD", blotch.outputs["Fac"], 0.55, 0.7)
    tint = nt.nodes.new("ShaderNodeMix")
    tint.data_type = "RGBA"
    tint.blend_type = "MULTIPLY"
    tint.inputs["Factor"].default_value = 1.0
    if isinstance(col, tuple):
        tint.inputs["A"].default_value = col
    else:
        nt.links.new(col, tint.inputs["A"])
    comb = _node(nt, "ShaderNodeCombineColor")
    for ch in ("Red", "Green", "Blue"):
        nt.links.new(shade, comb.inputs[ch])
    nt.links.new(comb.outputs["Color"], tint.inputs["B"])
    col = tint.outputs["Result"]

    if streaks > 0:
        st = noise(nt, coord, geo, 3.0, 4.0, 0.5, sxy=22.0, sz=1.2)
        sfac = _math(nt, "MULTIPLY", _math(nt, "SUBTRACT", st.outputs["Fac"], 0.45, clamp=True), 2.2 * streaks,
                     clamp=True)
        col = _mix(nt, col, (0.2, 0.13, 0.07), sfac)   # rust-brown run marks

    # Cavity grime from ambient occlusion.
    ao = _node(nt, "ShaderNodeAmbientOcclusion", Distance=0.3)
    ao.samples = 12
    cavity = _math(nt, "SUBTRACT", 1.0, ao.outputs["AO"], clamp=True)
    cavity = _math(nt, "MULTIPLY", cavity, 2.6 * dirt, clamp=True)
    # Ground grime: thickest below 0.4 m, gone by 1.6 m, broken up by the blotches.
    sep = _node(nt, "ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs["Vector"])
    low = _node(nt, "ShaderNodeMapRange", **{"From Min": 0.2, "From Max": 1.6, "To Min": 0.75, "To Max": 0.0})
    nt.links.new(sep.outputs["Z"], low.inputs["Value"])
    ground = _math(nt, "MULTIPLY", low.outputs["Result"], blotch.outputs["Fac"])
    ground = _math(nt, "MULTIPLY", ground, 1.9 * dirt, clamp=True)
    grime = _math(nt, "MAXIMUM", cavity, ground)
    col = _mix(nt, col, (0.07, 0.055, 0.04), grime)

    metal = _node(nt, "ShaderNodeValue")
    metal.outputs[0].default_value = metallic
    metal_out = metal.outputs[0]
    rough = _math(nt, "MULTIPLY_ADD", blotch.outputs["Fac"], 0.3, roughness - 0.15)
    rough = _math(nt, "MAXIMUM", rough, _math(nt, "MULTIPLY", grime, 0.9))

    if paint and wear > 0:
        # Edges: where the bevelled normal departs from the true normal.
        bevel = _node(nt, "ShaderNodeBevel", Radius=0.012)
        bevel.samples = 6
        dot = nt.nodes.new("ShaderNodeVectorMath")
        dot.operation = "DOT_PRODUCT"
        nt.links.new(bevel.outputs["Normal"], dot.inputs[0])
        nt.links.new(geo.outputs["Normal"], dot.inputs[1])
        edge = _node(nt, "ShaderNodeMapRange", **{"From Min": 0.995, "From Max": 0.93, "To Min": 0.0, "To Max": 1.0})
        nt.links.new(dot.outputs["Value"], edge.inputs["Value"])
        # Chips: break the edge up with fine noise, plus a few scuffs on flat faces.
        chip = _math(nt, "MULTIPLY", edge.outputs["Result"], _math(nt, "GREATER_THAN", fine.outputs["Fac"], 0.47))
        scuff = _math(nt, "GREATER_THAN", _math(nt, "MULTIPLY", fine.outputs["Fac"], blotch.outputs["Fac"]), 0.36)
        chip = _math(nt, "MULTIPLY", _math(nt, "MAXIMUM", chip, _math(nt, "MULTIPLY", scuff, 0.8)), wear, clamp=True)
        col = _mix(nt, col, worn, chip)
        metal_out = _math(nt, "MAXIMUM", metal_out, chip)
        rough = _mix(nt, rough, (0.35, 0.35, 0.35), chip)

    nt.links.new(col, bsdf.inputs["Base Color"])
    nt.links.new(metal_out, bsdf.inputs["Metallic"])
    if hasattr(rough, "type") and rough.type == "RGBA":
        bw = nt.nodes.new("ShaderNodeRGBToBW")
        nt.links.new(rough, bw.inputs["Color"])
        rough = bw.outputs["Val"]
    nt.links.new(rough, bsdf.inputs["Roughness"])

    bump = _node(nt, "ShaderNodeBump", Strength=0.12, Distance=0.002)
    nt.links.new(fine.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def hazard(width=0.08):
    """A base-colour hook: diagonal yellow and black hazard stripes."""
    def hook(nt, coord):
        sep = _node(nt, "ShaderNodeSeparateXYZ")
        nt.links.new(coord.outputs["Object"], sep.inputs["Vector"])
        diag = _math(nt, "ADD", _math(nt, "ADD", sep.outputs["X"], sep.outputs["Y"]), sep.outputs["Z"])
        band = _math(nt, "LESS_THAN", _math(nt, "FRACT", _math(nt, "MULTIPLY", diag, 0.5 / width)), 0.5)
        return _mix(nt, (0.85, 0.62, 0.05), (0.04, 0.04, 0.04), band)
    return hook


def glow(name, color, strength):
    """A material that gives off light. Its name starts with "glow", which is how the
    glow pass finds it."""
    m = material("glow " + name, color, roughness=0.2, emission=color)
    m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = strength
    return m


M = {
    "steel": gritty("chamber steel", (0.36, 0.355, 0.34), metallic=0.75, roughness=0.55, streaks=0.8, dirt=0.8),
    "steel_dark": gritty("dark steel", (0.2, 0.2, 0.21), metallic=0.7, roughness=0.6, dirt=0.6),
    "deck": gritty("deck plate", (0.16, 0.16, 0.165), metallic=0.6, roughness=0.65, dirt=0.9, grain=1.6),
    "tube": gritty("beam tube steel", (0.4, 0.39, 0.37), metallic=0.8, roughness=0.5, streaks=0.6, dirt=0.7),
    "hepi": gritty("HEPI paint", PAINT, roughness=0.5, paint=True, wear=0.7),
    "spring": gritty("maraging steel", (0.5, 0.5, 0.5), metallic=1.0, roughness=0.35, dirt=0.4),
    "hazard": gritty("hazard stripes", (1, 1, 1), roughness=0.6, paint=True, wear=0.9, base_hook=hazard()),
    "rubber": gritty("rubber", (0.03, 0.03, 0.03), roughness=0.8, dirt=0.5),
    "concrete": gritty("concrete", (0.17, 0.16, 0.145), roughness=0.9, dirt=0.9, grain=0.6),
}
if CRYO:
    # A cryostat's vessel is painted, not bare: pale grey-white, cleaner than the chambers.
    M["steel"] = gritty("cryostat vessel", (0.62, 0.64, 0.64), metallic=0.35, roughness=0.42, paint=True,
                        wear=0.35, dirt=0.45, streaks=0.3)
    M["frost"] = material("frost", (0.86, 0.93, 0.98), roughness=0.85)
    M["ice_band"] = gritty("ice-blue paint", (0.22, 0.62, 0.86), roughness=0.45, paint=True, wear=0.5)
    M["cold_head"] = gritty("cold head", (0.55, 0.56, 0.57), metallic=0.9, roughness=0.3, dirt=0.3)
    M["copper"] = gritty("copper braid", (0.72, 0.38, 0.2), metallic=1.0, roughness=0.4, dirt=0.3)
    M["motor"] = gritty("cold head motor", (0.08, 0.09, 0.1), metallic=0.3, roughness=0.5, paint=True, wear=0.4)


# ---------------------------------------------------------------------------
# Primitives
# ---------------------------------------------------------------------------

def finish(obj, mat, bevel=0.0, smooth=False):
    obj.data.materials.append(mat)
    if bevel > 0:
        b = obj.modifiers.new("bevel", "BEVEL")
        b.width = bevel
        b.segments = 2
        b.limit_method = "ANGLE"
    if smooth:
        # Smooth the curved sides only: a cap facing along the local z axis stays flat,
        # or the shading rounds it into a bulb.
        for p in obj.data.polygons:
            p.use_smooth = abs(p.normal.z) < 0.98
    return obj


def box(name, size, loc, mat, bevel=0.006, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(o, mat, bevel)


def cyl(name, r, depth, loc, mat, rot=(0, 0, 0), verts=48, bevel=0.004, fill=True):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, rotation=rot, vertices=verts,
                                        end_fill_type="NGON" if fill else "NOTHING")
    o = bpy.context.object
    o.name = name
    return finish(o, mat, bevel, smooth=True)


def cone(name, r1, r2, depth, loc, mat, verts=48):
    bpy.ops.mesh.primitive_cone_add(radius1=r1, radius2=r2, depth=depth, location=loc, vertices=verts)
    o = bpy.context.object
    o.name = name
    return finish(o, mat, 0.004, smooth=True)


def ring(name, r_out, r_in, depth, loc, mat, rot=(0, 0, 0), verts=64):
    """A flange: a thick washer."""
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=False, radius=r_out, segments=verts)
    outer = list(bm.verts)
    bmesh.ops.create_circle(bm, cap_ends=False, radius=r_in, segments=verts)
    inner = [v for v in bm.verts if v not in outer]
    for i in range(verts):
        bm.faces.new((outer[i], outer[(i + 1) % verts], inner[(i + 1) % verts], inner[i]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    link(o)
    sol = o.modifiers.new("thickness", "SOLIDIFY")
    sol.thickness = depth
    sol.offset = 0
    o.location = loc
    o.rotation_euler = rot
    return finish(o, mat, 0.0, smooth=True)


def bolt_circle(prefix, r, n, center, axis, mat, head=0.018, depth=0.02):
    """Bolt heads round a flange. axis is 'x', 'y' or 'z'."""
    cx, cy, cz = center
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        u, v = r * math.cos(a), r * math.sin(a)
        if axis == "x":
            loc, rot = (cx, cy + u, cz + v), (0, math.pi / 2, 0)
        elif axis == "y":
            loc, rot = (cx + u, cy, cz + v), (math.pi / 2, 0, 0)
        else:
            loc, rot = (cx + u, cy + v, cz), (0, 0, 0)
        bpy.ops.mesh.primitive_cylinder_add(radius=head, depth=depth, location=loc, rotation=rot, vertices=6)
        o = bpy.context.object
        o.name = f"{prefix} bolt {i}"
        o.data.materials.append(mat)
        out.append(o)
    return out


def helix(name, radius, length, turns, wire, mat, loc, rot):
    """A helical spring along its local z axis, centred on loc."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = wire
    curve.bevel_resolution = 3
    spline = curve.splines.new("POLY")
    steps = int(turns * 24)
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        a = 2 * math.pi * turns * t
        spline.points[i].co = (radius * math.cos(a), radius * math.sin(a), (t - 0.5) * length, 1)
    o = bpy.data.objects.new(name, curve)
    link(o)
    o.location = loc
    o.rotation_euler = rot
    o.data.materials.append(mat)
    return o


# ---------------------------------------------------------------------------
# Floor
# ---------------------------------------------------------------------------

def build_floor():
    """The ground, which catches shadows and is otherwise invisible."""
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0))
    floor = bpy.context.object
    floor.name = "floor"
    floor.data.materials.append(M["concrete"])
    floor.is_shadow_catcher = True


# ---------------------------------------------------------------------------
# HEPI
# ---------------------------------------------------------------------------

def build_hepi():
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * PIER_X, sy * PIER_Y
            # Pier: a flared foot and a column.
            cone("pier foot", 0.34, 0.22, 0.12, (x, y, 0.06), M["hepi"])
            cyl("pier column", 0.2, 0.62, (x, y, 0.43), M["hepi"])
            cyl("pier collar", 0.24, 0.07, (x, y, 0.75), M["hazard"])
            cyl("pier pad", 0.35, 0.02, (x, y, 0.01), M["rubber"])
            # Housing on top of the pier.
            hz = 0.88
            box("housing base", (0.46, 0.4, 0.06), (x, y, 0.81), M["hepi"])
            for k in (-1, 1):
                box("housing post", (0.06, 0.06, 0.34), (x + k * 0.18, y, hz + 0.08), M["hepi"])
            # Two springs in a V, 30 degrees from vertical, in the plane of the pier pair.
            for k in (-1, 1):
                helix("HEPI spring", 0.045, 0.24, 7, 0.009, M["spring"],
                      (x + k * 0.07, y, hz + 0.07), (0, k * math.radians(30), 0))
            # Two hydraulic actuators, one vertical and one horizontal.
            cyl("actuator", 0.035, 0.2, (x, y + sy * 0.15, hz + 0.05), M["steel_dark"], verts=24)
            cyl("actuator rod", 0.012, 0.12, (x, y + sy * 0.15, hz + 0.19), M["spring"], verts=16)
            cyl("actuator", 0.035, 0.2, (x - sx * 0.15, y + sy * 0.12, hz + 0.02), M["steel_dark"],
                rot=(0, math.pi / 2, 0), verts=24)
            box("housing cap", (0.46, 0.4, 0.05), (x, y, hz + 0.27), M["hepi"])
    # Crossbeams along y over each pier pair, and the support tubes along x that carry
    # the HAM-ISI inside the chamber.
    for sx in (-1, 1):
        box("crossbeam", (0.22, 2 * PIER_Y + 0.4, 0.2), (sx * PIER_X, 0, 1.25), M["hepi"], bevel=0.01)
        for sy in (-1, 1):
            # Struts down to the housing.
            box("strut", (0.08, 0.08, 0.2), (sx * PIER_X, sy * PIER_Y, 1.1), M["hepi"])
    for sy in (-1, 1):
        # The support tubes run through the chamber; only the parts outside are built.
        inner = SHELL_HALF + DOME_DEPTH * 0.75
        for sx in (-1, 1):
            cyl("support tube", 0.1, PIER_X - inner, (sx * (PIER_X + inner) / 2, sy * TUBE_Y, TUBE_Z), M["hepi"],
                rot=(0, math.pi / 2, 0))
        for sx in (-1, 1):
            # Riser from the tube end up to the crossbeam.
            box("riser", (0.16, 0.16, 0.3), (sx * PIER_X, sy * TUBE_Y, TUBE_Z + 0.13), M["hepi"])
            # Bellows where the tube passes through the dome.
            bx = sx * (SHELL_HALF + DOME_DEPTH * 0.82)
            for i in range(7):
                cyl("bellows", 0.16 if i % 2 == 0 else 0.135, 0.022,
                    (bx + sx * (i - 3) * 0.024, sy * TUBE_Y, TUBE_Z), M["spring"],
                    rot=(0, math.pi / 2, 0), verts=32)


# ---------------------------------------------------------------------------
# Beam tube
# ---------------------------------------------------------------------------

TUBE_R = 0.6          # LIGO's beam tube is 1.2 m in diameter


def tube_support(x):
    """A saddle support: a cradle under the tube on two legs and a base plate, with a
    sliding pad so the tube can expand. The prototype's tube has a clamp on a post."""
    if BENCH_VIEW:
        return bench_support(x)
    bottom = LINE_Z - TUBE_R
    # Every tile has a support, so they are dark steel, not paint, or a run of tube reads
    # as a comb.
    support_mat = M["steel_dark"]
    # Cradle: a curved band hugging the lower part of the tube.
    bpy.ops.mesh.primitive_cylinder_add(radius=TUBE_R + 0.03, depth=0.14, location=(x, 0, LINE_Z),
                                        rotation=(0, math.pi / 2, 0), vertices=96, end_fill_type="NOTHING")
    band = bpy.context.object
    band.name = "cradle band"
    bm = bmesh.new()
    bm.from_mesh(band.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, -0.2), plane_no=(0, 0, 1), clear_outer=True)
    bm.to_mesh(band.data)
    bm.free()
    band.modifiers.new("thick", "SOLIDIFY").thickness = 0.03
    finish(band, support_mat, 0.0, smooth=True)
    box("cradle web", (0.12, 2 * TUBE_R * 0.8, 0.28), (x, 0, bottom - 0.08), support_mat, bevel=0.008)
    box("sliding pad", (0.2, 2 * TUBE_R * 0.7, 0.04), (x, 0, bottom - 0.24), M["spring"], bevel=0.004)
    leg_h = bottom - 0.26
    for sy in (-1, 1):
        box("support leg", (0.12, 0.12, leg_h), (x, sy * TUBE_R * 0.62, leg_h / 2 + 0.02), support_mat, bevel=0.008)
    box("support brace", (0.08, 2 * TUBE_R * 0.62, 0.08), (x, 0, 0.45), support_mat, bevel=0.006)
    box("support base", (0.36, 2 * TUBE_R * 0.95, 0.04), (x, 0, 0.02), M["steel_dark"], bevel=0.006)
    for sy in (-1, 1):
        for sx in (-1, 1):
            cyl("anchor bolt", 0.014, 0.05, (x + sx * 0.13, sy * TUBE_R * 0.85, 0.05), M["steel_dark"], verts=6)


# ---------------------------------------------------------------------------
# Vacuum chamber
# ---------------------------------------------------------------------------

def dome(name, sx):
    """A domed large access door on the +x (sx = 1) or -x (sx = -1) end."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, segments=64, ring_count=32, location=(0, 0, 0))
    o = bpy.context.object
    o.name = name
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    # Keep the outer half only.
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(sx, 0, 0),
                           clear_inner=True)
    bm.to_mesh(me)
    bm.free()
    o.scale = (DOME_DEPTH, SHELL_R, SHELL_R)
    o.location = (sx * SHELL_HALF, 0, SHELL_Z)
    bpy.ops.object.transform_apply(scale=True)
    sol = o.modifiers.new("wall", "SOLIDIFY")
    sol.thickness = WALL
    sol.offset = -1
    return finish(o, M["steel"], 0.0, smooth=True)


def build_chamber():
    parts = []
    # The cylindrical body along x.
    body = cyl("chamber body", SHELL_R, 2 * SHELL_HALF, (0, 0, SHELL_Z), M["steel"], rot=(0, math.pi / 2, 0),
               verts=96, fill=False, bevel=0.0)
    sol = body.modifiers.new("wall", "SOLIDIFY")
    sol.thickness = WALL
    sol.offset = -1
    parts.append(body)
    # End flanges and the domed large access doors.
    for sx in (-1, 1):
        parts.append(ring("end flange", SHELL_R + 0.09, SHELL_R - 0.01, 0.07, (sx * SHELL_HALF, 0, SHELL_Z),
                          M["steel"], rot=(0, math.pi / 2, 0), verts=96))
        parts += bolt_circle("end flange", SHELL_R + 0.055, 48, (sx * (SHELL_HALF + 0.04), 0, SHELL_Z), "x",
                             M["steel_dark"])
        parts.append(dome("large access door", sx))
        # The beam leaves through the ports chamber_port adds; these are the others.
        # Beam-tube nozzles A and B at beam height, and a row of small viewports.
        for k, (dy, dz, r) in enumerate(((-0.62, -0.25, 0.1), (0.62, 0.15, 0.08),
                                         (0.55, 0.62, 0.07), (-0.25, 0.75, 0.07), (0.6, -0.5, 0.07),
                                         (-0.62, 0.35, 0.08))):
            # Point the port where it meets the dome surface.
            u = math.sqrt(max(0.0, 1 - (dy / SHELL_R) ** 2 - (dz / SHELL_R) ** 2))
            nx = sx * (SHELL_HALF + DOME_DEPTH * u - 0.02)
            neck = cyl("dome port", r, 0.22, (nx + sx * 0.08, dy, SHELL_Z + dz), M["steel"],
                       rot=(0, math.pi / 2, 0), verts=32)
            flange = cyl("dome port flange", r + 0.05, 0.035, (nx + sx * 0.19, dy, SHELL_Z + dz), M["steel"],
                         rot=(0, math.pi / 2, 0), verts=32)
            parts += [neck, flange]
            parts += bolt_circle("port", r + 0.03, 12, (nx + sx * 0.21, dy, SHELL_Z + dz), "x", M["steel_dark"],
                                 head=0.01, depth=0.012)
    # Small access doors, front (-y) and back (+y).
    for sy in (-1, 1):
        neck = cyl("small door neck", DOOR_R, 0.36, (0, sy * (SHELL_R - 0.05), SHELL_Z), M["steel"],
                   rot=(math.pi / 2, 0, 0), verts=96, fill=False, bevel=0.0)
        neck.modifiers.new("wall", "SOLIDIFY").thickness = WALL
        parts.append(neck)
        parts.append(ring("small door flange", DOOR_R + 0.09, DOOR_R - 0.01, 0.07,
                          (0, sy * (SHELL_R + 0.13), SHELL_Z), M["steel"], rot=(math.pi / 2, 0, 0), verts=96))
        parts.append(cyl("small door cover", DOOR_R + 0.08, 0.035, (0, sy * (SHELL_R + 0.18), SHELL_Z), M["steel"],
                         rot=(math.pi / 2, 0, 0), verts=96))
        parts += bolt_circle("small door", DOOR_R + 0.05, 40, (0, sy * (SHELL_R + 0.2), SHELL_Z), "y",
                             M["steel_dark"])
        # Viewports on the door.
        for dx, dz in ((-0.42, 0.42), (0.42, 0.42)):
            parts.append(cyl("door viewport", 0.13, 0.06, (dx, sy * (SHELL_R + 0.22), SHELL_Z + dz), M["steel_dark"],
                             rot=(math.pi / 2, 0, 0), verts=32))
            parts.append(cyl("viewport cover", 0.1, 0.064, (dx, sy * (SHELL_R + 0.22), SHELL_Z + dz),
                             M["steel_dark"], rot=(math.pi / 2, 0, 0), verts=32))
    # A top port.
    parts.append(cyl("top port", 0.22, 0.3, (0.35, 0, SHELL_Z + SHELL_R + 0.05), M["steel"], verts=48))
    parts.append(cyl("top port flange", 0.28, 0.04, (0.35, 0, SHELL_Z + SHELL_R + 0.2), M["steel"], verts=48))
    # An ion pump on the top port: a finned box with a high-voltage cable.
    zt = SHELL_Z + SHELL_R + 0.22
    parts.append(box("ion pump", (0.5, 0.36, 0.34), (0.35, 0, zt + 0.17), M["steel_dark"], bevel=0.015))
    for i in range(7):
        parts.append(box("ion pump fin", (0.012, 0.42, 0.3), (0.14 + i * 0.07, 0, zt + 0.17), M["steel_dark"],
                         bevel=0.002))
    parts.append(box("ion pump magnet", (0.54, 0.08, 0.26), (0.35, 0.2, zt + 0.17), M["hepi"], bevel=0.01))
    parts.append(cyl("HV cable", 0.018, 0.9, (0.65, 0.12, zt + 0.1), M["rubber"], rot=(0, math.radians(70), 0),
                     verts=12))
    # Vacuum gauges.
    for k, (gx, gy) in enumerate(((-0.35, 0.45), (-0.55, -0.35))):
        gz = SHELL_Z + math.sqrt(max(0.0, SHELL_R ** 2 - gy ** 2))
        parts.append(cyl("gauge neck", 0.035, 0.22, (gx, gy, gz + 0.08), M["steel"], verts=16))
        parts.append(cyl("gauge head", 0.07, 0.12, (gx, gy, gz + 0.24), M["steel_dark"], verts=24))
        parts.append(box("gauge box", (0.12, 0.08, 0.1), (gx, gy, gz + 0.35), M["hepi"], bevel=0.008))
    # Support legs and saddles under the body.
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 0.55, sy * 0.55
            top = SHELL_Z - math.sqrt(SHELL_R ** 2 - y ** 2) + 0.05
            parts.append(box("chamber leg", (0.16, 0.16, top - 0.1), (x, y, 0.1 + (top - 0.1) / 2), M["steel_dark"]))
            parts.append(cone("chamber foot", 0.18, 0.12, 0.06, (x, y, 0.11), M["steel_dark"]))
        parts.append(box("saddle", (0.14, 1.4, 0.12), (sx * 0.55, 0, SHELL_Z - SHELL_R + 0.02), M["steel_dark"]))
    return parts


# ---------------------------------------------------------------------------
# Game sprites
# ---------------------------------------------------------------------------
#
# Each sprite is built at the origin, Factorio's up being +y and right +x. The camera
# looks from the south, 45 degrees down, so a point (x, y, z) lands at screen x and
# screen-up (y + z) / sqrt(2). A tile is TILE_X across and TILE_Y deep, and both come
# out TILE on screen.

SUN_DIR = Vector((6, -2.5, -7)).normalized()   # from the sun at (-6, 2.5, 7)


def new_objects(build):
    """Run build() and return the objects it made."""
    before = set(bpy.data.objects)
    build()
    return [o for o in bpy.data.objects if o not in before]


def transform(objs, angle=0.0, offset=(0, 0, 0), scale=(1.0, 1.0, 1.0)):
    from mathutils import Matrix
    m = (Matrix.Translation(Vector(offset)) @ Matrix.Rotation(angle, 4, "Z")
         @ Matrix.Diagonal(Vector((*scale, 1.0))))
    # Objects made with bpy.data have a stale matrix_world until the scene updates.
    bpy.context.view_layer.update()
    for o in objs:
        if o.parent is None:
            o.matrix_world = m @ o.matrix_world


def tube_run(x0, x1, name="beam tube"):
    """A bare tube along x at beam height, open at both ends."""
    cyl(name, TUBE_R, x1 - x0, ((x0 + x1) / 2, 0, LINE_Z), M["tube"], rot=(0, math.pi / 2, 0), verts=96,
        bevel=0.0, fill=False)


def stiffener(x):
    ring("stiffener", TUBE_R + 0.035, TUBE_R - 0.01, 0.04, (x, 0, LINE_Z), M["tube"], rot=(0, math.pi / 2, 0),
         verts=96)


def tube_flange(x, blind=False):
    ring("tube flange", TUBE_R + 0.09, TUBE_R - 0.01, 0.05, (x, 0, LINE_Z), M["steel_dark"],
         rot=(0, math.pi / 2, 0), verts=96)
    bolt_circle("tube flange", TUBE_R + 0.06, 32, (x, 0, LINE_Z), "x", M["steel_dark"], head=0.014, depth=0.08)
    if blind:
        cyl("blind flange", TUBE_R + 0.09, 0.04, (x, 0, LINE_Z), M["steel_dark"], rot=(0, math.pi / 2, 0), verts=96)


# Directions in Factorio's terms: up is north, +y here. HALF is the distance from a
# tile's centre to its edge that way.
DIRS = {"right": 0.0, "up": math.pi / 2, "left": math.pi, "down": -math.pi / 2}
UNIT = {"right": (1, 0), "up": (0, 1), "left": (-1, 0), "down": (0, -1)}
HALF = {"right": TILE_X / 2, "left": TILE_X / 2, "up": TILE_Y / 2, "down": TILE_Y / 2}
OPPOSITE = {"right": "left", "left": "right", "up": "down", "down": "up"}
# Tiles join under a stiffener ring at the tile's edge, which both tiles draw. A tube
# runs PAD past the edge, less than half the ring's width, so that the tiles overlap
# under the ring and its rim stays hidden. The context tiles that neighbours() builds
# stop PAD short instead, and leave out their edge rings, so that they meet the tile's
# own tube end to end.
PAD = 0.012


def edge(d):
    """Where a tube towards d ends: the tile's edge, plus PAD."""
    return HALF[d] + PAD


def along(d, build):
    """Run build(), which makes parts along +x, and turn them to face direction d."""
    transform(new_objects(build), DIRS[d])


def support_at(x, y, angle):
    transform(new_objects(lambda: tube_support(0)), angle, (x, y, 0))


def straight(d):
    """A straight tile along direction d (right or up)."""
    h = HALF[d]
    rings = (0.0,) if PAD < 0 else (-h, 0.0, h)
    along(d, lambda: (tube_run(-edge(d), edge(d)), [stiffener(x) for x in rings]))
    support_at(0, 0, DIRS[d])


def ending(d):
    """Connected towards d only; the other end has a blind flange, which meets a
    chamber port flange to flange."""
    h = HALF[d]
    along(d, lambda: (tube_run(-h + 0.03, edge(d)), stiffener(0.0), stiffener(h), tube_flange(-h + 0.03, blind=True)))
    support_at(0, 0, DIRS[d])


def single():
    along("up", lambda: (tube_run(-0.6, 0.6), tube_flange(-0.6, blind=True), tube_flange(0.6, blind=True)))
    support_at(0, 0, DIRS["up"])


def corner(d1, d2):
    """A bend joining the edges towards d1 and d2: a straight from each edge into a
    quarter-circle elbow, built as a curve with a round section so it works whatever
    the tile's depth."""
    r = 0.62   # bend radius of the centre line, no less than the tube's radius
    u1, u2 = Vector((*UNIT[d1], 0)), Vector((*UNIT[d2], 0))
    centre = (u1 + u2) * r
    pts = [u1 * edge(d1)]
    for i in range(25):
        t = math.pi / 2 * i / 24
        pts.append(centre - u2 * r * math.cos(t) - u1 * r * math.sin(t))
    pts.append(u2 * edge(d2))
    curve = bpy.data.curves.new("elbow", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = TUBE_R
    curve.bevel_resolution = 16
    curve.use_fill_caps = False
    spline = curve.splines.new("POLY")
    spline.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        spline.points[i].co = (p.x, p.y, LINE_Z, 1)
    o = bpy.data.objects.new("elbow", curve)
    link(o)
    o.data.materials.append(M["tube"])
    for d in (d1, d2):
        along(d, lambda d=d: stiffener(HALF[d]))
    mid = centre - (u1 + u2).normalized() * r
    tangent = u1 - u2
    support_at(mid.x, mid.y, math.atan2(tangent.y, tangent.x))


def junction(arms):
    """A spherical vacuum cross with a tube out to each arm."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=TUBE_R + 0.12, segments=64, ring_count=32, location=(0, 0, LINE_Z))
    ball = bpy.context.object
    ball.name = "junction"
    finish(ball, M["steel"], 0.0)
    for p in ball.data.polygons:
        p.use_smooth = True
    for arm in arms:
        along(arm, lambda arm=arm: (tube_run(min(0.4, TUBE_R), edge(arm)), tube_flange(0.62), stiffener(HALF[arm])))
    tube_support(0)


TUBE_VARIANTS = {
    "straight_horizontal": lambda: straight("right"),
    "straight_vertical": lambda: straight("up"),
    "straight_vertical_single": single,
    "ending_right": lambda: ending("right"),
    "ending_up": lambda: ending("up"),
    "ending_left": lambda: ending("left"),
    "ending_down": lambda: ending("down"),
    "corner_up_right": lambda: corner("up", "right"),
    "corner_up_left": lambda: corner("up", "left"),
    "corner_down_left": lambda: corner("down", "left"),
    "corner_down_right": lambda: corner("down", "right"),
    "t_up": lambda: junction(("up", "left", "right")),
    "t_down": lambda: junction(("down", "left", "right")),
    "t_right": lambda: junction(("right", "up", "down")),
    "t_left": lambda: junction(("left", "up", "down")),
    "cross": lambda: junction(("up", "down", "left", "right")),
}
# Spacing of the variants in the scene: whole tiles, so the noise lines up in each.
CELL_X, CELL_Y = 4 * TILE_X, 4 * TILE_Y
# The sides each variant connects on.
TUBE_ARMS = {
    "straight_horizontal": ("left", "right"), "straight_vertical": ("up", "down"),
    "straight_vertical_single": (), "ending_right": ("right",), "ending_up": ("up",),
    "ending_left": ("left",), "ending_down": ("down",), "corner_up_right": ("up", "right"),
    "corner_up_left": ("up", "left"), "corner_down_left": ("down", "left"),
    "corner_down_right": ("down", "right"), "t_up": ("up", "left", "right"),
    "t_down": ("down", "left", "right"), "t_right": ("right", "up", "down"),
    "t_left": ("left", "up", "down"), "cross": ("up", "down", "left", "right"),
}


def neighbours(arms):
    """A straight tile on each connected side, as context: holdouts that are not drawn
    but shade the tile as its neighbours would in the game. Without them the tube is
    open at the tile's edge, so light leaks in and every join shows a seam."""
    global PAD
    objs = []
    PAD = -abs(PAD)
    for d in arms:
        axis = "right" if d in ("left", "right") else "up"
        ux, uy = UNIT[d]
        part = new_objects(lambda: straight(axis))
        transform(part, 0.0, (ux * 2 * HALF[d], uy * 2 * HALF[d], 0))
        objs += part
    PAD = abs(PAD)
    for o in objs:
        o["context"] = True
        o.is_holdout = True
    return objs


def lamp(color):
    """An arm status lamp that sits on top of the tube: a base, a post, and a caged
    glass dome that glows. Returns the glass centre."""
    top = LINE_Z + TUBE_R
    cyl("lamp base", 0.2, 0.06, (0, 0, top + 0.01), M["steel_dark"], verts=24)
    cyl("lamp post", 0.05, 0.22, (0, 0, top + 0.14), M["steel_dark"], verts=12)
    # Bright enough to glow, dim enough that the colour survives the tone mapping. The
    # off lamp, which a flashing red lamp shows between flashes, is unlit red glass.
    if color == "off":
        glass = material("lamp off", LAMP_COLOURS[color], roughness=0.15)
    else:
        glass = glow(f"lamp {color}", LAMP_COLOURS[color], 0.9)
    z = top + 0.42
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.18, segments=24, ring_count=12, location=(0, 0, z))
    finish(bpy.context.object, glass, 0.0)
    for p in bpy.context.object.data.polygons:
        p.use_smooth = True
    for i in range(4):
        a = i * math.pi / 4
        ring("lamp cage", 0.2, 0.188, 0.016, (0, 0, z), M["steel_dark"], rot=(math.pi / 2, 0, a), verts=24)
    cyl("lamp cap", 0.12, 0.04, (0, 0, z + 0.19), M["steel_dark"], verts=24)
    return Vector((0, 0, z))


LAMP_COLOURS = {"green": (0.15, 1.0, 0.25), "red": (1.0, 0.08, 0.04), "off": (0.22, 0.03, 0.02)}


def chamber_port(angle, start, end):
    """A beam port from the chamber wall at distance start out to the footprint edge at
    end: a stiffened nozzle, a gate valve, and a short reducer down to the tube, built
    along +x and then turned by angle. The nozzle takes up whatever length is spare."""
    def build():
        r = 0.5
        vw = 0.24      # gate valve width
        red = 0.3      # reducer length
        neck = max(0.1, end - 0.03 - start - (vw + 0.1) - red)
        x = start
        cyl("beam nozzle", r, neck, (x + neck / 2, 0, LINE_Z), M["steel"], rot=(0, math.pi / 2, 0), verts=64)
        for k in range(1, int(neck / 0.45) + 1):
            ring("nozzle rib", r + 0.05, r - 0.01, 0.05, (x + neck * k / (int(neck / 0.45) + 1), 0, LINE_Z),
                 M["steel_dark"], rot=(0, math.pi / 2, 0), verts=64)
        x += neck
        cyl("valve flange", r + 0.09, 0.05, (x + 0.025, 0, LINE_Z), M["steel_dark"], rot=(0, math.pi / 2, 0),
            verts=64)
        vx = x + vw / 2 + 0.05
        box("gate valve body", (vw, 2 * r + 0.3, 2 * r + 0.22), (vx, 0, LINE_Z), M["steel"], bevel=0.02)
        box("gate valve bonnet", (vw * 0.8, 2 * r + 0.18, 0.6), (vx, 0, LINE_Z + r + 0.38), M["steel"], bevel=0.02)
        cyl("valve actuator", 0.09, 0.32, (vx, 0, LINE_Z + r + 0.84), M["hepi"], verts=32)
        cyl("valve actuator cap", 0.11, 0.06, (vx, 0, LINE_Z + r + 1.02), M["hazard"], verts=32)
        for sy in (-1, 1):
            cyl("valve bolt row", 0.012, 2 * r + 0.18, (vx, sy * (r + 0.13), LINE_Z), M["steel_dark"], verts=6)
        x += vw + 0.1
        cyl("valve flange", r + 0.09, 0.05, (x - 0.025, 0, LINE_Z), M["steel_dark"], rot=(0, math.pi / 2, 0),
            verts=64)
        red = end - 0.03 - x
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=TUBE_R, depth=red, vertices=96,
                                        location=(x + red / 2, 0, LINE_Z), rotation=(0, math.pi / 2, 0))
        finish(bpy.context.object, M["tube"], 0.0, smooth=True)
        tube_flange(end - 0.03)
    transform(new_objects(build), angle)


def build_extras():
    """What makes the chamber read as a working machine at game size, in the chamber's
    own units before scaling: a second ion pump."""
    zt = SHELL_Z + SHELL_R
    # A second ion pump on its own port, behind the first.
    cyl("top port", 0.17, 0.28, (-0.4, 0.35, zt), M["steel"], verts=40)
    box("ion pump", (0.42, 0.32, 0.3), (-0.4, 0.35, zt + 0.3), M["steel_dark"], bevel=0.015)
    for i in range(6):
        box("ion pump fin", (0.012, 0.38, 0.26), (-0.58 + i * 0.07, 0.35, zt + 0.3), M["steel_dark"], bevel=0.002)
    box("ion pump magnet", (0.46, 0.07, 0.22), (-0.4, 0.53, zt + 0.3), M["hepi"], bevel=0.01)
    if CRYO:
        build_cryo_extras()


def build_cryo_extras():
    """What makes a chamber a cryostat at game size: an ice-blue band round the vessel, two
    pulse-tube cold heads standing on it with their motors and copper heat links, the
    helium lines between them, and frost on the ports nearest the cold."""
    zt = SHELL_Z + SHELL_R
    for sx in (-1, 1):
        ring("cryo band", SHELL_R + 0.04, SHELL_R - 0.01, 0.22, (sx * 0.5, 0, SHELL_Z), M["ice_band"],
             rot=(0, math.pi / 2, 0), verts=96)
    heads = ((0.3, -0.3), (0.85, 0.1))
    for x, y in heads:
        cyl("cold head flange", 0.27, 0.08, (x, y, zt - 0.02), M["cold_head"], verts=40)
        cyl("cold head frost", 0.24, 0.07, (x, y, zt + 0.05), M["frost"], verts=40)
        cyl("cold head column", 0.15, 0.6, (x, y, zt + 0.38), M["cold_head"], verts=32)
        ring("cold head frost ring", 0.18, 0.14, 0.08, (x, y, zt + 0.2), M["frost"], verts=32)
        cyl("cold head rotary valve", 0.22, 0.3, (x, y, zt + 0.82), M["motor"], verts=32)
        cyl("cold head cap", 0.14, 0.07, (x, y, zt + 1.0), M["cold_head"], verts=32)
        # The copper heat link down into the vessel.
        cyl("heat link", 0.07, 0.26, (x + 0.22, y, zt + 0.12), M["copper"], verts=16)
    # Helium lines from each cold head's valve to the back of the vessel.
    for x, y in heads:
        cyl("helium line", 0.045, 0.8, (x - 0.22, y + 0.38, zt + 0.82), M["steel_dark"], rot=(math.pi / 2.6, 0, 0),
            verts=12)
    # Frost on the domes' ports, where the cold shields come nearest.
    for sx in (-1, 1):
        for dy, dz in ((-0.62, -0.25), (0.62, 0.15)):
            ring("port frost", 0.14, 0.09, 0.05, (sx * (SHELL_HALF + DOME_DEPTH * 0.82), dy, SHELL_Z + dz),
                 M["frost"], rot=(0, math.pi / 2, 0), verts=24)


def build_deck():
    """A steel deck over the whole footprint, with hazard-striped edges, so the entity's
    5x5 reads at a glance."""
    hx, hy = CHAMBER_SIZE * TILE_X / 2 - 0.08, CHAMBER_SIZE * TILE_Y / 2 - 0.08
    box("deck", (2 * hx, 2 * hy, 0.1), (0, 0, 0.05), M["deck"], bevel=0.02)
    edge = 0.28
    for sy in (-1, 1):
        box("deck edge", (2 * hx, edge, 0.012), (0, sy * (hy - edge / 2), 0.106), M["hazard"], bevel=0.003)
    for sx in (-1, 1):
        box("deck edge", (edge, 2 * hy - 2 * edge, 0.012), (sx * (hx - edge / 2), 0, 0.106), M["hazard"],
            bevel=0.003)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl("deck bolt", 0.05, 0.03, (sx * (hx - 0.25), sy * (hy - 0.25), 0.11), M["steel_dark"], verts=6)


def build_sprite_chamber():
    """The chamber, scaled up and sunk into its deck, with a beam port out to each edge
    of the footprint."""
    objs = new_objects(lambda: (build_hepi(), build_chamber(), build_extras()))
    sx, sy, sz = CHAMBER_SCALE
    transform(objs, scale=CHAMBER_SCALE, offset=(0, 0, DECK - SINK * sz))
    # Sinking puts the pier feet below the deck, where they would poke out past its
    # edge, so drop every part that lies wholly under the deck top. The piers stand on
    # base plates instead.
    bpy.context.view_layer.update()
    for o in objs:
        if o.type == "MESH" and max((o.matrix_world @ Vector(c)).z for c in o.bound_box) < DECK + 0.01:
            bpy.data.objects.remove(o)
    build_deck()
    for px in (-1, 1):
        for py in (-1, 1):
            x, y = px * PIER_X * sx, py * PIER_Y * sy
            cyl("pier base plate", 0.24 * sx, 0.05, (x, y, DECK + 0.025), M["hepi"], verts=48, bevel=0.01)
            bolt_circle("pier base", 0.215 * sx, 8, (x, y, DECK + 0.05), "z", M["steel_dark"], head=0.035, depth=0.03)
    # Where the beam line meets the domes on the x ends and the shell on the y sides.
    dz = (BEAM_Z - SHELL_Z) / SHELL_R
    dome_x = sx * (SHELL_HALF + DOME_DEPTH * math.sqrt(max(0.0, 1 - dz ** 2)))
    shell_y = sy * SHELL_R * math.sqrt(max(0.0, 1 - dz ** 2))
    for angle in (0.0, math.pi):
        chamber_port(angle, dome_x - 0.1, CHAMBER_SIZE / 2 * TILE_X)
    for angle in (math.pi / 2, -math.pi / 2):
        chamber_port(angle, shell_y - 0.1, CHAMBER_SIZE / 2 * TILE_Y)


# ---------------------------------------------------------------------------
# Pump chambers
# ---------------------------------------------------------------------------

# The pump chambers (scripts/vacuum.lua): each is a pump tee in line with the beam
# tube, 2 tiles along the beam and 3 across, with its pump beside the tube on one side.
# LIGO's pump tees are 4 ft spools welded into the tube with a side port for the pump
# (LIGO-M890001 IV.C). One builder per pump, each after its real hardware, on a
# common station: a pedestal under the tee, a gate valve and gauge on the side port, a
# plinth under the pump, a control cabinet with its cable tray, and a guard rail.
#
# Builders work in a frame with the beam along x and the pump on the +y side; the
# station turns them round so the pump stands on the near side of the tube.
PUMP_KINDS = ("turbo", "ion", "cryo", "tsp", "neg")
PUMP_PAINT = {"turbo": (0.06, 0.2, 0.09), "ion": (0.05, 0.1, 0.25), "cryo": (0.42, 0.42, 0.4),
              "tsp": (0.3, 0.12, 0.03), "neg": (0.45, 0.3, 0.02)}
PORT_R = 0.32     # the pump tee's side port
TEE_R = TUBE_R + 0.12
TEE_HALF = 0.62   # half length of the tee spool along the beam (4 ft = 1.22 m)
PORT_END = 0.15   # how far short of the pump's centre line the side port's flange stops


def pump_materials(kind):
    if "pump paint " + kind not in M:
        M["pump paint " + kind] = gritty("pump paint " + kind, PUMP_PAINT[kind], roughness=0.5, paint=True, wear=0.7)
    if "frost" not in M:
        M["frost"] = gritty("frost", (0.78, 0.82, 0.86), metallic=0.1, roughness=0.75, dirt=0.25)
        M["copper"] = gritty("copper", (0.55, 0.27, 0.12), metallic=1.0, roughness=0.4, dirt=0.4)
        M["cabinet"] = gritty("cabinet paint", (0.42, 0.42, 0.38), roughness=0.55, paint=True, wear=0.5)
        M["rail"] = gritty("rail paint", (0.55, 0.42, 0.04), roughness=0.5, paint=True, wear=0.8)
    return M["pump paint " + kind]


# -- Pipework helpers, along the axes ----------------------------------------

def pipe_x(name, x0, x1, y, z, r, mat, verts=32):
    cyl(name, r, abs(x1 - x0), ((x0 + x1) / 2, y, z), mat, rot=(0, math.pi / 2, 0), verts=verts)


def pipe_y(name, y0, y1, x, z, r, mat, verts=32):
    cyl(name, r, abs(y1 - y0), (x, (y0 + y1) / 2, z), mat, rot=(math.pi / 2, 0, 0), verts=verts)


def pipe_z(name, z0, z1, x, y, r, mat, verts=32):
    cyl(name, r, abs(z1 - z0), (x, y, (z0 + z1) / 2), mat, verts=verts)


def elbow(name, loc, r, mat):
    """A pipe bend at a corner, as a ball a little fatter than the pipe."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r * 1.12, location=loc, segments=24, ring_count=12)
    bpy.context.object.name = name
    return finish(bpy.context.object, mat, 0.0, smooth=True)


def bellows_z(name, z0, z1, x, y, r, mat):
    """A flexible corrugated hose straight up from z0 to z1: convolutions on a liner."""
    pipe_z(name + " liner", z0, z1, x, y, r * 0.86, mat, verts=24)
    n = max(2, int(abs(z1 - z0) / 0.045))
    for i in range(n + 1):
        z = z0 + (z1 - z0) * i / n
        ring(name, r, r * 0.8, 0.022, (x, y, z), mat, verts=24)
    for z in (z0, z1):
        ring(name + " cuff", r * 1.25, r * 0.8, 0.05, (x, y, z), M["steel_dark"], verts=24)


def bellows_x(name, x0, x1, y, z, r, mat):
    pipe_x(name + " liner", x0, x1, y, z, r * 0.86, mat, verts=24)
    n = max(2, int(abs(x1 - x0) / 0.045))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        ring(name, r, r * 0.8, 0.022, (x, y, z), mat, rot=(0, math.pi / 2, 0), verts=24)
    for x in (x0, x1):
        ring(name + " cuff", r * 1.25, r * 0.8, 0.05, (x, y, z), M["steel_dark"], rot=(0, math.pi / 2, 0), verts=24)


def cable_z(x, y, z0, z1, mat=None):
    pipe_z("cable", z0, z1, x, y, 0.025, mat or M["rubber"], verts=10)


# -- The common station --------------------------------------------------------

def side_port(y1):
    """A horizontal port from the tee out to y1 at beam height, with its gate valve, a
    gauge head, and a column under it."""
    y0 = TEE_R - 0.05
    pipe_y("side port", y0, y1, 0, LINE_Z, PORT_R, M["steel"], verts=48)
    vy = min(y0 + 0.32, (y0 + y1) / 2)
    box("gate valve", (0.86, 0.18, 0.86), (0, vy, LINE_Z), M["steel_dark"], bevel=0.02)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cyl("gate valve bolt", 0.03, 0.22, (sx * 0.36, vy, LINE_Z + sz * 0.36), M["steel_dark"],
                rot=(math.pi / 2, 0, 0), verts=8)
    box("valve bonnet", (0.3, 0.16, 0.5), (0, vy, LINE_Z + 0.68), M["steel_dark"], bevel=0.02)
    cyl("valve actuator", 0.12, 0.4, (0, vy, LINE_Z + 1.12), M["rail"], verts=24)
    # A gauge head on a short nipple, on top of the port.
    gy = (vy + y1) / 2 + 0.1
    pipe_z("gauge nipple", LINE_Z + PORT_R - 0.02, LINE_Z + PORT_R + 0.22, 0.12, gy, 0.05, M["steel"], verts=16)
    box("gauge head", (0.2, 0.14, 0.24), (0.12, gy, LINE_Z + PORT_R + 0.32), M["steel_dark"], bevel=0.01)
    cable_z(0.2, gy, DECK, LINE_Z + PORT_R + 0.3)
    ring("port flange", PORT_R + 0.07, PORT_R - 0.01, 0.05, (0, y1, LINE_Z), M["steel_dark"],
         rot=(math.pi / 2, 0, 0), verts=48)
    bolt_circle("port flange", PORT_R + 0.045, 16, (0, y1, LINE_Z), "y", M["steel_dark"], head=0.014, depth=0.07)
    # A column under the port takes the valve's weight off the tee.
    col_y = (y0 + vy) / 2 + 0.25
    box("port column", (0.16, 0.16, LINE_Z - PORT_R - DECK - 0.04), (0, col_y, (LINE_Z - PORT_R + DECK) / 2 - 0.02),
        M["steel_dark"], bevel=0.008)
    box("port column cap", (0.36, 0.3, 0.05), (0, col_y, LINE_Z - PORT_R - 0.04), M["steel_dark"], bevel=0.006)


def tee_pedestal():
    """A heavy saddle under the tee: a cradle, a boxed web, and a ribbed base plate."""
    bottom = LINE_Z - TEE_R
    box("tee saddle", (0.7, 2 * TEE_R * 0.9, 0.16), (0, 0, bottom - 0.02), M["steel_dark"], bevel=0.01)
    box("tee pedestal", (0.5, 1.0, bottom - DECK - 0.1), (0, 0, (bottom + DECK) / 2 - 0.05), M["steel_dark"],
        bevel=0.015)
    for sx in (-1, 1):
        box("pedestal rib", (0.05, 1.2, 0.7), (sx * 0.3, 0, DECK + 0.35), M["steel_dark"], bevel=0.005)
    box("pedestal base", (0.9, 1.4, 0.06), (0, 0, DECK + 0.03), M["steel_dark"], bevel=0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl("pedestal bolt", 0.025, 0.06, (sx * 0.36, sy * 0.58, DECK + 0.08), M["steel_dark"], verts=6)


def plinth(x, y, w, d, h):
    """A braced steel frame from the deck up to height h, with a plate on top."""
    leg = 0.11
    for sx in (-1, 1):
        for sy in (-1, 1):
            lx, ly = x + sx * (w / 2 - leg / 2), y + sy * (d / 2 - leg / 2)
            box("plinth leg", (leg, leg, h - DECK), (lx, ly, (h + DECK) / 2), M["steel_dark"], bevel=0.006)
            box("plinth foot", (0.22, 0.22, 0.03), (lx, ly, DECK + 0.015), M["steel_dark"], bevel=0.004)
    # Cross braces on the two faces along x, and rails round the top and bottom.
    span = h - DECK - 0.3
    for sy in (-1, 1):
        fy = y + sy * (d / 2 - leg / 2)
        ang = math.atan2(span, w - leg)
        length = math.hypot(span, w - leg)
        for s in (-1, 1):
            box("plinth brace", (length, 0.05, 0.06), (x, fy, DECK + 0.15 + span / 2), M["steel_dark"],
                rot=(0, s * ang, 0), bevel=0.004)
        for z in (DECK + 0.12, h - 0.1):
            box("plinth rail", (w, 0.07, 0.07), (x, fy, z), M["steel_dark"], bevel=0.004)
    for sx in (-1, 1):
        for z in (DECK + 0.12, h - 0.1):
            box("plinth rail", (0.07, d, 0.07), (x + sx * (w / 2 - leg / 2), y, z), M["steel_dark"], bevel=0.004)
    box("plinth top", (w + 0.06, d + 0.06, 0.07), (x, y, h - 0.035), M["steel_dark"], bevel=0.01)


def cabinet(x, y, w=0.62, d=0.42, h=1.5, label_mat=None):
    """A control cabinet on the deck: doors, louvres, a meter window, a cable gland."""
    box("cabinet", (w, d, h), (x, y, DECK + h / 2), M["cabinet"], bevel=0.015)
    box("cabinet plinth", (w + 0.04, d + 0.04, 0.08), (x, y, DECK + 0.04), M["steel_dark"], bevel=0.006)
    box("cabinet roof", (w + 0.08, d + 0.08, 0.04), (x, y, DECK + h + 0.02), M["steel_dark"], bevel=0.006)
    # Its doors face out from the tube: towards the camera once the pump is turned round.
    fy = y + d / 2 + 0.004
    box("cabinet door seam", (0.01, 0.01, h - 0.15), (x, fy, DECK + h / 2), M["steel_dark"])
    for i in range(5):
        box("cabinet louvre", (w * 0.32, 0.012, 0.02), (x - w * 0.22, fy, DECK + 0.25 + i * 0.06), M["steel_dark"])
    box("cabinet window", (w * 0.3, 0.012, 0.16), (x + w * 0.22, fy, DECK + h * 0.72), label_mat or M["steel_dark"])
    for sx in (-1, 1):
        box("cabinet handle", (0.02, 0.03, 0.12), (x + sx * 0.05, fy - 0.01, DECK + h * 0.5), M["steel"])
    return (x, y, DECK + h)


def cable_tray(x0, y0, x1, y1):
    """A low cable tray on the deck between two points, along x then y."""
    z = DECK + 0.06
    if abs(x1 - x0) > 0.01:
        box("cable tray", (abs(x1 - x0) + 0.12, 0.14, 0.06), ((x0 + x1) / 2, y0, z), M["steel_dark"], bevel=0.004)
    if abs(y1 - y0) > 0.01:
        box("cable tray", (0.14, abs(y1 - y0) + 0.12, 0.06), (x1, (y0 + y1) / 2, z), M["steel_dark"], bevel=0.004)


def guard_rail(la, lc):
    """A rail along the station's outer edge, on the pump's side."""
    y = lc - 0.14
    xs = [-la + 0.15 + i * (2 * la - 0.3) / 4 for i in range(5)]
    for x in xs:
        box("rail post", (0.05, 0.05, 1.0), (x, y, DECK + 0.5), M["rail"], bevel=0.005)
    for z in (DECK + 0.5, DECK + 0.98):
        box("rail bar", (2 * la - 0.3, 0.045, 0.045), (0, y, z), M["rail"], bevel=0.005)
    box("rail toe board", (2 * la - 0.3, 0.02, 0.1), (0, y, DECK + 0.05), M["rail"], bevel=0.003)


def backfill_rack(la, lc):
    """Dry-nitrogen bottles in a rack on the far side of the tube, with their manifold
    and the backfill line up into the tee. Real tubes are vented with dry nitrogen, not
    air, so that the walls take up less water. The station's frame is not turned
    round, so +y is the far side: hidden behind the tube when it runs across the
    screen, and filling the deck beside it when it runs up the screen."""
    y = lc - 0.45
    x0 = -la + 0.45
    n = 4
    for i in range(n):
        x = x0 + i * 0.32
        cyl("nitrogen bottle", 0.12, 1.3, (x, y, DECK + 0.65), M["rail"], verts=24, bevel=0.01)
        cyl("bottle shoulder", 0.08, 0.12, (x, y, DECK + 1.36), M["rail"], verts=24)
        cyl("bottle valve", 0.04, 0.12, (x, y, DECK + 1.48), M["steel"], verts=12)
    xr = x0 + (n - 1) * 0.16
    for z in (DECK + 0.5, DECK + 1.05):
        box("bottle rack", (n * 0.32 + 0.1, 0.05, 0.05), (xr, y + 0.15, z), M["steel_dark"], bevel=0.004)
    for sx in (-1, 1):
        box("bottle rack post", (0.05, 0.05, 1.2), (xr + sx * (n * 0.16 + 0.05), y + 0.15, DECK + 0.6),
            M["steel_dark"], bevel=0.004)
    zm = DECK + 1.6
    pipe_x("nitrogen manifold", x0 - 0.05, x0 + (n - 1) * 0.32 + 0.05, y, zm, 0.03, M["steel"], verts=12)
    xe = x0 + (n - 1) * 0.32 + 0.05
    elbow("nitrogen elbow", (xe, y, zm), 0.03, M["steel"])
    yt = TEE_R * 0.7
    pipe_y("backfill line", y, yt, xe, zm, 0.03, M["steel"], verts=12)
    elbow("nitrogen elbow", (xe, yt, zm), 0.03, M["steel"])
    pipe_z("backfill line", zm, LINE_Z - TEE_R * 0.7, xe, yt, 0.03, M["steel"], verts=12)
    box("backfill valve", (0.1, 0.1, 0.14), (xe, (y + yt) / 2, zm), M["steel_dark"], bevel=0.01)


def pump_cart(x, y):
    """A portable turbo pump cart, parked: a small turbo and its backing pump on a
    wheeled frame, for pumping down a section by hand after work on it."""
    box("cart frame", (0.9, 0.55, 0.06), (x, y, DECK + 0.3), M["steel_dark"], bevel=0.006)
    box("cart shelf", (0.9, 0.55, 0.04), (x, y, DECK + 0.75), M["steel_dark"], bevel=0.006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("cart post", (0.04, 0.04, 0.5), (x + sx * 0.42, y + sy * 0.25, DECK + 0.53), M["steel_dark"])
            cyl("cart wheel", 0.11, 0.06, (x + sx * 0.36, y + sy * 0.3, DECK + 0.11), M["rubber"],
                rot=(math.pi / 2, 0, 0), verts=20)
    box("cart backing pump", (0.45, 0.35, 0.3), (x - 0.12, y, DECK + 0.48), M["pump paint turbo"], bevel=0.03)
    cyl("cart turbo", 0.16, 0.34, (x + 0.2, y, DECK + 0.94), M["pump paint turbo"], verts=32, bevel=0.01)
    ring("cart turbo flange", 0.2, 0.12, 0.04, (x + 0.2, y, DECK + 1.12), M["steel_dark"], verts=32)
    pipe_z("cart handle", DECK + 0.3, DECK + 1.25, x - 0.47, y - 0.2, 0.02, M["steel"], verts=10)
    pipe_z("cart handle", DECK + 0.3, DECK + 1.25, x - 0.47, y + 0.2, 0.02, M["steel"], verts=10)
    pipe_y("cart handle", y - 0.2, y + 0.2, x - 0.47, DECK + 1.25, 0.02, M["steel"], verts=10)


# -- The pumps -----------------------------------------------------------------
# Each takes the pump's centre line y, the station's half length la and half width lc,
# and its paint.

def pump_turbo(y, la, lc, paint):
    """A turbo pumping station: a maglev turbomolecular pump standing on an elbow from
    the port, backed by a roughing pump on the deck through a foreline (LIGO's roughing
    sets)."""
    port_end = y - PORT_END - 0.3
    side_port(port_end)
    # Elbow up from the port into the turbo's inlet.
    pipe_y("turbo nozzle", port_end, y, 0, LINE_Z, PORT_R, M["steel"], verts=48)
    elbow("turbo elbow", (0, y, LINE_Z), PORT_R, M["steel"])
    pipe_z("turbo riser", LINE_Z, LINE_Z + 0.5, 0, y, PORT_R, M["steel"], verts=48)
    ring("turbo inlet flange", 0.44, 0.3, 0.06, (0, y, LINE_Z + 0.52), M["steel_dark"], verts=64)
    bolt_circle("turbo inlet", 0.4, 12, (0, y, LINE_Z + 0.52), "z", M["steel_dark"], head=0.015, depth=0.08)
    zb = LINE_Z + 0.9
    cyl("turbo body", 0.38, 0.7, (0, y, zb), paint, verts=64, bevel=0.01)
    for a in range(16):   # cooling fins
        ang = a * math.pi / 8
        box("turbo fin", (0.03, 0.1, 0.56), (0.41 * math.cos(ang), y + 0.41 * math.sin(ang), zb),
            M["steel_dark"], rot=(0, 0, ang), bevel=0.003)
    cyl("turbo base", 0.42, 0.06, (0, y, zb - 0.36), M["steel_dark"], verts=64)
    cyl("turbo controller", 0.3, 0.22, (0, y, zb + 0.46), M["steel_dark"], verts=48, bevel=0.01)
    box("turbo controller box", (0.34, 0.2, 0.16), (0, y, zb + 0.65), M["cabinet"], bevel=0.01)
    # The foreline: out of the turbo's exhaust port near its base, an elbow, and a
    # bellows down to the roughing pump's inlet.
    rx, ry = -la + 0.6, y + min(0.65, lc - y - 0.55)
    ze = zb - 0.22
    pipe_x("exhaust port", -0.38, -0.55, y, ze, 0.07, M["steel"], verts=20)
    ring("exhaust flange", 0.1, 0.06, 0.03, (-0.55, y, ze), M["steel_dark"], rot=(0, math.pi / 2, 0), verts=20)
    bellows_x("foreline", -0.55, rx, y, ze, 0.08, M["steel"])
    elbow("foreline elbow", (rx, y, ze), 0.08, M["steel"])
    rough_top = DECK + 0.72
    if abs(ry - y) > 0.01:
        pipe_y("foreline jog", y, ry, rx, ze, 0.07, M["steel"], verts=20)
        elbow("foreline elbow", (rx, ry, ze), 0.08, M["steel"])
    bellows_z("foreline", rough_top, ze, rx, ry, 0.08, M["steel"])
    # Roughing pump: a scroll pump on a skid, its motor, the coupling guard, and an
    # exhaust mist filter.
    box("roughing skid", (1.2, 0.7, 0.08), (rx + 0.35, ry, DECK + 0.04), M["steel_dark"], bevel=0.008)
    box("roughing pump", (0.62, 0.6, 0.55), (rx, ry, DECK + 0.08 + 0.275), paint, bevel=0.04)
    cyl("roughing inlet", 0.1, 0.12, (rx, ry, rough_top - 0.06), M["steel"], verts=20)
    box("coupling guard", (0.18, 0.4, 0.34), (rx + 0.4, ry, DECK + 0.3), M["rail"], bevel=0.02)
    cyl("roughing motor", 0.22, 0.48, (rx + 0.73, ry, DECK + 0.3), M["steel_dark"], rot=(0, math.pi / 2, 0),
        verts=40, bevel=0.01)
    for i in range(8):
        ring("motor fin", 0.25, 0.2, 0.02, (rx + 0.55 + i * 0.05, ry, DECK + 0.3), M["steel_dark"],
             rot=(0, math.pi / 2, 0), verts=40)
    cyl("mist filter", 0.1, 0.32, (rx - 0.2, ry - 0.22, DECK + 0.8), M["steel"], verts=24)
    # The controller cabinet in the far corner, with its cables.
    cx, cy = la - 0.45, lc - 0.55
    cabinet(cx, cy, label_mat=paint)
    cable_tray(cx, cy - 0.3, rx + 0.73, ry - 0.45)
    cable_z(0.3, y + 0.25, DECK, zb + 0.6)


def pump_ion(y, la, lc, paint):
    """A 2500 L/s sputter ion pump: banks of finned pump elements between ferrite magnet
    blocks, on a plinth at the port, with its high-voltage supply and cable (LIGO's
    beam-tube pumps, M890001)."""
    side_port(y - 0.55)
    plinth(0, y + 0.1, 1.3, 1.0, LINE_Z - 0.56)
    box("ion pump body", (1.2, 0.88, 1.04), (0, y + 0.1, LINE_Z), M["steel"], bevel=0.02)
    for i in range(10):
        box("ion pump fin", (0.025, 0.94, 1.0), (-0.54 + i * 0.12, y + 0.1, LINE_Z), M["steel_dark"], bevel=0.003)
    for sz in (-1, 1):
        box("ion pump magnet", (1.26, 0.8, 0.14), (0, y + 0.1, LINE_Z + sz * 0.6), paint, bevel=0.02)
    for sx in (-1, 1):
        box("magnet yoke", (0.08, 0.84, 1.36), (sx * 0.64, y + 0.1, LINE_Z), paint, bevel=0.015)
    cyl("HV feedthrough", 0.06, 0.28, (0.4, y + 0.1, LINE_Z + 0.81), M["rubber"], verts=16)
    cyl("HV feedthrough", 0.06, 0.28, (-0.4, y + 0.1, LINE_Z + 0.81), M["rubber"], verts=16)
    # The HV supply, and its cables down to the deck and along the tray.
    cx, cy = la - 0.45, lc - 0.55
    cabinet(cx, cy, h=1.3, label_mat=paint)
    for sx in (-0.4, 0.4):
        cable_z(sx, y + 0.56, DECK, LINE_Z + 0.9)
    cable_tray(cx, cy - 0.3, 0.4, y + 0.56)


def pump_cryo(y, la, lc, paint):
    """An 80 K cryopump: cold panels in a horizontal housing at the port, under a
    liquid-nitrogen reservoir, fed by a frosted transfer line from a storage dewar
    on the deck (LIGO C960963)."""
    side_port(y - 0.6)
    plinth(0, y, 1.1, 1.1, LINE_Z - 0.52)
    cyl("cryopump housing", 0.52, 1.2, (0, y, LINE_Z), M["steel"], rot=(math.pi / 2, 0, 0), verts=64, bevel=0.01)
    for dy in (-0.45, 0, 0.45):
        ring("housing rib", 0.56, 0.5, 0.05, (0, y + dy, LINE_Z), M["steel_dark"], rot=(math.pi / 2, 0, 0), verts=64)
    cyl("LN2 reservoir", 0.5, 1.1, (0, y, LINE_Z + 1.1), paint, verts=64, bevel=0.02)
    cyl("reservoir lid", 0.52, 0.08, (0, y, LINE_Z + 1.69), M["steel_dark"], verts=64)
    ring("frost band", 0.54, 0.49, 0.22, (0, y, LINE_Z + 0.62), M["frost"], verts=64)
    pipe_z("vent stack", LINE_Z + 1.7, LINE_Z + 2.15, -0.25, y + 0.2, 0.04, M["frost"], verts=12)
    # The storage dewar on legs in the far corner, and the transfer line.
    dx, dy = -la + 0.55, lc - 0.6
    for a in range(3):
        ang = a * 2 * math.pi / 3 + 0.5
        box("dewar leg", (0.06, 0.06, 0.6), (dx + 0.32 * math.cos(ang), dy + 0.32 * math.sin(ang), DECK + 0.3),
            M["steel_dark"], bevel=0.005)
    cyl("storage dewar", 0.42, 1.5, (dx, dy, DECK + 0.6 + 0.75), M["frost"], verts=48, bevel=0.03)
    cyl("dewar head", 0.2, 0.15, (dx, dy, DECK + 2.17), M["steel"], verts=24)
    zt = LINE_Z + 1.4
    pipe_z("transfer line", DECK + 2.2, zt, dx, dy, 0.05, M["frost"], verts=16)
    elbow("transfer elbow", (dx, dy, zt), 0.05, M["frost"])
    pipe_x("transfer line", dx, 0, dy, zt, 0.05, M["frost"], verts=16)
    elbow("transfer elbow", (0, dy, zt), 0.05, M["frost"])
    pipe_y("transfer line", y + 0.48, dy, 0, zt, 0.05, M["frost"], verts=16)
    box("fill valve", (0.16, 0.16, 0.16), (0, (y + 0.5 + dy) / 2, zt), M["frost"], bevel=0.02)
    cabinet(la - 0.45, lc - 0.55, h=1.2, label_mat=paint)


def pump_tsp(y, la, lc, paint):
    """A titanium sublimation pump: a tall water-jacketed can over the port whose walls
    take the titanium film, filament feedthroughs and their power leads on top, the
    small ion pump for the gases titanium does not take, and a chiller for the jacket
    (Advanced Virgo)."""
    port_end = y - PORT_END - 0.25
    side_port(port_end)
    pipe_y("TSP nozzle", port_end, y, 0, LINE_Z, PORT_R, M["steel"], verts=48)
    elbow("TSP elbow", (0, y, LINE_Z), PORT_R, M["steel"])
    plinth(0, y, 1.0, 1.0, LINE_Z - 0.4)
    cyl("TSP can", 0.44, 1.5, (0, y, LINE_Z + 0.6), M["steel"], verts=64, bevel=0.01)
    cyl("water jacket", 0.47, 0.9, (0, y, LINE_Z + 0.55), paint, verts=64, fill=False)
    ring("TSP flange", 0.52, 0.4, 0.06, (0, y, LINE_Z + 1.36), M["steel_dark"], verts=64)
    bolt_circle("TSP flange", 0.48, 16, (0, y, LINE_Z + 1.36), "z", M["steel_dark"], head=0.015, depth=0.08)
    for a in range(3):
        ang = a * 2 * math.pi / 3
        fx, fy = 0.22 * math.cos(ang), y + 0.22 * math.sin(ang)
        cyl("filament feedthrough", 0.06, 0.32, (fx, fy, LINE_Z + 1.55), M["copper"], verts=16)
        cyl("feedthrough insulator", 0.08, 0.08, (fx, fy, LINE_Z + 1.42), M["cabinet"], verts=16)
    # Cooling water in and out of the jacket, from the chiller.
    hx, hy = -la + 0.5, lc - 0.55
    box("chiller", (0.8, 0.55, 0.9), (hx, hy, DECK + 0.45), M["cabinet"], bevel=0.03)
    for i in range(6):
        box("chiller grille", (0.6, 0.012, 0.03), (hx, hy + 0.28, DECK + 0.25 + i * 0.09), M["steel_dark"])
    for k, zz in enumerate((LINE_Z + 0.3, LINE_Z + 0.8)):
        px = -0.5 - 0.08 * k
        pipe_x("cooling line", px, -0.47, y, zz, 0.035, M["copper"], verts=12)
        elbow("cooling elbow", (px, y, zz), 0.035, M["copper"])
        pipe_z("cooling line", DECK + 0.9, zz, px, y, 0.035, M["copper"], verts=12)
    cable_tray(hx, hy - 0.3, -0.5, y)
    # The small ion pump on its own branch of the can.
    pipe_x("ion branch", 0.44, 0.7, y, LINE_Z + 0.2, 0.08, M["steel"], verts=20)
    box("small ion pump", (0.4, 0.34, 0.46), (0.9, y, LINE_Z + 0.2), M["steel_dark"], bevel=0.015)
    for sy in (-1, 1):
        box("small ion magnet", (0.42, 0.06, 0.38), (0.9, y + sy * 0.2, LINE_Z + 0.2), paint, bevel=0.01)
    cabinet(la - 0.4, lc - 0.5, w=0.5, h=1.6, label_mat=paint)
    cable_z(0.25, y + 0.3, DECK, LINE_Z + 1.6)


def pump_neg(y, la, lc, paint):
    """A getter pump: non-evaporable getter cartridges in a flanged body inside their
    activation heater jacket, with the ion pump beside them and the heater controller
    (as LIGO runs today, and the Einstein Telescope plans)."""
    side_port(y - 0.65)
    plinth(0, y, 1.0, 1.3, LINE_Z - 0.4)
    cyl("NEG body", 0.36, 1.3, (0, y, LINE_Z), M["steel"], rot=(math.pi / 2, 0, 0), verts=64, bevel=0.01)
    cyl("heater jacket", 0.4, 0.9, (0, y + 0.05, LINE_Z), paint, rot=(math.pi / 2, 0, 0), verts=64, fill=False)
    for dy in (-0.3, 0.05, 0.4):
        ring("jacket strap", 0.42, 0.38, 0.04, (0, y + dy, LINE_Z), M["steel_dark"], rot=(math.pi / 2, 0, 0), verts=64)
    ring("NEG flange", 0.46, 0.3, 0.06, (0, y + 0.65, LINE_Z), M["steel_dark"], rot=(math.pi / 2, 0, 0), verts=64)
    bolt_circle("NEG flange", 0.42, 12, (0, y + 0.65, LINE_Z), "y", M["steel_dark"], head=0.015, depth=0.08)
    cyl("heater feedthrough", 0.06, 0.28, (0, y + 0.75, LINE_Z), M["copper"], rot=(math.pi / 2, 0, 0), verts=16)
    # The ion pump on top, between its magnets.
    pipe_z("ion pump neck", LINE_Z + 0.3, LINE_Z + 0.5, 0, y - 0.1, 0.1, M["steel"], verts=20)
    box("ion pump body", (0.6, 0.44, 0.6), (0, y - 0.1, LINE_Z + 0.8), M["steel_dark"], bevel=0.015)
    for i in range(5):
        box("ion pump fin", (0.02, 0.48, 0.56), (-0.24 + i * 0.12, y - 0.1, LINE_Z + 0.8), M["steel"], bevel=0.002)
    for sx in (-1, 1):
        box("ion pump magnet", (0.09, 0.46, 0.56), (sx * 0.35, y - 0.1, LINE_Z + 0.8), paint, bevel=0.01)
    # Heater controller and ion pump supply, and the heater's cable.
    cx, cy = la - 0.45, lc - 0.55
    cabinet(cx, cy, label_mat=paint)
    cabinet(-la + 0.45, lc - 0.5, w=0.5, d=0.38, h=1.1, label_mat=paint)
    cable_z(0, y + 0.88, DECK, LINE_Z)
    cable_tray(cx, cy - 0.3, 0, y + 0.88)


PUMP_BUILDERS = {"turbo": pump_turbo, "ion": pump_ion, "cryo": pump_cryo, "tsp": pump_tsp, "neg": pump_neg}


def pump_station(kind, d):
    """A pump chamber with its beam along d (right or up): deck, tube, tee, pump."""
    paint = pump_materials(kind)
    la = 2 * HALF[d]                                  # half its length along the beam
    lc = 1.5 * (TILE_Y if d == "right" else TILE_X)   # half its width across

    def build():
        box("pump deck", (2 * la - 0.12, 2 * lc - 0.12, DECK), (0, 0, DECK / 2), M["deck"], bevel=0.02)
        e = 0.22
        for sy in (-1, 1):
            box("pump deck edge", (2 * la - 0.12, e, 0.012), (0, sy * (lc - 0.06 - e / 2), DECK + 0.006),
                M["hazard"], bevel=0.003)
        tube_run(-la - PAD, la + PAD)
        for x in (-la, la):
            stiffener(x)
        cyl("pump tee", TEE_R, 2 * TEE_HALF, (0, 0, LINE_Z), M["steel"], rot=(0, math.pi / 2, 0), verts=96)
        for x in (-TEE_HALF, TEE_HALF):
            ring("tee flange", TEE_R + 0.08, TUBE_R - 0.01, 0.06, (x, 0, LINE_Z), M["steel_dark"],
                 rot=(0, math.pi / 2, 0), verts=96)
            bolt_circle("tee flange", TEE_R + 0.05, 32, (x, 0, LINE_Z), "x", M["steel_dark"], head=0.014,
                        depth=0.09)
        for dz in (-0.35, 0.35):   # stiffening ribs round the tee
            ring("tee rib", TEE_R + 0.04, TEE_R - 0.01, 0.05, (dz, 0, LINE_Z), M["steel"],
                 rot=(0, math.pi / 2, 0), verts=96)
        tee_pedestal()
        if d == "up":
            # The far side shows only when the tube runs up the screen; across it, the
            # tube hides the deck behind it and anything tall pokes out over the top.
            pump_materials("turbo")
            backfill_rack(la, lc)
            pump_cart(la * 0.45, lc - 0.7)
        for x in (-la + 0.45, la - 0.45):
            tube_support(x)
        # The pump stands on the near side of the tube, over its deck: on the far side
        # the 45-degree view would lift it clear of the deck. Built on +y, turned round.
        y = min(lc - 0.85, 2.1)
        pump = new_objects(lambda: (PUMP_BUILDERS[kind](y, la, lc, paint), guard_rail(la, lc)))
        transform(pump, math.pi)
    along(d, build)


def pump_cells():
    """Every pump kind in both orientations, laid out apart in one scene."""
    cells = []
    for i, kind in enumerate(PUMP_KINDS):
        for j, (orient, d) in enumerate((("horizontal", "right"), ("vertical", "up"))):
            cells.append((f"{kind}_{orient}", kind, d, (j * 6 * TILE_X, i * 7 * TILE_Y)))
    return cells


# ---------------------------------------------------------------------------
# The prototype (era 1): hand-built, 1x1 parts
# ---------------------------------------------------------------------------

# Bench hardware of the 1970s and 80s: small bell-jar tanks wrapped in foil for baking,
# loose cables, and an instrument with a screen as the data box. Not modelled on any one
# prototype. Drawn at the same metres per tile as the rest of the art, which is larger
# than life: a prototype's tile stands for 1 m, and its tube is 0.1 m wide.
BENCH_TUBE_R = 0.2
BENCH_LINE_Z = 0.62
BENCH_BAND = {"vertex": (0.05, 0.13, 0.4), "end": (0.6, 0.38, 0.02)}


def bench_support(x):
    """A clamp on a post with a foot."""
    ring("tube clamp", TUBE_R + 0.03, TUBE_R - 0.01, 0.08, (x, 0, LINE_Z), M["steel_dark"],
         rot=(0, math.pi / 2, 0), verts=48)
    h = LINE_Z - TUBE_R
    cyl("clamp post", 0.045, h, (x, 0, h / 2), M["steel_dark"], verts=16)
    box("clamp foot", (0.24, 0.24, 0.04), (x, 0, 0.02), M["steel_dark"], bevel=0.006)


def bench_materials():
    if "foil" in M:
        return
    pump_materials("turbo")
    foil = material("foil", (0.78, 0.78, 0.76), metallic=1.0, roughness=0.32)
    nt = foil.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    coord = _node(nt, "ShaderNodeTexCoord")
    crumple = nt.nodes.new("ShaderNodeTexVoronoi")
    crumple.inputs["Scale"].default_value = 9.0
    nt.links.new(coord.outputs["Object"], crumple.inputs["Vector"])
    bump = _node(nt, "ShaderNodeBump", Strength=0.9, Distance=0.05)
    nt.links.new(crumple.outputs["Distance"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    M["foil"] = foil
    M["case"] = gritty("instrument case", (0.5, 0.47, 0.38), roughness=0.5, paint=True, wear=0.4)
    M["panel"] = gritty("instrument panel", (0.1, 0.11, 0.12), roughness=0.5, dirt=0.3)
    M["knob"] = material("knob", (0.75, 0.75, 0.72), metallic=0.6, roughness=0.3)
    M["glass"] = material("viewport glass", (0.02, 0.05, 0.06), roughness=0.05)
    for name, colour in BENCH_BAND.items():
        M["band " + name] = gritty("band " + name, colour, roughness=0.5, paint=True, wear=0.4)


def bench_cable(points, r=0.022, mat=None):
    """A loose cable through points, as a smooth curve."""
    curve = bpy.data.curves.new("bench cable", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = r
    curve.bevel_resolution = 3
    s = curve.splines.new("NURBS")
    s.points.add(len(points) - 1)
    for p, co in zip(s.points, points):
        p.co = (*co, 1)
    s.use_endpoint_u = True
    s.order_u = 3
    o = bpy.data.objects.new("bench cable", curve)
    link(o)
    o.data.materials.append(mat or M["rubber"])


def bench_tank(kind):
    """A small vertical tank with a beam port on each side, wrapped in foil below its
    lid. The vertex tank has a blue band and more viewports and cables, the end tank a
    yellow band."""
    bench_materials()
    r, top = (0.56, 1.1) if kind == "vertex" else (0.48, 1.2)
    box("tank base", (1.3, 1.5, 0.07), (0, 0, 0.035), M["steel_dark"], bevel=0.02)
    wrap = cyl("foil wrap", r, top - 0.07, (0, 0, (top + 0.07) / 2), M["foil"], verts=128, bevel=0.0)
    wrap.name = "foil wrap"
    ring("tank band", r + 0.025, r - 0.02, 0.14, (0, 0, top - 0.13), M["band " + kind], verts=96)
    for d in DIRS:
        def port(d=d):
            cyl("port foil", TUBE_R + 0.07, 0.3, (r + 0.05, 0, LINE_Z), M["foil"], rot=(0, math.pi / 2, 0), bevel=0.0)
            tube_run(r - 0.05, HALF[d] + PAD, "port tube")
            tube_flange(HALF[d] - 0.03)
        along(d, port)
    # The lid: a bolted flange, a plate, and what goes through it.
    cyl("lid flange", r + 0.07, 0.07, (0, 0, top), M["steel_dark"], verts=96)
    cyl("lid", r + 0.05, 0.05, (0, 0, top + 0.06), M["steel"], verts=96)
    bolt_circle("lid", r + 0.01, 16, (0, 0, top + 0.095), "z", M["steel_dark"], head=0.03, depth=0.04)
    z = top + 0.085
    if kind == "vertex":
        for a in (0.5, 2.6):
            x, y = 0.27 * math.cos(a), 0.27 * math.sin(a)
            cyl("viewport", 0.15, 0.08, (x, y, z + 0.03), M["steel_dark"], verts=40)
            cyl("viewport glass", 0.105, 0.09, (x, y, z + 0.032), M["glass"], verts=40)
        feeds = ((-0.12, -0.3), (0.14, -0.3), (0.02, -0.12))
    else:
        # The suspension's hanging point: a cap with an adjustment screw.
        cyl("suspension cap", 0.2, 0.16, (0, 0.08, z + 0.07), M["steel"], verts=48)
        cyl("adjuster", 0.05, 0.16, (0, 0.08, z + 0.22), M["copper"], verts=16)
        feeds = ((0.2, -0.25),)
    for i, (x, y) in enumerate(feeds):
        cyl("feedthrough", 0.05, 0.12, (x, y, z + 0.05), M["copper"], verts=16)
        side = -1 if i % 2 == 0 else 1
        colour = (M["rubber"], M["pump paint turbo"], M["copper"])[i % 3]
        bench_cable([(x, y, z + 0.1), (x, y - 0.06, z + 0.26), (x + side * 0.2, y - 0.32, z + 0.05),
                     (x + side * 0.28, -r - 0.12, 0.6), (x + side * 0.3, -r - 0.14, 0.1),
                     (side * 0.62, -r - 0.2, 0.03)], mat=colour)


def bench_data_box():
    """A signal analyser on a trolley: a round screen with a trace, knobs, and a strip of
    chart paper."""
    bench_materials()
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("trolley leg", (0.06, 0.06, 0.42), (sx * 0.52, sy * 0.42, 0.25), M["steel_dark"])
            cyl("trolley wheel", 0.06, 0.05, (sx * 0.52, sy * 0.42, 0.06), M["rubber"], rot=(math.pi / 2, 0, 0), verts=16)
    box("trolley shelf", (1.16, 0.98, 0.05), (0, 0, 0.2), M["steel_dark"])
    box("trolley top", (1.2, 1.0, 0.05), (0, 0, 0.47), M["steel_dark"])
    box("analyser case", (1.1, 0.86, 0.72), (0, 0.03, 0.86), M["case"], bevel=0.03)
    y = -0.41
    box("analyser panel", (1.02, 0.03, 0.64), (0, y, 0.86), M["panel"], bevel=0.008)
    box("screen bezel", (0.56, 0.05, 0.46), (-0.2, y - 0.015, 0.92), M["steel"], bevel=0.02)
    box("screen", (0.46, 0.05, 0.36), (-0.2, y - 0.025, 0.92), glow("screen", (0.03, 0.22, 0.07), 0.5), bevel=0.015)
    trace = glow("trace", (0.3, 1.0, 0.4), 2.5)
    points = []
    for i in range(41):
        t = i / 40
        fall = 0.13 * (2 * t - 1.1) ** 2
        points.append((-0.41 + 0.42 * t, y - 0.056, 0.82 + fall + 0.02 * math.sin(i * 2.4) + (0.1 if i == 17 else 0)))
    bench_cable(points, r=0.012, mat=trace)
    for i in range(6):
        cyl("knob", 0.045, 0.06, (0.24 + 0.15 * (i % 2), y - 0.03, 1.06 - 0.15 * (i // 2)), M["knob"],
            rot=(math.pi / 2, 0, 0), verts=20)
    for i in range(4):
        cyl("socket", 0.025, 0.05, (-0.38 + 0.12 * i, y - 0.02, 0.61), M["copper"], rot=(math.pi / 2, 0, 0), verts=12)
    # On top: a chart recorder with its paper.
    box("recorder", (0.7, 0.5, 0.1), (0.05, 0.1, 1.27), M["panel"], bevel=0.02)
    box("chart paper", (0.46, 0.44, 0.012), (0.0, 0.08, 1.325), material("paper", (0.8, 0.78, 0.68), roughness=0.9))
    pen = [(-0.2 + 0.4 * i / 24, 0.08 + 0.09 * math.sin(i * 1.9) * math.sin(i * 0.5), 1.335) for i in range(25)]
    bench_cable(pen, r=0.008, mat=material("ink", (0.45, 0.02, 0.02)))
    bench_cable([(-0.38, y - 0.04, 0.61), (-0.4, y - 0.2, 0.5), (-0.52, y - 0.22, 0.15), (-0.7, y - 0.1, 0.03)])
    bench_cable([(-0.14, y - 0.04, 0.61), (-0.16, y - 0.18, 0.4), (0.2, y - 0.25, 0.12), (0.7, y - 0.15, 0.03)],
                mat=M["copper"])


def bench_laser():
    """An argon-ion laser: a long head on a small steel table, its aperture lit green,
    with the hoses for its cooling water and its power supply below."""
    bench_materials()
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("table leg", (0.09, 0.09, 0.5), (sx * 0.58, sy * 0.36, 0.25), M["steel_dark"])
    box("table top", (1.4, 0.96, 0.09), (0, 0, 0.53), M["steel"], bevel=0.012)
    box("supply", (0.8, 0.6, 0.38), (0, 0.02, 0.21), M["cabinet"], bevel=0.02)
    box("laser head", (1.14, 0.36, 0.3), (-0.06, 0.1, 0.76), M["pump paint turbo"], bevel=0.03)
    for i in range(7):
        box("laser vent", (0.035, 0.24, 0.012), (-0.4 + i * 0.09, 0.1, 0.915), M["panel"])
    box("laser label", (0.2, 0.012, 0.13), (-0.38, -0.085, 0.77), M["hazard"], bevel=0.0)
    cyl("aperture", 0.09, 0.1, (0.54, 0.1, 0.76), M["steel_dark"], rot=(0, math.pi / 2, 0), verts=24)
    light = glow("argon", (0.12, 1.0, 0.35), 4.0)
    cyl("beam", 0.022, 0.16, (0.62, 0.1, 0.76), light, rot=(0, math.pi / 2, 0), verts=12, bevel=0.0)
    cyl("lamp", 0.035, 0.03, (0.3, 0.1, 0.92), light, verts=16)
    # A steering mirror on a post.
    cyl("mirror post", 0.025, 0.2, (0.6, -0.26, 0.66), M["steel_dark"], verts=12)
    cyl("mirror", 0.085, 0.035, (0.6, -0.26, 0.8), M["knob"], rot=(math.pi / 2, 0, 0.6), verts=32)
    for i, mat in enumerate((M["pump paint turbo"], M["rubber"], M["copper"])):
        x = -0.5 + 0.1 * i
        bench_cable([(x, -0.08, 0.68), (x, -0.36, 0.72), (x - 0.02, -0.6, 0.5), (x, -0.6, 0.12), (x - 0.12, -0.66, 0.03)],
                    r=0.03, mat=mat)


def bench_pump_turbo():
    """A small turbo pump on a stand, backed by a rotary pump through a hose."""
    bench_materials()
    paint = M["pump paint turbo"]
    box("pump board", (1.36, 1.3, 0.05), (0, 0, 0.025), M["steel_dark"], bevel=0.01)
    x, y = -0.24, 0.12
    for a in range(3):
        t = a * 2 * math.pi / 3 + 0.5
        box("stand leg", (0.06, 0.06, 0.32), (x + 0.24 * math.cos(t), y + 0.24 * math.sin(t), 0.2), M["steel_dark"])
    cyl("turbo base", 0.33, 0.06, (x, y, 0.38), M["steel_dark"], verts=48)
    cyl("turbo body", 0.27, 0.5, (x, y, 0.65), paint, verts=48, bevel=0.01)
    for i in range(5):
        ring("turbo fin", 0.31, 0.25, 0.025, (x, y, 0.5 + i * 0.08), M["steel_dark"], verts=48)
    ring("turbo inlet", 0.37, 0.2, 0.07, (x, y, 0.93), M["steel"], verts=64)
    bolt_circle("turbo inlet", 0.31, 12, (x, y, 0.97), "z", M["steel_dark"], head=0.024, depth=0.04)
    cyl("inlet screen", 0.21, 0.02, (x, y, 0.93), M["panel"], verts=48)
    # The rotary pump, and the hose between them.
    box("rotary pump", (0.4, 0.5, 0.34), (0.4, -0.05, 0.24), paint, bevel=0.03)
    cyl("rotary motor", 0.16, 0.36, (0.4, -0.38, 0.24), M["steel_dark"], rot=(math.pi / 2, 0, 0), verts=32, bevel=0.01)
    cyl("rotary inlet", 0.06, 0.1, (0.4, 0.05, 0.45), M["steel"], verts=16)
    bench_cable([(x + 0.26, y, 0.5), (x + 0.5, y, 0.5), (0.4, 0.1, 0.82), (0.4, 0.05, 0.7), (0.4, 0.05, 0.48)],
                r=0.05, mat=M["steel"])
    bench_cable([(x, y - 0.26, 0.45), (x, y - 0.5, 0.4), (x - 0.1, -0.6, 0.08), (-0.68, -0.62, 0.03)])


def bench_pump_ion():
    """A small ion pump: a steel body between magnet blocks, and its high-voltage lead."""
    bench_materials()
    paint = pump_materials("ion")
    box("pump board", (1.2, 1.1, 0.05), (0, 0, 0.025), M["steel_dark"], bevel=0.01)
    for sx in (-1, 1):
        box("pump foot", (0.12, 0.6, 0.16), (sx * 0.36, 0, 0.13), M["steel_dark"])
    box("ion body", (0.62, 0.56, 0.5), (0, 0, 0.46), M["steel"], bevel=0.02)
    for sx in (-1, 1):
        box("ion magnet", (0.17, 0.62, 0.56), (sx * 0.38, 0, 0.46), paint, bevel=0.02)
    box("ion yoke", (0.95, 0.5, 0.07), (0, 0, 0.19), paint, bevel=0.015)
    for i in range(5):
        box("ion fin", (0.02, 0.6, 0.44), (-0.2 + 0.1 * i, 0, 0.46), M["steel_dark"], bevel=0.002)
    cyl("ion neck", 0.16, 0.2, (0, 0.06, 0.8), M["steel"], verts=40)
    ring("ion inlet", 0.27, 0.13, 0.07, (0, 0.06, 0.92), M["steel"], verts=48)
    bolt_circle("ion inlet", 0.225, 8, (0, 0.06, 0.96), "z", M["steel_dark"], head=0.024, depth=0.04)
    cyl("inlet screen", 0.14, 0.02, (0, 0.06, 0.92), M["panel"], verts=40)
    red = material("HV lead", (0.55, 0.03, 0.02), roughness=0.5)
    cyl("HV feedthrough", 0.05, 0.14, (0.16, -0.33, 0.55), M["copper"], rot=(math.pi / 2, 0, 0), verts=16)
    bench_cable([(0.16, -0.38, 0.55), (0.16, -0.62, 0.55), (0.24, -0.66, 0.12), (0.66, -0.6, 0.03)], r=0.032, mat=red)


BENCH_PARTS = {
    "vertex-chamber": lambda: bench_tank("vertex"),
    "end-chamber": lambda: bench_tank("end"),
    "data-box": bench_data_box,
    "laser": bench_laser,
    "turbo-pump": bench_pump_turbo,
    "ion-pump": bench_pump_ion,
}


def bench_tube_piece():
    tube_run(-0.9, 0.9)
    for x in (-0.9, 0.9):
        tube_flange(x)
    for x in (-0.45, 0.45):
        bench_support(x)


def screen_frame(objs, margin=0.12):
    """The screen rectangle (x0, x1, u0, u1) in metres that holds objs and their shadows,
    where u = (y + z) / sqrt(2) is screen-up."""
    xs, us = [], []
    for o in objs:
        if o.type not in ("MESH", "CURVE") or o.name == "floor":
            continue
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            xs.append(p.x)
            us.append((p.y + p.z) / math.sqrt(2))
            if p.z > 0:
                g = p + SUN_DIR * (p.z / -SUN_DIR.z)
                xs.append(g.x)
                us.append(g.y / math.sqrt(2))
    step = 1 / PX_PER_M

    def snap(v, up):
        return (math.ceil(v / step) if up else math.floor(v / step)) * step
    return (snap(min(xs) - margin, False), snap(max(xs) + margin, True),
            snap(min(us) - margin, False), snap(max(us) + margin, True))


def sprite_camera(frame):
    x0, x1, u0, u1 = frame
    cam_data = bpy.data.cameras.new("camera")
    cam = bpy.data.objects.new("camera", cam_data)
    link(cam)
    scene.camera = cam
    cam_data.type = "ORTHO"
    tilt = math.radians(45)
    cam.location = (0, -30 * math.sin(tilt), 30 * math.cos(tilt))
    look_at(cam, (0, 0, 0))
    w = x1 - x0
    h = u1 - u0
    cam_data.ortho_scale = max(w, h)
    cam_data.shift_x = (x0 + x1) / 2 / cam_data.ortho_scale
    cam_data.shift_y = (u0 + u1) / 2 / cam_data.ortho_scale
    cam_data.clip_end = 200
    ppm = PX_PER_M * SUPERSAMPLE
    scene.render.resolution_x = round(w * ppm)
    scene.render.resolution_y = round(h * ppm)
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True


def glowing(o):
    return any(m and m.name.startswith("glow") for m in getattr(o.data, "materials", []))


def render_glow(out):
    """Render only the glowing parts, by their own light, to out-glow.png. Everything
    else is a holdout: it hides the glow behind it but is not drawn."""
    objs = [o for o in bpy.data.objects if o.type in ("MESH", "CURVE") and o.name != "floor"]
    if not any(glowing(o) for o in objs):
        # Nothing glows: leave no glow pass from an earlier render behind.
        if os.path.exists(out + "-glow.png"):
            os.remove(out + "-glow.png")
        return
    bg = scene.world.node_tree.nodes["Background"].inputs["Strength"]
    strength = bg.default_value
    bg.default_value = 0.0
    lights = [o for o in bpy.data.objects if o.type == "LIGHT"]
    for o in lights:
        o.hide_render = True
    for o in objs:
        o.is_holdout = not glowing(o)
    scene.render.filepath = out + "-glow.png"
    bpy.ops.render.render(write_still=True)
    for o in objs:
        o.is_holdout = bool(o.get("context"))
    for o in lights:
        o.hide_render = False
    bg.default_value = strength


def render_passes(out):
    """Render the main pass (no ground), the glow pass, and the shadow pass (only the
    ground's shadow catcher) to out-main.png, out-glow.png and out-shadow.png."""
    floor = bpy.data.objects["floor"]
    floor.hide_render = True
    scene.render.filepath = out + "-main.png"
    bpy.ops.render.render(write_still=True)
    render_glow(out)
    floor.hide_render = False
    for o in bpy.data.objects:
        if o.type in ("MESH", "CURVE") and o is not floor:
            o.visible_camera = False
            # Each tile draws only its own shadow.
            if o.get("context"):
                o.hide_render = True
    # Only the sun casts the game shadow: no sky occlusion haze, no second shadow from
    # the fill light.
    scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    bpy.data.objects["fill"].hide_render = True
    scene.render.filepath = out + "-shadow.png"
    bpy.ops.render.render(write_still=True)


def icon_camera(objs):
    """A 3/4 view from the south-east, framed on objs, for a square icon."""
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type in ("MESH", "CURVE") for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) / 2
    cam_data = bpy.data.cameras.new("camera")
    cam = bpy.data.objects.new("camera", cam_data)
    link(cam)
    scene.camera = cam
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = (hi - lo).length * 0.82
    cam.location = centre + Vector((0.55, -1, 0.75)).normalized() * 30
    cam_data.clip_end = 200
    look_at(cam, centre)
    scene.render.resolution_x = scene.render.resolution_y = 256
    scene.render.film_transparent = True
    bpy.data.objects["floor"].hide_render = True


def build_sprites():
    import json
    global TUBE_R, LINE_Z
    if BENCH_VIEW:
        TUBE_R, LINE_Z = BENCH_TUBE_R, BENCH_LINE_Z
    out = opts["out"]
    info = {"view": VIEW, "tile": TILE, "px_per_m": PX_PER_M, "supersample": SUPERSAMPLE,
            "chamber_size": CHAMBER_SIZE, "cells": {}}
    if VIEW == "sprite-chamber":
        objs = new_objects(build_sprite_chamber)
        info["cells"]["chamber"] = {"offset": [0, 0], "frame": screen_frame(objs)}
    elif VIEW in ("sprite-tubes", "sprite-bench-tubes"):
        only = opts.get("only")   # one variant, for a quick look
        for i, (name, builder) in enumerate(TUBE_VARIANTS.items()):
            if only and name != only:
                continue
            offset = ((i % 4) * CELL_X, (i // 4) * CELL_Y)
            objs = new_objects(builder)
            arms = () if opts.get("context") == "no" else TUBE_ARMS[name]
            context = new_objects(lambda: neighbours(arms))
            transform(objs + context, 0.0, (offset[0], offset[1], 0))
            f = screen_frame(objs)
            su = offset[1] / math.sqrt(2)
            # The variants share one scene, so one would reflect another that in the game
            # is never next to it. Reflected and bounced light ignores the tubes; they
            # still cast shadows.
            for o in objs + context:
                o.visible_glossy = False
                o.visible_diffuse = False
            local = (f[0] - offset[0], f[1] - offset[0], f[2] - su, f[3] - su)
            info["cells"][name] = {"offset": [offset[0], su], "frame": local}
    elif VIEW == "sprite-lamps":
        for i, colour in enumerate(LAMP_COLOURS):
            offset = (i * CELL_X, 0)
            glow = []
            objs = new_objects(lambda: glow.append(lamp(colour)))
            transform(objs, 0.0, (offset[0], offset[1], 0))
            f = screen_frame(objs, margin=0.04)
            g = glow[0]
            info["cells"]["lamp_" + colour] = {
                "offset": list(offset), "frame": (f[0] - offset[0], f[1] - offset[0], f[2], f[3]),
                "light": [g.x, (g.y + g.z) / math.sqrt(2)]}
    elif VIEW == "sprite-pumps":
        only = opts.get("only")
        for name, kind, d, offset in pump_cells():
            if only and kind != only:
                continue
            objs = new_objects(lambda: pump_station(kind, d))
            transform(objs, 0.0, (offset[0], offset[1], 0))
            f = screen_frame(objs)
            su = offset[1] / math.sqrt(2)
            for o in objs:
                o.visible_glossy = False
                o.visible_diffuse = False
            info["cells"][name] = {"offset": [offset[0], su],
                                   "frame": (f[0] - offset[0], f[1] - offset[0], f[2] - su, f[3] - su)}
    elif VIEW == "sprite-bench":
        only = opts.get("only")
        for i, (name, builder) in enumerate(BENCH_PARTS.items()):
            if only and name != only:
                continue
            offset = (i * CELL_X, 0)
            objs = new_objects(builder)
            transform(objs, 0.0, (offset[0], offset[1], 0))
            f = screen_frame(objs)
            for o in objs:
                o.visible_glossy = False
                o.visible_diffuse = False
            info["cells"][name] = {"offset": list(offset), "frame": (f[0] - offset[0], f[1] - offset[0], f[2], f[3])}
    elif VIEW == "icon-bench":
        part = opts.get("part", "vertex-chamber")
        icon_camera(new_objects(bench_tube_piece if part == "beam-tube" else BENCH_PARTS[part]))
    elif VIEW == "icon-pump":
        # Framed on the pump and its tee, so the pump reads at 64 px; the tube and deck
        # run out of the frame.
        objs = new_objects(lambda: pump_station(opts.get("pump", "ion"), "right"))
        icon_camera([o for o in objs if not o.name.startswith(("pump deck", "beam tube", "stiffener",
                                                                 "cradle", "sliding", "support", "anchor"))])
    elif VIEW == "icon-chamber":
        icon_camera(new_objects(build_sprite_chamber))
    elif VIEW == "icon-tube":
        def piece():
            tube_run(-1.1, 1.1)
            for x in (-1.1, 1.1):
                tube_flange(x)
            stiffener(0)
            for x in (-0.6, 0.6):
                tube_support(x)
        icon_camera(new_objects(piece))
    setup_render()
    if VIEW.startswith("icon"):
        scene.render.filepath = out + ".png"
        bpy.ops.render.render(write_still=True)
        return
    frames = [c["frame"] for c in info["cells"].values()]
    offs = [c["offset"] for c in info["cells"].values()]
    frame = (min(f[0] + o[0] for f, o in zip(frames, offs)), max(f[1] + o[0] for f, o in zip(frames, offs)),
             min(f[2] + o[1] for f, o in zip(frames, offs)), max(f[3] + o[1] for f, o in zip(frames, offs)))
    sprite_camera(frame)
    info["frame"] = frame
    info["render_size"] = [scene.render.resolution_x, scene.render.resolution_y]
    render_passes(out)
    with open(out + ".json", "w") as f:
        json.dump(info, f, indent=1)


# ---------------------------------------------------------------------------
# Camera, lights, render
# ---------------------------------------------------------------------------

def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


FILL_SUN = 2.0   # strength of the directional fill: as bright as the area light at the origin


def setup_render():
    world = bpy.data.worlds.new("world")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    # A cool sky against a warm sun: blue in the shadows, gold on the lit faces.
    bg.inputs["Color"].default_value = (0.16, 0.22, 0.34, 1)
    bg.inputs["Strength"].default_value = 0.9

    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy = 7.0
    sun_data.color = (1.0, 0.86, 0.66)
    sun_data.angle = math.radians(3)
    sun = bpy.data.objects.new("sun", sun_data)
    link(sun)
    # Factorio's light comes from the upper left of the screen, so shadows fall to the
    # right and a little down: light travelling east, south, and down.
    sun.location = (-6, 2.5, 7)
    look_at(sun, (0, 0, 0))

    # A cool rim light from behind on the right, to pick out the edges. The chamber
    # gets an area light placed for it. The tubes and lamps, whose variants sit side by
    # side in one scene, get a directional light from the same side, so that each
    # variant is lit alike wherever it sits.
    if VIEW in ("sprite-tubes", "sprite-lamps", "sprite-pumps", "sprite-bench",
                "sprite-bench-tubes") and opts.get("fill") != "area":
        fill_data = bpy.data.lights.new("fill", "SUN")
        fill_data.energy = float(opts.get("fill", FILL_SUN))
        fill_data.angle = math.radians(30)
    else:
        fill_data = bpy.data.lights.new("fill", "AREA")
        fill_data.energy = 900
        fill_data.size = 6
    fill_data.color = (0.6, 0.75, 1.0)
    fill = bpy.data.objects.new("fill", fill_data)
    link(fill)
    fill.location = (6, 7, 6)
    look_at(fill, (0, 0, 1.5))

    scene.render.engine = "CYCLES"
    scene.cycles.samples = int(opts["samples"])
    scene.cycles.use_denoising = True
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for kind in ("METAL", "OPTIX", "CUDA", "HIP", "ONEAPI"):
            try:
                prefs.compute_device_type = kind
                break
            except TypeError:
                continue
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        scene.cycles.device = "GPU"
    except Exception as e:  # CPU is fine, only slower
        print("GPU unavailable:", e)
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - High Contrast"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"


if __name__ == "__main__":
    build_floor()
    build_sprites()
    print("Rendered", opts["out"])
