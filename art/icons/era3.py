"""
Icons for the technologies of era 3, the third generation (techtree.md, 3.1 to 3.11 and
the milestones M3.1 and M3.2). Each function builds one small scene; ICONS at the end
names the technology each draws, its kind, and the direction the camera looks from.
"""

import math
import random

from kit import (AXIS_X, AXIS_Y, M, Vector, beam, box, chamber, cone, cyl, earth, ellipse_flat, flat_line,
                 filled_ellipse, l_detector, label, line, medal, mirror, neutron_star, open_cylinder, ring,
                 rock_block, rod, satellite, sheet, snowflake, sphere, torus, tube)

FRONT = (0.12, -1, 0.3)
SITE = (0.9, -1, 0.85)


def triangle_site(side=3.6, z=0.0, r=0.45, mat=None, tube_r=0.16, ground=True):
    """A triangular detector: a chamber at each corner and beam tube along each side."""
    pts = [Vector((0, 0, z)), Vector((side, 0, z)), Vector((side / 2, side * math.sqrt(3) / 2, z))]
    if ground:
        box("site", (side + 1.4, side * 0.87 + 1.4, 0.1), (side / 2, side * 0.43, z - 0.05), M["concrete"],
            bevel=0.02)
    for p in pts:
        chamber(tuple(p), r, r * 2.2, mat)
    for i in range(3):
        a, b = pts[i], pts[(i + 1) % 3]
        d = (b - a).normalized()
        tube(tuple(a + d * r * 1.1 + Vector((0, 0, r * 0.9))), tuple(b - d * r * 1.1 + Vector((0, 0, r * 0.9))),
             tube_r, rings=0.6)
    return pts


def lisa_craft(loc, s=1.0):
    """One of LISA's spacecraft: a squat drum with a solar top and two telescopes."""
    x, y, z = loc
    cyl("craft body", 0.6 * s, 0.35 * s, loc, M["foil"], verts=8, bevel=0.02 * s)
    cyl("craft solar top", 0.62 * s, 0.05 * s, (x, y, z + 0.2 * s), M["solar"], verts=8, bevel=0)
    return loc


def third_generation_studies():
    """3.1: third-generation design studies: a blueprint of a triangle underground."""
    box("blueprint", (2.8, 2.2, 0.01), (0, 0, 0), M["blue_paint"], bevel=0)
    pts = [(-0.9, -0.7), (0.9, -0.7), (0, 0.85)]
    line("plan", [(x, y, 0.012) for x, y in pts + [pts[0]]], 0.05, M["white_glow"])
    for x, y in pts:
        ring("plan station", 0.16, 0.11, 0.01, (x, y, 0.015), M["white_glow"], verts=32)
    sheet("study", 1.6, 2.1, (1.2, -0.6, 0.02), rot=(0, 0, math.radians(20)), lines=9)
    cyl("pencil", 0.06, 2.0, (-1.0, -1.0, 0.08), M["orange_paint"], rot=(0, math.pi / 2, math.radians(-30)),
        verts=6)


def underground_siting():
    """3.2: underground siting: a block of rock cut away to show a cavern and its tunnel
    deep under the surface."""
    rock_block(3.6, 2.0, 2.8)
    box("cavern", (1.2, 0.05, 1.0), (-0.8, -1.01, -1.85), M["tunnel"], bevel=0)
    box("tunnel", (2.4, 0.05, 0.5), (0.6, -1.01, -2.1), M["tunnel"], bevel=0)
    box("shaft", (0.35, 0.05, 1.5), (-0.8, -1.01, -0.65), M["tunnel"], bevel=0)
    chamber((-0.8, -1.2, -2.35), 0.32, 0.6, M["white"])
    rod("beam tube", (-0.45, -1.15, -2.1), (1.8, -1.15, -2.1), 0.12, M["white"])
    beam([(-0.45, -1.3, -2.1), (1.8, -1.3, -2.1)], 0.04)


def triangle_null_stream():
    """3.3: the triangle: three detectors in one, whose sum of signals is null."""
    triangle_site()


def xylophone():
    """3.4: the xylophone: two detectors on one site, one warm and one cold."""
    l_detector(3.2, r=0.45, mat=M["red_paint"], end_mat=M["red_paint"], tube_r=0.15)
    # The cold one, inside the warm one.
    for x, y in ((0.9, 0.9), (2.8, 0.9), (0.9, 2.8)):
        chamber((x, y, 0), 0.38, 0.8, M["frost"])
    tube((1.25, 0.9, 0.35), (2.45, 0.9, 0.35), 0.13)
    tube((0.9, 1.25, 0.35), (0.9, 2.45, 0.35), 0.13)
    snowflake((1.6, 1.6, 1.8), 0.45)


def cosmic_explorer_vacuum():
    """3.5: the Cosmic Explorer beam tube: a wide, thin-walled tube, corrugated for
    strength."""
    open_cylinder("wide tube", 1.1, 4.2, (0, 0, 1.1), M["tube"], axis="x")
    for i in range(15):
        x = -2.0 + i * 0.28
        ring("corrugation", 1.16, 1.08, 0.08, (x, 0, 1.1), M["steel_dark"], rot=AXIS_X, verts=64)
    beam([(-2.2, 0, 1.1), (2.2, 0, 1.1)], 0.07)
    box("slab", (4.6, 2.6, 0.12), (0, 0, -0.06), M["concrete"], bevel=0.02)


def lisa_pathfinder():
    """3.6: LISA Pathfinder: a spacecraft with two gold test masses falling freely inside
    it, cut away."""
    open_cylinder("craft wall", 1.4, 0.9, (0, 0, 0.45), M["foil"], axis="z", verts=8)
    cyl("craft floor", 1.4, 0.1, (0, 0, 0.0), M["foil"], verts=8, bevel=0.02)
    for sx in (-1, 1):
        box("test mass housing", (0.6, 0.6, 0.6), (sx * 0.6, 0.0, 0.45), M["silica"], bevel=0.02)
        box("gold test mass", (0.36, 0.36, 0.36), (sx * 0.6, 0.0, 0.45), M["gold"], bevel=0.02)
    beam([(-0.42, 0.0, 0.45), (0.42, 0.0, 0.45)], 0.05)


def lisa():
    """3.7: LISA: three spacecraft in a triangle, joined by laser beams across millions of
    kilometres."""
    pts = [Vector((math.cos(a), 0, math.sin(a))) * 1.8 for a in (math.radians(90), math.radians(210),
                                                                  math.radians(330))]
    for p in pts:
        o = cyl("craft", 0.38, 0.22, tuple(p), M["foil"], rot=AXIS_Y, verts=8, bevel=0.02)
        cyl("craft solar", 0.4, 0.04, tuple(p + Vector((0, 0.13, 0))), M["solar"], rot=AXIS_Y, verts=8, bevel=0)
    for i in range(3):
        a, b = pts[i], pts[(i + 1) % 3]
        d = (b - a).normalized()
        beam([tuple(a + d * 0.4), tuple(b - d * 0.4)], 0.05)


def pulsar_timing_arrays():
    """3.8: pulsar timing arrays: radio dishes timing distant pulsars."""
    for x, s in ((-1.0, 1.0), (1.3, 0.7)):
        c = cyl("dish", 0.9 * s, 0.1 * s, (x, 0, 1.2 * s), M["white"], verts=48, bevel=0.02)
        c.rotation_euler = (math.radians(-35), math.radians(15), 0)
        rod("dish feed", (x, 0, 1.2 * s), (x - 0.1 * s, -0.4 * s, 1.8 * s), 0.04 * s, M["steel"])
        rod("dish mount", (x, 0, 0), (x, 0, 1.1 * s), 0.12 * s, M["white"])
    for i, (x, z) in enumerate(((-1.8, 3.4), (0.2, 3.8), (1.9, 3.2))):
        neutron_star((x, 1.0, z), 0.13)
        line("pulse", [(x, 1.0, z - 0.6), (x * 0.4, 0.3, 1.8)], 0.025, M["trace_dim"])
    box("ground", (4.2, 2.0, 0.1), (0, 0, -0.05), M["grass"], bevel=0.02)


def neg_pumps():
    """3.9: non-evaporable getter pumps: dark getter strips lining the tube, which trap gas
    once heated."""
    open_cylinder("tube", 0.85, 4.0, (0, 0, 0.85), M["tube"], axis="x")
    for k in range(5):
        a = math.radians(200 + k * 35)
        y, z = 0.72 * math.cos(a), 0.85 + 0.72 * math.sin(a)
        box("getter strip", (3.6, 0.2, 0.03), (0, -y * 0 + abs(y), z), M["rock_dark"], bevel=0, rot=(a, 0, 0))
    rnd = random.Random(9)
    for i in range(10):
        sphere("trapped gas", 0.06, (rnd.uniform(-1.6, 1.6), 0.3, rnd.uniform(0.4, 1.3)), M["trace"], segments=10)


def km_filter_cavity():
    """3.10: a kilometre-scale filter cavity: a long tube whose stored light turns the
    squeezed ellipse."""
    tube((-2.4, 0, 0.4), (2.4, 0, 0.4), 0.25, rings=0.6)
    for x in (-2.4, 2.4):
        chamber((x, 0, -0.4), 0.45, 1.0)
    for i, ang in enumerate((0, 45, 90)):
        filled_ellipse("squeezed", 0.55, 0.13, (-1.4 + i * 1.4, -0.1, 1.6), M["trace"], rot=math.radians(ang))


def speedmeter():
    """3.11: the speedmeter: a speedometer's dial, for an interferometer that measures the
    mirrors' speed rather than their position."""
    cyl("dial", 1.4, 0.2, (0, 0.1, 0), M["panel"], rot=AXIS_Y, verts=96)
    torus("dial rim", 1.4, 0.08, (0, 0, 0), M["silver"], rot=AXIS_Y)
    for k in range(9):
        a = math.radians(210 - k * 30)
        rod("dial tick", (1.1 * math.cos(a), -0.02, 1.1 * math.sin(a)), (1.3 * math.cos(a), -0.02, 1.3 * math.sin(a)),
            0.035, M["white_glow"], verts=8)
    a = math.radians(40)
    rod("needle", (0, -0.06, 0), (1.05 * math.cos(a), -0.06, 1.05 * math.sin(a)), 0.05, M["heat"], verts=12)
    cyl("needle hub", 0.15, 0.1, (0, -0.08, 0), M["silver"], rot=AXIS_Y, verts=24)
    ellipse_flat("loop", 0.5, 0.25, 0, -0.65, M["beam"], r=0.04, y=-0.06)


def milestone_cosmic_explorer():
    """M3.1: Cosmic Explorer locks."""
    medal()
    flat_line("arm", [(-0.9, 0.9), (-0.9, -0.7), (1.0, -0.7)], 0.16, M["silver"], y=-0.25)
    for x, z in ((-0.9, -0.7), (-0.9, 0.9), (1.0, -0.7)):
        cyl("station", 0.24, 0.2, (x, -0.3, z), M["gold"], rot=AXIS_Y, verts=32)
    label("40", 0.5, (0.25, -0.25, 0.25), M["gold"])


def milestone_lisa():
    """M3.2: LISA locks."""
    medal()
    pts = [(0, 0.85), (-0.75, -0.45), (0.75, -0.45)]
    flat_line("beams", pts + [pts[0]], 0.05, M["beam"], y=-0.25)
    for x, z in pts:
        cyl("craft", 0.22, 0.15, (x, -0.3, z), M["gold"], rot=AXIS_Y, verts=8)


ICONS = {
    "gw-third-generation-studies": (third_generation_studies, "technology", (0.2, -1, 1.3)),
    "gw-underground-siting": (underground_siting, "technology", (0.45, -1, 0.5)),
    "gw-triangle-null-stream": (triangle_null_stream, "technology", (0.5, -1, 0.9)),
    "gw-xylophone": (xylophone, "technology", SITE),
    "gw-cosmic-explorer-vacuum": (cosmic_explorer_vacuum, "technology", (0.5, -1, 0.45)),
    "gw-lisa-pathfinder": (lisa_pathfinder, "technology", (0.3, -1, 0.75)),
    "gw-lisa": (lisa, "technology", FRONT),
    "gw-pulsar-timing-arrays": (pulsar_timing_arrays, "technology", (0.3, -1, 0.35)),
    "gw-neg-pumps": (neg_pumps, "technology", (0.45, -1, 0.45)),
    "gw-km-filter-cavity": (km_filter_cavity, "technology", (0.3, -1, 0.4)),
    "gw-speedmeter": (speedmeter, "technology", FRONT),
    "gw-milestone-cosmic-explorer": (milestone_cosmic_explorer, "technology", FRONT),
    "gw-milestone-lisa": (milestone_lisa, "technology", FRONT),
}
