"""
Shared shapes and materials for the icons of the mirror chain (mechanics.md, Making mirrors):
the sand and compound that the grinding mill makes, and the blanks and polished substrates of
glass, fused silica, sapphire and silicon. A blank is rough and frosted, with a cast or grown
shape; a polished substrate is a clean disc whose face catches the light.
"""

import math
import random

import bpy

from _kit import *  # noqa: F401,F403
from _kit import H, M

# The angle that turns a face towards the icon camera, which looks from (0.55, -1, 0.75).
FACE = math.atan2(1, -0.55)

MAT = {
    "sand": H.gritty("quartz sand", (0.8, 0.78, 0.72), roughness=0.95, dirt=0.35, grain=3.0),
    "sand_dark": H.gritty("dark grains", (0.12, 0.11, 0.1), roughness=0.9, dirt=0.3, grain=3.0),
    "rouge": H.gritty("jeweller's rouge", (0.4, 0.04, 0.08), roughness=0.9, dirt=0.2, grain=2.5),
    "tin": H.gritty("tin", (0.7, 0.7, 0.72), metallic=1.0, roughness=0.35, dirt=0.2),
    "label": H.material("tin label", (0.95, 0.85, 0.3), roughness=0.6),
    "glass_rough": H.gritty("cast glass", (0.45, 0.7, 0.55), roughness=0.75, dirt=0.1, grain=2.0),
    "glass": H.material("polished glass", (0.5, 0.85, 0.7), roughness=0.05, transmission=0.4),
    "silica_rough": H.gritty("frosted silica", (0.82, 0.88, 0.95), roughness=0.8, dirt=0.05, grain=2.0),
    "silica": H.material("polished silica", (0.78, 0.9, 1.0), roughness=0.04, transmission=0.35),
    "sapphire_rough": H.gritty("raw sapphire", (0.12, 0.3, 0.85), roughness=0.55, dirt=0.05, grain=1.5),
    "sapphire": H.material("polished sapphire", (0.12, 0.35, 1.0), roughness=0.04, transmission=0.45),
    "silicon_rough": H.gritty("silicon ingot", (0.3, 0.32, 0.38), metallic=0.8, roughness=0.5, dirt=0.05),
    "silicon": H.gritty("polished silicon", (0.38, 0.42, 0.5), metallic=1.0, roughness=0.08, dirt=0.0),
    "shine": H.glow("highlight", (1.0, 1.0, 1.0), 1.5),
}


def pile(mat, r=1.0, h=0.8, grains=60, seed=1, grain_mat=None):
    """A heap of powder or sand, with grains scattered over it."""
    bpy.ops.mesh.primitive_cone_add(vertices=64, radius1=r, radius2=r * 0.12, depth=h, location=(0, 0, h / 2))
    heap = bpy.context.active_object
    heap.name = "heap"
    heap.data.materials.append(mat)
    for p in heap.data.polygons:
        p.use_smooth = True
    rng = random.Random(seed)
    for _ in range(grains):
        a, t = rng.uniform(0, 2 * math.pi), rng.uniform(0.15, 0.95)
        rr = r * t
        z = h * (1 - t) + 0.02
        sphere("grain", rng.uniform(0.04, 0.08), (rr * math.cos(a), rr * math.sin(a), z), grain_mat or mat, segments=8)


def _frame():
    """The face's outward direction, towards the camera, and a direction across the face."""
    n = (-math.cos(FACE), -math.sin(FACE))
    t = (-math.sin(FACE), math.cos(FACE))
    return n, t


def disc(mat, r=0.9, thick=0.5, rim=None):
    """A polished substrate: a disc turned to the camera, with a bright streak across its face."""
    rot = facing(FACE)
    cyl("substrate", r, thick, (0, 0, 0), mat, rot=rot, verts=96, bevel=0.03)
    n, _ = _frame()
    f = thick / 2 + 0.006
    # A bright ring round the face, where a polished surface catches the light.
    torus("highlight", r * 0.86, 0.025, (n[0] * f, n[1] * f, 0), MAT["shine"], rot=rot)
    if rim:
        ring("bevel", r + 0.01, r - 0.06, thick + 0.01, (0, 0, 0), rim, rot=rot, verts=96)


def rough_disc(mat, r=0.9, thick=0.6, seed=2):
    """A blank: a thick disc, its edges unfinished, with chips on its face."""
    cyl("blank", r, thick, (0, 0, 0), mat, rot=facing(FACE), verts=24, bevel=0.08)
    rng = random.Random(seed)
    n, t = _frame()
    for _ in range(6):
        a, d = rng.uniform(0, 2 * math.pi), rng.uniform(0.2, 0.8) * r
        x, z = d * math.cos(a), d * math.sin(a)
        sphere("chip", rng.uniform(0.06, 0.12), (n[0] * thick / 2 + t[0] * x, n[1] * thick / 2 + t[1] * x, z), mat,
               segments=8)


def boule(mat, r=0.65, h=1.8, cone=0.5):
    """A grown crystal or fused boule: a cylinder with a rounded crown and a cone below, standing."""
    cyl("boule", r, h, (0, 0, 0), mat, verts=48, bevel=0.05)
    s = sphere("crown", r, (0, 0, h / 2), mat)
    s.scale = (1, 1, 0.45)
    c = cyl("seed cone", r * 0.55, cone, (0, 0, -h / 2 - cone / 2), mat, verts=48, bevel=0.03)
    return c
