"""
Icons for the KAGRA track (techtree.md, K.1 to K.16 and the milestones MK.1 and MK.2): a
cold detector under a mountain. Each function builds one small scene; ICONS at the end
names the technology each draws, its kind, and the direction the camera looks from.
"""

import math
import random

from kit import (AXIS_X, AXIS_Y, M, Vector, beam, box, chamber, cone, cyl, flat_line, frost, l_detector, label,
                 line, medal, mirror, mountain, noisy_line, open_cylinder, ring, rock_block, rod, sheet, snowflake,
                 sphere, torus, tube)

FRONT = (0.12, -1, 0.3)
SITE = (0.9, -1, 0.85)
GLASS = (0.35, -1, 0.4)


def sapphire_mass(loc=(0, 0, 0), r=0.8, thick=0.8):
    return mirror(loc, r, thick, "y", body=M["sapphire"], cell=False)


def tunnel_mouth(loc, r=0.6, depth=0.3):
    """An arched tunnel mouth in the xz plane, facing -y."""
    x, y, z = loc
    box("portal", (r * 3.0, depth, r * 2.4), (x, y, z + r * 0.9), M["concrete"], bevel=0.03)
    cyl("tunnel arch", r, depth + 0.02, (x, y - 0.01, z + r * 0.8), M["tunnel"], rot=AXIS_Y, verts=32, bevel=0)
    box("tunnel low", (r * 2, depth + 0.02, r * 0.8), (x, y - 0.01, z + r * 0.4), M["tunnel"], bevel=0)


def tama300():
    """K.1: TAMA300, a 300 metre detector in Tokyo."""
    l_detector(3.0, r=0.55, mat=M["violet_paint"], end_mat=M["violet_paint"])
    label("300", 0.6, (1.9, 1.6, 0.6), M["gold"], rot=(math.radians(60), 0, math.radians(40)))


def kamioka():
    """K.2: going underground at Kamioka: a tunnel into the mountain."""
    mountain((0, 0.6, 0), 2.6, 2.4)
    tunnel_mouth((0, -1.0, 0), 0.5)
    box("road", (1.0, 1.6, 0.04), (0, -1.9, 0.02), M["concrete"], bevel=0)


def cryogenic_sapphire():
    """K.3: cryogenic sapphire: a sapphire mass, cold."""
    sapphire_mass((0, 0, 0), 0.9, 0.9)
    snowflake((0, -0.6, 0), 0.6)


def cryocoolers():
    """K.4: a low-vibration cryocooler: a pulse-tube head with gold-plated cold stages."""
    cyl("motor head", 0.5, 0.7, (0, 0, 2.6), M["cabinet"], verts=32, bevel=0.03)
    ring("flange", 0.7, 0.3, 0.1, (0, 0, 2.2), M["steel_dark"], verts=48)
    rod("first stage tube", (0.15, 0, 2.2), (0.15, 0, 1.3), 0.12, M["spring"])
    rod("regenerator", (-0.15, 0, 2.2), (-0.15, 0, 0.5), 0.1, M["spring"])
    cyl("first stage", 0.4, 0.2, (0, 0, 1.2), M["copper"], verts=32)
    cyl("second stage", 0.3, 0.2, (0, 0, 0.4), M["gold"], verts=32)
    rod("second stage tube", (0.1, 0, 1.1), (0.1, 0, 0.5), 0.08, M["spring"])
    for sx in (-1, 1):
        line("helium hose", [(sx * 0.4, 0, 2.7), (sx * 0.9, 0, 3.1), (sx * 1.3, 0, 2.2)], 0.07, M["cable"],
             smooth=True)
    snowflake((0.9, -0.4, 0.5), 0.35)


def clio():
    """K.5: CLIO: a small cold interferometer in the mine."""
    mountain((0.9, 3.2, 0), 2.6, 2.2)
    rock_block(3.0, 3.0, 0.5, cx=0.9, cy=0.9, grass=False)
    l_detector(1.8, r=0.3, mat=M["frost"], end_mat=M["frost"], ground=False, tube_r=0.1)


def lcgt():
    """K.6: from LCGT to KAGRA: the plan of a cold detector under the mountain."""
    box("blueprint", (2.8, 2.2, 0.01), (0, 0, 0), M["blue_paint"], bevel=0)
    pts = [(-1.2, -0.9), (-0.5, 0.3), (0.1, -0.2), (0.7, 0.6), (1.3, -0.9)]
    line("mountain", [(x, y, 0.012) for x, y in pts], 0.04, M["white_glow"])
    line("plan", [(-0.6, 0.1, 0.012), (-0.6, -0.8, 0.012), (0.6, -0.8, 0.012)], 0.05, M["trace"])
    snowflake((0.9, 0.8, 0.3), 0.35)
    sheet("proposal", 1.4, 1.9, (1.3, -0.7, 0.02), rot=(0, 0, math.radians(20)), lines=8)


def underground_arms():
    """K.7: underground arms: a beam tube running down a tunnel in the rock."""
    rock_block(3.6, 3.0, 2.4)
    box("tunnel", (1.4, 0.05, 1.0), (0, -1.51, -1.5), M["tunnel"], bevel=0)
    cyl("tunnel arch", 0.7, 0.05, (0, -1.51, -1.0), M["tunnel"], rot=AXIS_Y, verts=32, bevel=0)
    tube((0, -1.6, -1.6), (0, -3.0, -1.6), 0.25, rings=0.4)
    box("tunnel floor", (1.4, 1.6, 0.05), (0, -2.3, -2.0), M["concrete"], bevel=0)


def type_a_suspension():
    """K.8: the Type-A suspension: a chain of geometric anti-spring filters, 13.5 metres
    tall."""
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        rod("pendulum leg", (sx * 0.8, sy * 0.4, 0), (sx * 0.6, sy * 0.3, 4.4), 0.06, M["blue_paint"])
    box("top stage", (1.7, 1.0, 0.2), (0, 0, 4.5), M["blue_paint"], bevel=0.03)
    z = 4.4
    for i in range(5):
        line("wire", [(0, 0, z), (0, 0, z - 0.6)], 0.02, M["wire"])
        z -= 0.6
        cyl("filter", 0.45, 0.18, (0, 0, z), M["steel"], verts=48)
        for a in range(8):
            ang = a * math.pi / 4
            cone("gas blade", 0.08, 0.0, 0.42, (0.32 * math.cos(ang), 0.32 * math.sin(ang), z + 0.12),
                 M["blue_paint"]).rotation_euler = (0, math.pi / 2, ang + math.pi)
        z -= 0.09
    line("wire", [(0, 0, z), (0, 0, z - 0.6)], 0.02, M["wire"])
    sapphire_mass((0, 0, z - 0.95), 0.36, 0.3)


def cryogenic_payload():
    """K.9: the cryogenic payload: a sapphire mass on sapphire fibres below a cold
    marionette, in a frosted shield."""
    open_cylinder("shield", 1.1, 3.2, (0, 0.1, 1.6), M["frost"], axis="z")
    box("marionette", (1.4, 0.5, 0.3), (0, 0, 2.6), M["copper"], bevel=0.03)
    sapphire_mass((0, 0, 1.0), 0.55, 0.5)
    for sx in (-1, 1):
        rod("sapphire fibre", (sx * 0.5, 0, 1.2), (sx * 0.5, 0, 2.45), 0.04, M["sapphire"])
    line("wire", [(0, 0, 2.75), (0, 0, 3.4)], 0.03, M["wire"])
    snowflake((0.75, -0.8, 0.2), 0.3)


def cryostats():
    """K.10: a cryostat: nested radiation shields round the test mass, cut away."""
    for r, mat in ((1.4, M["steel"]), (1.15, M["copper"]), (0.9, M["frost"])):
        open_cylinder("shield", r, 2.4, (0, 0, 1.2), mat, axis="z")
    cyl("cryostat floor", 1.4, 0.1, (0, 0, 0.0), M["steel_dark"], verts=48)
    sapphire_mass((0, 0, 1.0), 0.45, 0.4)
    snowflake((0, -1.2, 2.3), 0.35)


def cavern_l(station_mat, cold=False):
    """A detector in caverns under the ground, seen in a cut through the rock."""
    rock_block(3.6, 2.0, 2.6)
    box("cavern", (3.0, 0.05, 1.6), (0, -1.01, -1.5), M["tunnel"], bevel=0)
    pts = [(-1.2, -2.1), (1.2, -2.1), (-1.2, -0.9)]
    flat_line("arm", [pts[1], pts[0], pts[2]], 0.06, M["beam"], y=-1.06)
    for x, z in pts:
        sphere("station", 0.2, (x, -1.1, z), station_mat, segments=20)
    if cold:
        snowflake((0.6, -1.1, -1.1), 0.35)


def ikagra():
    """K.11: iKAGRA: the first, warm run of the detector under the mountain."""
    cavern_l(M["orange_paint"])


def bkagra():
    """K.12: bKAGRA: the detector cooled, its masses frosted."""
    cavern_l(M["frost"], cold=True)


def kagra_interferometer():
    """K.13: KAGRA's interferometer: an L in tunnels, with cold stations."""
    rock_block(4.4, 4.4, 0.8, cx=1.5, cy=1.5, grass=False)
    l_detector(3.0, r=0.4, mat=M["frost"], end_mat=M["frost"], ground=False)
    for x, y in ((3.0, 0), (0, 3.0), (0, 0)):
        snowflake((x, y - 0.6, 1.6), 0.25)


def sapphire_quality():
    """K.14: sapphire quality: a clear sapphire boule, as it is grown."""
    s = sphere("boule", 0.8, (0, 0, 1.2), M["sapphire"])
    s.scale = (1, 1, 1.6)
    cone("boule neck", 0.3, 0.08, 0.6, (0, 0, 2.8), M["sapphire"])
    rod("seed rod", (0, 0, 3.1), (0, 0, 3.8), 0.05, M["steel"])
    for k in range(3):
        sphere("sparkle", 0.06, (0.3 - 0.2 * k, -0.75, 1.5 - 0.3 * k), M["white_glow"], segments=10)


def earthquake_recovery():
    """K.15: earthquake recovery: the seismogram's spike, and a wrench."""
    box("chart", (3.0, 0.05, 1.8), (0, 0.1, 0), M["paper"], bevel=0)
    rnd = random.Random(15)
    pts = []
    for i in range(101):
        t = i / 100
        a = 0.06 + (0.75 * math.exp(-((t - 0.45) / 0.06) ** 2) if t > 0.4 else 0) + (0.3 * math.exp(-(t - 0.45) * 4)
                                                                                     if t > 0.45 else 0)
        pts.append((-1.4 + 2.8 * t, a * math.sin(i * 1.9) + rnd.uniform(-0.03, 0.03)))
    flat_line("seismogram", pts, 0.035, M["red"], y=0.05)
    rod("wrench handle", (0.3, -0.25, -0.9), (1.4, -0.25, 0.2), 0.09, M["silver"])
    torus("wrench jaw", 0.25, 0.08, (1.5, -0.25, 0.32), M["silver"], rot=AXIS_Y)


def kagra_upgrades():
    """K.16: KAGRA upgrades: a sapphire mass and an arrow up."""
    sapphire_mass((-0.4, 0, 0), 0.8, 0.7)
    rod("arrow shaft", (1.0, -0.4, -0.7), (1.0, -0.4, 0.6), 0.14, M["trace"])
    cone("arrow head", 0.35, 0.0, 0.5, (1.0, -0.4, 0.85), M["trace"])


def milestone_o3gk():
    """MK.1: O3GK: KAGRA and GEO600 observing together."""
    medal()
    for x, mat in ((-0.5, M["frost"]), (0.5, M["silver"])):
        flat_line("arm", [(x - 0.3, 0.55), (x - 0.3, -0.35), (x + 0.4, -0.35)], 0.08, mat, y=-0.25)
    flat_line("link", [(-0.5, 0.75), (0, 1.0), (0.5, 0.75)], 0.04, M["trace"], y=-0.25)


def milestone_kagra_intermediate():
    """MK.2: strain data from a cryogenic detector: a frosted reel of tape."""
    medal()
    cyl("reel", 0.75, 0.15, (0, -0.3, 0), M["tier2"], rot=AXIS_Y, verts=64)
    cyl("tape", 0.55, 0.17, (0, -0.3, 0), M["tape"], rot=AXIS_Y, verts=64)
    snowflake((0, -0.5, 0), 0.4)


ICONS = {
    "gw-tama300": (tama300, "technology", SITE),
    "gw-kamioka": (kamioka, "technology", (0.3, -1, 0.35)),
    "gw-cryogenic-sapphire": (cryogenic_sapphire, "technology", GLASS),
    "gw-cryocoolers": (cryocoolers, "technology", (0.3, -1, 0.3)),
    "gw-clio": (clio, "technology", (0.5, -1, 0.7)),
    "gw-lcgt": (lcgt, "technology", (0.2, -1, 1.3)),
    "gw-underground-arms": (underground_arms, "technology", (0.4, -1, 0.45)),
    "gw-type-a-suspension": (type_a_suspension, "technology", (0.4, -1, 0.3)),
    "gw-cryogenic-payload": (cryogenic_payload, "technology", (0.3, -1, 0.35)),
    "gw-cryostats": (cryostats, "technology", (0.3, -1, 0.6)),
    "gw-ikagra": (ikagra, "technology", (0.35, -1, 0.45)),
    "gw-bkagra": (bkagra, "technology", (0.35, -1, 0.45)),
    "gw-kagra-interferometer": (kagra_interferometer, "technology", SITE),
    "gw-sapphire-quality": (sapphire_quality, "technology", (0.3, -1, 0.3)),
    "gw-earthquake-recovery": (earthquake_recovery, "technology", FRONT),
    "gw-kagra-upgrades": (kagra_upgrades, "technology", GLASS),
    "gw-milestone-o3gk": (milestone_o3gk, "technology", FRONT),
    "gw-milestone-kagra-intermediate": (milestone_kagra_intermediate, "technology", FRONT),
}
