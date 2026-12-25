"""
Icons for the technologies of era 2, the kilometre observatories (techtree.md, 2.1 to
2.43 and the milestones M2.1 to M2.12). Each function builds one small scene; ICONS at the
end names the technology each draws, its kind, and the direction the camera looks from.
"""

import math
import random

from kit import (filled_ellipse, open_cylinder, snowflake, AXIS_X, AXIS_Y, M, Vector, beam, black_hole_ball, box, chamber, chirp_points, coil, cone, cyl,
                 earth, ellipse_flat, flat_line, frost, label, laser_head, l_detector, line, medal, michelson,
                 mirror, neutron_star, noise_curve, noisy_line, pendulum, plot, ring, rod, satellite, sheet, sphere,
                 star, surface_grid, table, torus, tube, wave_line)

FRONT = (0.12, -1, 0.3)
THREE_Q = (0.55, -1, 0.75)
SITE = (0.9, -1, 0.85)      # a view across an L-shaped site from its south-east
GLASS = (0.35, -1, 0.4)


# ---------------------------------------------------------------------------
# Shared pieces
# ---------------------------------------------------------------------------

def test_mass(loc=(0, 0, 0), r=0.9, thick=0.75, body=None, face=None):
    """A large test mass seen from its coated face, without a cell."""
    return mirror(loc, r, thick, "y", body=body, face=face, cell=False)


def coating_stack(colours, loc=(0, 0, 0), r=0.85, step=0.3):
    """A mirror with its coating layers fanned out beside it, like cards."""
    mirror((loc[0] - 0.4, loc[1], loc[2]), r + 0.05, 0.6, "x", cell=False)
    for i, mat in enumerate(colours):
        cyl("coating layer", r, 0.06, (loc[0] + step * i, loc[1], loc[2]), mat, rot=AXIS_X, verts=64, bevel=0)


def chain(loc, stages, mass_r=0.4, spacing=0.9, mass=None, stage_mat=None, wire=None):
    """Masses hung one below another, as in a multi-stage suspension. Returns the lowest
    mass's centre."""
    x, y, z = loc
    box("suspension point", (1.4, 0.4, 0.14), (x, y, z + 0.07), M["frame"], bevel=0.02)
    prev = z
    for i in range(stages):
        cz = z - spacing * (i + 1)
        last = i == stages - 1
        for sx in (-1, 1):
            line("wire", [(x + sx * 0.3, y, prev), (x + sx * 0.3, y, cz + mass_r * 0.6)], 0.014, wire or M["wire"])
        if last:
            mirror((x, y, cz), mass_r, mass_r * 0.9, "y", body=mass, cell=False)
        else:
            cyl("stage", mass_r * 1.05, mass_r * 0.7, (x, y, cz), stage_mat or M["steel"], verts=48)
        prev = cz - mass_r * 0.35
    return (x, y, z - spacing * stages)


def tower(loc, h=4.0, r=0.6, mat=None):
    """A tall vacuum tower, as Virgo's and KAGRA's suspensions hang in."""
    x, y, z = loc
    cyl("tower", r, h, (x, y, z + h / 2), mat or M["white"], verts=48, bevel=0.02)
    for k in range(1, 4):
        ring("tower flange", r + 0.06, r - 0.02, 0.08, (x, y, z + h * k / 4), M["steel_dark"], verts=48)
    s = sphere("tower top", r, (x, y, z + h), mat or M["white"])
    s.scale = (1, 1, 0.4)


# ---------------------------------------------------------------------------
# Era 2
# ---------------------------------------------------------------------------

def kilometre_beam_tube():
    """2.1: a kilometre beam tube under its concrete cover, running away into the distance."""
    tube((0, -2, 0.6), (0, 6, 0.6), 0.55, rings=0.8)
    box("cover", (1.8, 8.0, 0.1), (0, 2, 0.0), M["concrete"], bevel=0.02)
    for sx in (-1, 1):
        box("cover wall", (0.12, 8.0, 1.2), (sx * 0.85, 2, 0.6), M["concrete"], bevel=0.02)
    ring("tube flange", 0.68, 0.45, 0.12, (0, -2, 0.6), M["steel_dark"], rot=AXIS_Y)


def initial_ligo():
    """2.2: the initial LIGO configuration: an L of kilometre arms."""
    l_detector(3.0, r=0.6, beams=False)


def matched_filtering():
    """2.3: matched filtering: a template laid over noisy data."""
    rnd = random.Random(2)
    noisy = [(i / 80, 0.5 + 0.18 * rnd.uniform(-1, 1)) for i in range(81)]
    chirp = [((x + 1.1) / 2.2, 0.5 + z * 0.45) for x, z in chirp_points(amp=0.8, cycles=6)]
    plot(noisy, M["trace_dim"], extra=[(chirp, M["beam_violet"])])


def numerical_relativity():
    """2.4: numerical relativity: two black holes on a grid, about to merge."""
    def f(x, y):
        return -0.9 / (1 + ((x - 0.8) ** 2 + y ** 2) / 0.2) - 0.9 / (1 + ((x + 0.8) ** 2 + y ** 2) / 0.2)
    surface_grid(f, half=2.6, lines=13, steps=80, r=0.03)
    for sx in (-1, 1):
        black_hole_ball((sx * 0.8, 0, 0.0), 0.35)
    pts = []
    for i in range(200):
        t = i / 200 * 2.5 * 2 * math.pi
        r = 0.8 * (1 - i / 260)
        pts.append((r * math.cos(t), r * math.sin(t), 0.05))
    line("inspiral", pts, 0.025, M["orbit"])


def gamma_ray_burst_monitor():
    """2.5: a gamma-ray burst monitor in orbit, and a burst going off."""
    satellite((0, 0, 0), 0.9)
    star((1.2, 0.5, 1.6), 0.3, M["beam_violet"], rays=True)


def detector_network():
    """2.6: the detector network: observatories on the Earth, linked."""
    earth((0, 0, 0), 1.5)
    pts = [Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))) * 1.55
           for a, b in ((-1.9, 0.6), (-1.1, 0.75), (-1.45, 0.05))]
    for p in pts:
        sphere("observatory", 0.14, tuple(p), M["gold"], segments=16)
    for i in range(3):
        a, b = pts[i], pts[(i + 1) % 3]
        mid = (a + b) / 2
        mid = mid.normalized() * 2.0
        line("link", [tuple(a), tuple(mid), tuple(b)], 0.035, M["trace"], smooth=True)


def photon_calibrators():
    """2.7: photon calibrators: laser beams that push the test mass by a known amount."""
    test_mass((1.0, 0, 0), 0.9, 0.7)
    for z in (0.45, -0.45):
        beam([(-1.6, -0.6, z * 1.4), (0.6, -0.36, z)], 0.07, M["beam_violet"])
    laser_head((-2.0, -0.62, 0.62), 0.7, angle=math.radians(-12), mat=M["cabinet"])
    laser_head((-2.0, -0.62, -0.62), 0.7, angle=math.radians(12), mat=M["cabinet"])
    cone("push", 0.18, 0.0, 0.4, (1.0, 0, 1.25), M["gold"])


def low_hydrogen_steel():
    """2.8: low-hydrogen stainless steel: a coil of sheet, baked so that it gives off
    little hydrogen."""
    cyl("steel coil", 1.0, 1.0, (0, 0, 0.5), M["spring"], rot=AXIS_X, verts=64)
    ring("coil core", 0.4, 0.3, 1.02, (0, 0, 0.5), M["steel_dark"], rot=AXIS_X, verts=48)
    for k in range(5):
        ring("coil wrap", 0.45 + k * 0.11, 0.44 + k * 0.11, 1.03, (0, 0, 0.5), M["steel_dark"], rot=AXIS_X, verts=64)
    rnd = random.Random(3)
    for i in range(7):
        sphere("hydrogen", 0.1, (rnd.uniform(-0.6, 0.6), rnd.uniform(-0.3, 0.3), 1.4 + i * 0.2), M["white_glow"],
               segments=12)
    box("bakeout plate", (2.2, 1.6, 0.12), (0, 0, -0.06), M["heat"], bevel=0.02)


def cryopumps():
    """2.9: an 80 K cryopump: a vessel of liquid nitrogen on the beam tube, frosted."""
    tube((-2.0, 0, 0.5), (2.0, 0, 0.5), 0.35, rings=0.5)
    cyl("cryopump", 0.65, 1.6, (0, 0, 1.4), M["frost"], verts=48, bevel=0.03)
    ring("cryopump flange", 0.72, 0.5, 0.1, (0, 0, 0.7), M["steel_dark"], verts=48)
    frost((0, 0, 1.4), 0.75, n=24)
    for i in range(4):
        sphere("vapour", 0.1 + 0.03 * i, (0.25 + 0.05 * i, 0.1, 2.35 + 0.2 * i), M["frost"], segments=16)


def titanium_sublimation_pumps():
    """2.9a: a titanium sublimation pump: a hot filament throws titanium onto the walls,
    where it traps gas."""
    open_cylinder("pump wall", 0.9, 1.6, (0, 0.0, 0.8), M["steel"], axis="z")
    cyl("pump floor", 0.9, 0.06, (0, 0, 0.0), M["steel_dark"], verts=48)
    cyl("filament post", 0.08, 1.6, (0, 0, 0.8), M["steel_dark"], verts=16)
    pts = [(0.1 * math.cos(t * 0.5), 0, 0.3 + t * 0.06) for t in range(20)]
    for k in range(3):
        rod("filament", (-0.25 + 0.25 * k, 0, 0.3), (-0.25 + 0.25 * k, 0, 1.4), 0.05, M["heat"])
    rnd = random.Random(6)
    for i in range(18):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(0.3, 0.8)
        sphere("titanium spray", 0.04, (r * math.cos(a), -abs(r * math.sin(a)) * 0.6, rnd.uniform(0.4, 1.4)),
               M["white_glow"], segments=8)



def gate_valves():
    """2.10: a gate valve between two lengths of beam tube."""
    tube((-2.2, 0, 0.8), (-0.45, 0, 0.8), 0.4, rings=0)
    tube((0.45, 0, 0.8), (2.2, 0, 0.8), 0.4, rings=0)
    box("valve body", (0.8, 1.2, 1.4), (0, 0, 0.9), M["blue_paint"], bevel=0.04)
    for sx in (-1, 1):
        ring("valve flange", 0.6, 0.38, 0.1, (sx * 0.45, 0, 0.8), M["steel_dark"], rot=AXIS_X)
    cyl("bonnet", 0.3, 0.8, (0, 0, 2.0), M["blue_paint"], verts=32)
    torus("handwheel", 0.45, 0.06, (0, 0, 2.5), M["red"])
    for a in range(3):
        rod("spoke", (0, 0, 2.5), (0.45 * math.cos(a * 2.1), 0.45 * math.sin(a * 2.1), 2.5), 0.04, M["red"])


def superattenuator():
    """2.11: the Virgo superattenuator: a chain of filters hung from an inverted pendulum."""
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        rod("inverted pendulum leg", (sx * 0.9, sy * 0.4, 0), (sx * 0.7, sy * 0.3, 4.2), 0.06, M["frame"])
    box("top ring", (1.9, 1.0, 0.2), (0, 0, 4.3), M["frame"], bevel=0.03)
    z = 4.2
    for i in range(6):
        line("wire", [(0, 0, z), (0, 0, z - 0.55)], 0.02, M["wire"])
        z -= 0.55
        cyl("filter", 0.45, 0.22, (0, 0, z), M["steel"], verts=48)
        for a in range(6):
            ang = a * math.pi / 3
            box("blade", (0.3, 0.05, 0.03), (0.3 * math.cos(ang), 0.3 * math.sin(ang), z + 0.13), M["spring"],
                bevel=0, rot=(0, 0, ang))
        z -= 0.11
    line("wire", [(0, 0, z), (0, 0, z - 0.6)], 0.02, M["wire"])
    mirror((0, 0, z - 0.95), 0.38, 0.3, "y", cell=False)


def active_seismic_isolation():
    """2.12: active seismic isolation: a platform held still by actuators that work
    against the ground's motion."""
    box("ground", (3.6, 2.4, 0.2), (0, 0, -0.1), M["concrete"], bevel=0.02)
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cyl("actuator", 0.25, 0.8, (sx * 1.2, sy * 0.7, 0.4), M["hepi"], verts=32)
        cyl("actuator rod", 0.1, 0.4, (sx * 1.2, sy * 0.7, 0.95), M["spring"], verts=16)
    box("platform", (3.2, 2.0, 0.25), (0, 0, 1.25), M["steel"], bevel=0.03)
    cyl("seismometer", 0.3, 0.4, (0.8, 0, 1.58), M["gold"], verts=32)
    noisy_line("ground motion", -1.7, 1.7, -0.5, 0.15, M["heat"], r=0.04, y=-1.3, n=40)
    flat_line("still", [(-1.7, 2.1), (1.7, 2.1)], 0.05, M["trace"], y=-1.0)


def monolithic_suspensions():
    """2.13: a monolithic suspension: the glass mass hung on glass fibres welded to it."""
    test_mass((0, 0, 0), 0.8, 0.7)
    for sx in (-1, 1):
        box("silica ear", (0.14, 0.3, 0.3), (sx * 0.82, 0, 0.2), M["silica"], bevel=0.02)
        line("silica fibre", [(sx * 0.85, 0, 0.35), (sx * 0.8, 0, 2.2)], 0.025, M["white_glow"])
    box("upper mass", (2.0, 0.6, 0.4), (0, 0, 2.4), M["silica"], bevel=0.03)


def quadruple_suspensions():
    """2.14: a quadruple suspension: four masses hung one below another."""
    chain((0, 0, 4.0), 4, 0.45, 0.95)


def newtonian_noise():
    """2.15: Newtonian noise: waves in the ground whose changing pull moves the test
    mass."""
    def f(x, y):
        return 0.2 * math.sin(2.2 * x + 0.5 * y)
    surface_grid(f, half=2.4, lines=12, steps=60, r=0.03, mat=M["rock"])
    test_mass((0, 0, 1.6), 0.6, 0.5)
    for sx in (-1, 1):
        line("pull", [(sx * 0.5, -0.2, 1.0), (sx * 0.9, -0.2, 0.35)], 0.04, M["orbit"])
        cone("arrow", 0.12, 0.0, 0.25, (sx * 0.95, -0.2, 0.3), M["orbit"])


def heavy_fused_silica():
    """2.16: heavy fused silica test masses, on a weighing scale."""
    box("scale base", (2.4, 1.6, 0.25), (0, 0, 0.125), M["cabinet"], bevel=0.04)
    box("scale pan", (2.0, 1.3, 0.08), (0, 0, 0.3), M["spring"], bevel=0.02)
    box("scale readout", (0.8, 0.05, 0.18), (0, -0.82, 0.13), M["meter"], bevel=0)
    test_mass((0, 0, 1.25), 0.9, 1.1)


def coating_thermal_noise():
    """2.17: coating thermal noise: the coating's jitter, hot on the mirror's face."""
    test_mass((0, 0.2, 0), 0.9, 0.5)
    cyl("hot coating", 0.82, 0.04, (0, -0.07, 0), M["red_paint"], rot=AXIS_Y, verts=64, bevel=0)
    noisy_line("jitter", -1.1, 1.1, 1.3, 0.12, M["heat"], r=0.04, y=-0.3, n=40, seed=8)


def doped_tantala_coatings():
    """2.18: titania-doped tantala coatings: layers of doped tantala and silica."""
    coating_stack([M["coating_gold"], M["silica"]] * 3 + [M["coating_gold"]])


def thermal_compensation():
    """2.19: thermal compensation: a ring heater round the mirror and a CO2 laser that
    correct the lens the beam heats into it."""
    test_mass((0, 0, 0), 0.8, 0.6)
    torus("ring heater", 0.95, 0.11, (0, -0.1, 0), M["red_paint"], rot=AXIS_Y)
    laser_head((-1.8, -1.4, 0.6), 1.0, angle=math.radians(30), mat=M["cabinet"])
    beam([(-1.4, -1.15, 0.6), (-0.1, -0.4, 0.1)], 0.06, M["beam_violet"])


def parametric_instability_dampers():
    """2.20: parametric instability dampers: small tuned dampers bonded to the mass's
    barrel."""
    test_mass((0, 0, 0), 0.9, 0.8)
    for a in range(8):
        ang = a * math.pi / 4
        box("damper", (0.25, 0.2, 0.18), (0.95 * math.cos(ang), 0, 0.95 * math.sin(ang)), M["gold"], bevel=0.02,
            rot=(0, -ang, 0))


def point_absorbers():
    """2.21: point absorbers: specks in the coating that soak up the beam and glow hot."""
    test_mass((0, 0, 0), 0.95, 0.6)
    rnd = random.Random(21)
    for i in range(6):
        a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(0.1, 0.65)
        sphere("absorber", 0.08, (r * math.cos(a), -0.33, r * math.sin(a)), M["heat"], segments=12)
        ring("hot halo", 0.2, 0.12, 0.01, (r * math.cos(a), -0.32, r * math.sin(a)), M["orbit"], rot=AXIS_Y,
             verts=24)


def scattered_light_baffles():
    """2.22: scattered-light baffles: serrated cones inside the beam tube, cut away."""
    open_cylinder("tube half", 0.9, 4.0, (0, 0.0, 0), M["tube"], axis="x")
    for i in range(5):
        x = -1.6 + i * 0.8
        cone("baffle", 0.88, 0.5, 0.3, (x, 0, 0), M["steel_dark"], verts=24).rotation_euler = AXIS_X
    beam([(-2.4, 0, 0), (2.4, 0, 0)], 0.06)


def prestabilised_laser():
    """2.23: the pre-stabilised laser: a laser locked to a reference cavity."""
    table(3.6, 2.0, holes=False)
    laser_head((-1.0, -0.4, 0.3), 1.2)
    cyl("reference cavity", 0.25, 1.4, (0.6, 0.5, 0.4), M["silica"], rot=AXIS_X, verts=32)
    for x in (-0.1, 1.3):
        cyl("cavity mount", 0.1, 0.3, (x, 0.5, 0.15), M["steel_dark"], verts=12)
    beam([(-0.4, -0.4, 0.3), (1.6, -0.4, 0.3)], 0.06)
    beam([(0.6, -0.4, 0.3), (0.6, 0.5, 0.4)], 0.02)
    flat_line("stable", [(-1.6, 1.4), (1.6, 1.4)], 0.05, M["trace"], y=0.0)


def output_mode_cleaner():
    """2.24: the output mode cleaner: a bowtie cavity of four mirrors on a small bench."""
    table(3.4, 2.0, holes=False)
    pts = [(-1.1, -0.5), (1.1, 0.5), (1.1, -0.5), (-1.1, 0.5)]
    z = 0.4
    for x, y in pts:
        mirror((x, y, z), 0.2, 0.1, math.atan2(-y, -x), mount=0)
    beam([(x, y, z) for x, y in pts + [pts[0]]], 0.04)
    beam([(-2.0, -0.5, z), (-1.1, -0.5, z)], 0.03)


def resonant_sideband_extraction():
    """2.25: resonant sideband extraction: the signal mirror broadens the detector's
    band, shown as a narrow peak widened."""
    narrow = [(i / 100, 0.1 + 0.8 * math.exp(-((i / 100 - 0.5) / 0.06) ** 2)) for i in range(101)]
    wide = [(i / 100, 0.1 + 0.6 * math.exp(-((i / 100 - 0.5) / 0.22) ** 2)) for i in range(101)]
    plot(wide, M["beam_violet"], extra=[(narrow, M["trace_dim"])])


def squeezed_light_injection():
    """2.26: squeezed-light injection: the squeezer's beam enters the interferometer's dark
    port through a Faraday isolator."""
    box("squeezer", (1.2, 1.0, 0.8), (-1.6, 0, 0.4), M["blue_paint"], bevel=0.04)
    cyl("faraday isolator", 0.3, 0.8, (0.0, 0, 0.4), M["magnet"], rot=AXIS_X, verts=32)
    beam([(-1.0, 0, 0.4), (2.0, 0, 0.4)], 0.07, M["beam_violet"])
    chamber((2.4, 0, 0), 0.6, 1.2)
    ellipse_flat("squeezed", 0.7, 0.18, -0.6, 1.5, M["trace"], r=0.06, y=0.0)


def frequency_dependent_squeezing():
    """2.27: frequency-dependent squeezing: a filter cavity turns the squeezed ellipse
    with frequency."""
    tube((-2.2, 0, 0.3), (2.2, 0, 0.3), 0.22, rings=0.7)
    for x in (-2.2, 2.2):
        chamber((x, 0, -0.4), 0.35, 0.8)
    for i, ang in enumerate((0, 30, 60, 90)):
        ellipse_flat("squeezed", 0.5, 0.13, -1.5 + i * 1.0, 1.6, M["trace"], r=0.05, rot=math.radians(ang), y=0.0)


def initial_ligo_science_runs():
    """2.28: the initial LIGO science runs: the control room's range chart, kept up for
    months."""
    rnd = random.Random(28)
    pts = []
    v = 0.4
    for i in range(61):
        v = min(0.85, max(0.2, v + rnd.uniform(-0.06, 0.07)))
        pts.append((i / 60, v if i % 17 != 9 else 0.05))
    plot(pts, M["trace"])
    box("desk", (3.6, 1.0, 0.15), (0, -0.4, -0.1), M["cabinet"], bevel=0.02)


def advanced_ligo():
    """2.29: the Advanced LIGO configuration: an L with blue chambers and arm cavities."""
    l_detector(3.0, r=0.6, mat=M["blue_paint"], end_mat=M["blue_paint"], tube_r=0.22)


def advanced_virgo():
    """2.30: Advanced Virgo: an L with tall towers for its superattenuators."""
    box("site", (4.6, 4.6, 0.1), (1.5, 1.5, -0.05), M["concrete"], bevel=0.02)
    tower((0, 0, 0), 2.6, 0.5)
    tower((0.9, -0.8, 0), 2.2, 0.4)
    tube((0.5, 0, 0.5), (3.0, 0, 0.5), 0.2)
    tube((0, 0.5, 0.5), (0, 3.0, 0.5), 0.2)
    for x, y in ((3.0, 0), (0, 3.0)):
        tower((x, y, 0), 2.4, 0.45)


def low_loss_coatings():
    """2.31: low-loss mirror coatings: a mirror that sends back nearly all of its light."""
    test_mass((0, 0, 0), 0.9, 0.6, face=M["coating_gold"])
    beam([(-2.2, -1.6, 0.5), (0, -0.35, 0)], 0.07)
    beam([(0, -0.35, 0), (2.2, -1.6, 0.5)], 0.07)


def balanced_homodyne_readout():
    """2.32: balanced homodyne readout: the signal beats against a local oscillator on a
    beamsplitter, between two photodiodes."""
    table(3.4, 3.0, holes=False)
    z = 0.4
    cyl("beamsplitter", 0.3, 0.08, (0, 0, z), M["silica"], rot=(0, math.pi / 2, -math.pi / 4), verts=48)
    beam([(-1.6, 0, z), (0, 0, z)], 0.05, M["beam_violet"])
    beam([(0, -1.4, z), (0, 0, z)], 0.05)
    for p, q in (((1.2, 0, z), (0, 0, z)), ((0, 1.2, z), (0, 0, z))):
        beam([q, p], 0.04, M["white_glow"])
        box("photodiode", (0.35, 0.35, 0.35), p, M["cabinet"], bevel=0.03)
    line("subtract", [(1.2, 0, z + 0.2), (1.2, 1.2, 1.4), (0, 1.2, z + 0.2)], 0.03, M["gold"], smooth=True)


def newtonian_noise_subtraction():
    """2.33: Newtonian noise subtraction: an array of seismometers whose readings predict
    the ground's pull."""
    box("ground", (4.0, 4.0, 0.12), (0, 0, -0.06), M["grass"], bevel=0.02)
    chamber((0, 0, 0), 0.5, 1.0)
    for i in range(3):
        for j in range(3):
            if i == 1 and j == 1:
                continue
            x, y = (i - 1) * 1.5, (j - 1) * 1.5
            cyl("seismometer", 0.2, 0.3, (x, y, 0.15), M["gold"], verts=24)
            line("cable", [(x, y, 0.05), (x * 0.3, y * 0.3, 0.05)], 0.025, M["trace"])


def heavy_test_masses():
    """2.34: 100 kg test masses."""
    test_mass((0, 0, 0), 1.0, 1.0)
    label("100", 0.75, (0, -0.56, -0.05), M["gold"])


def heavier_suspensions():
    """2.35: heavier suspensions: a big frame for a heavier mass."""
    for sx in (-1, 1):
        box("frame leg", (0.3, 0.3, 3.6), (sx * 1.3, 0, 1.8), M["frame"], bevel=0.03)
    box("frame top", (3.0, 0.5, 0.35), (0, 0, 3.6), M["frame"], bevel=0.03)
    box("frame foot", (3.2, 1.0, 0.2), (0, 0, 0.1), M["frame"], bevel=0.03)
    test_mass((0, 0, 1.3), 0.95, 0.9)
    for sx in (-1, 1):
        line("fibre", [(sx * 0.9, 0, 1.4), (sx * 0.8, 0, 3.4)], 0.04, M["wire"])


def crystalline_coatings():
    """2.36: crystalline coatings: a lattice grown in layers on the mirror's face."""
    test_mass((0, 0.6, 0), 0.95, 0.5)
    for i in range(4):
        for j in range(4):
            for k in range(2):
                p = (-0.6 + i * 0.4, -0.1 - k * 0.4, -0.6 + j * 0.4)
                sphere("atom", 0.09, p, M["coating_gold"] if (i + j + k) % 2 else M["sapphire"], segments=16)
                if i < 3:
                    rod("bond", p, (p[0] + 0.4, p[1], p[2]), 0.025, M["silver"], verts=8)
                if j < 3:
                    rod("bond", p, (p[0], p[1], p[2] + 0.4), 0.025, M["silver"], verts=8)
                if k < 1:
                    rod("bond", p, (p[0], p[1] - 0.4, p[2]), 0.025, M["silver"], verts=8)


def ten_db_squeezing():
    """2.37: 10 dB squeezing: noise squeezed to a tenth."""
    ellipse_flat("vacuum", 0.9, 0.9, 0, 0, M["silver"], r=0.06, y=0.0)
    filled_ellipse("squeezed", 1.7, 0.18, (0, -0.1, 0), M["trace"])
    label("10 dB", 0.55, (0, -0.1, -1.35), M["gold"])


def megawatt_arms():
    """2.38: 1.5 MW arm power: a blazing beam between two test masses."""
    for x in (-1.8, 1.8):
        mirror((x, 0, 0), 0.8, 0.5, "x", cell=False)
    beam([(-1.55, 0, 0), (1.55, 0, 0)], 0.35, M["white_glow"])
    beam([(-1.55, 0, 0), (1.55, 0, 0)], 0.5, M["beam_blue"])


def two_micron_laser():
    """2.39: a 2 µm laser, its light of a longer wavelength."""
    laser_head((-1.6, 0, 0), 1.6, mat=M["cabinet"], h=0.7)
    wave_line("long wave", -0.8, 2.4, 0, 0.35, 2.0, M["beam_violet"], r=0.07, y=0.0)
    label("2 µm", 0.5, (0.8, -0.1, 0.9), M["gold"])


def cryogenic_silicon_test_masses():
    """2.40: cryogenic silicon test masses: a dark silicon mass, frosted."""
    test_mass((0, 0, 0), 0.9, 0.8, body=M["silicon"])
    snowflake((0, -0.5, 0), 0.6)


def amorphous_silicon_coatings():
    """2.41: amorphous silicon coatings: dark silicon layers between silica ones."""
    coating_stack([M["silicon"], M["silica"]] * 3 + [M["silicon"]])


def cryogenic_suspensions():
    """2.42: cryogenic suspensions: a cold mass hung on sapphire fibres, frosted."""
    test_mass((0, 0, 0), 0.75, 0.6, body=M["sapphire"])
    for sx in (-1, 1):
        rod("sapphire fibre", (sx * 0.7, 0, 0.3), (sx * 0.6, 0, 2.3), 0.05, M["sapphire"])
    box("cold stage", (2.0, 0.7, 0.35), (0, 0, 2.45), M["copper"], bevel=0.03)
    snowflake((0, -0.6, 1.3), 0.4)


def cryogenic_sapphire_test_masses():
    """2.43: cryogenic sapphire test masses: a sapphire mass in a frosted cold shield."""
    test_mass((0, 0, 0), 0.8, 0.8, body=M["sapphire"])
    ring("cold shield", 1.05, 0.9, 0.9, (0, 0.1, 0), M["frost"], rot=AXIS_Y, verts=64)
    snowflake((0, -0.6, 0), 0.5)


# ---------------------------------------------------------------------------
# Milestones
# ---------------------------------------------------------------------------

def milestone_initial_ligo():
    """M2.1: initial LIGO reaches its design."""
    medal()
    flat_line("arm", [(-0.8, 0.85), (-0.8, -0.65), (0.95, -0.65)], 0.1, M["silver"], y=-0.25)
    for x, z in ((-0.8, -0.65), (-0.8, 0.85), (0.95, -0.65)):
        cyl("station", 0.22, 0.2, (x, -0.3, z), M["blue_paint"], rot=AXIS_Y, verts=32)
    flat_line("tick", [(0.0, 0.3), (0.3, 0.0), (0.9, 0.7)], 0.09, M["trace"], y=-0.3)


def milestone_crab_limit():
    """M2.2: the Crab pulsar's spin-down limit beaten."""
    medal()
    neutron_star((0, -0.3, 0), 0.25)
    for a in range(10):
        ang = a * math.pi / 5
        flat_line("nebula", [(0.4 * math.cos(ang), 0.4 * math.sin(ang)), (0.9 * math.cos(ang + 0.3),
                  0.9 * math.sin(ang + 0.3))], 0.04, M["orbit"], y=-0.2)


def milestone_first_detection():
    """M2.3: GW150914, the first detection, and its chirp."""
    medal()
    flat_line("chirp", chirp_points(-1.15, 1.15, 0.6), 0.07, M["trace"], y=-0.25)


def milestone_gw170814():
    """M2.4: GW170814, heard by three detectors."""
    medal()
    pts = [(-0.8, -0.5), (0.8, -0.5), (0, 0.8)]
    for x, z in pts:
        cyl("detector", 0.25, 0.2, (x, -0.3, z), M["gold"], rot=AXIS_Y, verts=32)
    flat_line("links", pts + [pts[0]], 0.05, M["trace"], y=-0.25)


def milestone_gw170817():
    """M2.5: GW170817: two neutron stars merge and launch a jet of gamma rays."""
    medal()
    for sx in (-1, 1):
        sphere("neutron star", 0.28, (sx * 0.33, -0.35, 0), M["star_cool"])
    for s in (-1, 1):
        o = cone("jet", 0.0, 0.3, 1.0, (0, -0.35, s * 0.75), M["beam_violet"])
        if s < 0:
            o.rotation_euler = (math.pi, 0, 0)


def milestone_gw190425():
    """M2.6: the second neutron-star merger, heavier than the first."""
    medal()
    for sx in (-1, 1):
        sphere("neutron star", 0.38, (sx * 0.45, -0.4, 0), M["star_cool"])
    ellipse_flat("orbit", 0.8, 0.3, 0, 0, M["orbit"], r=0.03, y=-0.3)


def milestone_nsbh():
    """M2.7: a neutron star and a black hole."""
    medal()
    black_hole_ball((-0.4, -0.4, 0), 0.45)
    sphere("neutron star", 0.22, (0.65, -0.4, 0.1), M["star_cool"])


def milestone_mass_gap():
    """M2.8: a detection in a mass gap: a chart of masses with a gap, and one in it."""
    medal()
    heights = (0.2, 0.5, 0.8, 0.0, 0.0, 0.6, 0.9, 0.5)
    for i, h in enumerate(heights):
        x = -0.95 + i * 0.27
        if h:
            box("mass bar", (0.2, 0.08, h), (x, -0.25, -0.7 + h / 2), M["silver"], bevel=0.01)
    box("gap event", (0.2, 0.1, 0.35), (-0.95 + 3.5 * 0.27, -0.28, -0.7 + 0.175), M["gold"], bevel=0.01)


def milestone_gw250114():
    """M2.9: GW250114, loud enough to see the merged black hole ring down."""
    medal()
    black_hole_ball((0, -0.3, 0.35), 0.35)
    pts = [(-1.0 + 2.0 * i / 80, -0.55 + 0.35 * math.exp(-3 * i / 80) * math.sin(i * 0.5)) for i in range(81)]
    flat_line("ring-down", pts, 0.05, M["trace"], y=-0.25)


def milestone_aplus():
    """M2.10: A+ reaches its design."""
    medal()
    label("A+", 1.0, (0, -0.2, -0.05), M["gold"], extrude=0.12)


def milestone_asharp():
    """M2.11: A♯."""
    medal()
    label("A#", 1.0, (0, -0.2, -0.05), M["gold"], extrude=0.12)


def milestone_voyager():
    """M2.12: LIGO Voyager: a cold silicon mass."""
    medal()
    cyl("silicon mass", 0.85, 0.3, (0, -0.3, 0), M["silicon"], rot=AXIS_Y, verts=64)
    snowflake((0, -0.5, 0), 0.65)


ICONS = {
    "gw-kilometre-beam-tube": (kilometre_beam_tube, "technology", (0.6, -1, 0.6)),
    "gw-initial-ligo": (initial_ligo, "technology", SITE),
    "gw-matched-filtering": (matched_filtering, "technology", FRONT),
    "gw-numerical-relativity": (numerical_relativity, "technology", (0.3, -1, 0.8)),
    "gw-gamma-ray-burst-monitor": (gamma_ray_burst_monitor, "technology", (0.4, -1, 0.5)),
    "gw-detector-network": (detector_network, "technology", (0.0, -1, 0.5)),
    "gw-photon-calibrators": (photon_calibrators, "technology", (0.3, -1, 0.4)),
    "gw-low-hydrogen-steel": (low_hydrogen_steel, "technology", (0.5, -1, 0.5)),
    "gw-cryopumps": (cryopumps, "technology", (0.4, -1, 0.5)),
    "gw-titanium-sublimation-pumps": (titanium_sublimation_pumps, "technology", (0.3, -1, 0.6)),
    "gw-gate-valves": (gate_valves, "technology", (0.6, -1, 0.5)),
    "gw-superattenuator": (superattenuator, "technology", (0.4, -1, 0.3)),
    "gw-active-seismic-isolation": (active_seismic_isolation, "technology", (0.3, -1, 0.5)),
    "gw-monolithic-suspensions": (monolithic_suspensions, "technology", GLASS),
    "gw-quadruple-suspensions": (quadruple_suspensions, "technology", (0.35, -1, 0.3)),
    "gw-newtonian-noise": (newtonian_noise, "technology", (0.3, -1, 0.6)),
    "gw-heavy-fused-silica": (heavy_fused_silica, "technology", (0.4, -1, 0.6)),
    "gw-coating-thermal-noise": (coating_thermal_noise, "technology", GLASS),
    "gw-doped-tantala-coatings": (doped_tantala_coatings, "technology", (1.0, -0.8, 0.45)),
    "gw-thermal-compensation": (thermal_compensation, "technology", GLASS),
    "gw-parametric-instability-dampers": (parametric_instability_dampers, "technology", GLASS),
    "gw-point-absorbers": (point_absorbers, "technology", GLASS),
    "gw-scattered-light-baffles": (scattered_light_baffles, "technology", (0.5, -1, 0.4)),
    "gw-prestabilised-laser": (prestabilised_laser, "technology", (0.4, -1, 0.8)),
    "gw-output-mode-cleaner": (output_mode_cleaner, "technology", (0.4, -1, 1.0)),
    "gw-resonant-sideband-extraction": (resonant_sideband_extraction, "technology", FRONT),
    "gw-squeezed-light-injection": (squeezed_light_injection, "technology", (0.4, -1, 0.5)),
    "gw-frequency-dependent-squeezing": (frequency_dependent_squeezing, "technology", (0.3, -1, 0.4)),
    "gw-initial-ligo-science-runs": (initial_ligo_science_runs, "technology", FRONT),
    "gw-advanced-ligo": (advanced_ligo, "technology", SITE),
    "gw-advanced-virgo": (advanced_virgo, "technology", SITE),
    "gw-low-loss-coatings": (low_loss_coatings, "technology", (0.2, -1, 0.5)),
    "gw-balanced-homodyne-readout": (balanced_homodyne_readout, "technology", (0.4, -1, 1.0)),
    "gw-newtonian-noise-subtraction": (newtonian_noise_subtraction, "technology", (0.5, -1, 0.8)),
    "gw-heavy-test-masses": (heavy_test_masses, "technology", GLASS),
    "gw-heavier-suspensions": (heavier_suspensions, "technology", (0.3, -1, 0.3)),
    "gw-crystalline-coatings": (crystalline_coatings, "technology", (0.6, -1, 0.5)),
    "gw-10db-squeezing": (ten_db_squeezing, "technology", FRONT),
    "gw-megawatt-arms": (megawatt_arms, "technology", (0.4, -1, 0.4)),
    "gw-2-micron-laser": (two_micron_laser, "technology", (0.25, -1, 0.4)),
    "gw-cryogenic-silicon-test-masses": (cryogenic_silicon_test_masses, "technology", GLASS),
    "gw-amorphous-silicon-coatings": (amorphous_silicon_coatings, "technology", (1.0, -0.8, 0.45)),
    "gw-cryogenic-suspensions": (cryogenic_suspensions, "technology", GLASS),
    "gw-cryogenic-sapphire-test-masses": (cryogenic_sapphire_test_masses, "technology", GLASS),
    "gw-milestone-initial-ligo": (milestone_initial_ligo, "technology", FRONT),
    "gw-milestone-crab-limit": (milestone_crab_limit, "technology", FRONT),
    "gw-milestone-first-detection": (milestone_first_detection, "technology", FRONT),
    "gw-milestone-gw170814": (milestone_gw170814, "technology", FRONT),
    "gw-milestone-gw170817": (milestone_gw170817, "technology", FRONT),
    "gw-milestone-gw190425": (milestone_gw190425, "technology", FRONT),
    "gw-milestone-nsbh": (milestone_nsbh, "technology", FRONT),
    "gw-milestone-mass-gap": (milestone_mass_gap, "technology", FRONT),
    "gw-milestone-gw250114": (milestone_gw250114, "technology", FRONT),
    "gw-milestone-aplus": (milestone_aplus, "technology", FRONT),
    "gw-milestone-asharp": (milestone_asharp, "technology", FRONT),
    "gw-milestone-voyager": (milestone_voyager, "technology", FRONT),
}
