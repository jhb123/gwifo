"""
Icons for the technologies of era 1, the prototypes (techtree.md, 1.1 to 1.30 and the
milestones M1.1 and M1.2). Each function builds one small scene; ICONS at the end names
the technology each draws, its kind, and the direction the camera looks from.
"""

import math
import random

from kit import (AXIS_X, AXIS_Y, H, M, Vector, beam, book, box, chamber, coil, cone, cyl, ellipse_flat,
                 flat_line, frost, label, laser_head, line, medal, michelson, mirror, neutron_star, noise_curve,
                 noisy_line, pendulum, plot, ring, rod, sheet, sphere, star, table, torus, tube, wave_line)

TOP = (0.45, -1, 0.95)     # a view down on a breadboard
FRONT = (0.12, -1, 0.3)    # a view of something standing in the xz plane
THREE_Q = (0.55, -1, 0.75)


def interferometric_detection():
    """1.1: a Michelson interferometer, the laser split between two arms."""
    michelson()


def interferometry():
    """1.2: the Weiss report, its L-shaped detector sketched in red."""
    sheet("report", 2.2, 2.9, (0, 0, 0), rot=(0, 0, math.radians(-6)), lines=10)
    sheet("report under", 2.2, 2.9, (0.15, 0.12, -0.012), rot=(0, 0, math.radians(4)), typed=False)
    line("sketch", [(-0.5, 0.9, 0.03), (-0.5, -0.5, 0.03), (0.9, -0.5, 0.03)], 0.06, M["red"])
    for x, y in ((-0.5, -0.5), (-0.5, 0.9), (0.9, -0.5)):
        cyl("sketch mirror", 0.14, 0.03, (x, y, 0.03), M["red"], verts=24)
    cyl("pencil", 0.06, 2.0, (1.0, 0.2, 0.08), M["orange_paint"], rot=(0, math.pi / 2, math.radians(60)), verts=6)


def hughes_interferometer():
    """1.3: Forward's interferometer at Hughes, its mirrors on a granite slab, writing to
    a chart recorder."""
    box("slab", (5.0, 4.0, 0.5), (0.1, 0.5, -0.25), M["concrete"], bevel=0.04)
    michelson(arm=2.0, base=False, laser_mat=M["orange_paint"])
    for x, y in ((-2.0, 2.1), (2.2, 2.1), (-2.0, -1.1), (2.2, -1.1)):
        box("isolation foot", (0.5, 0.5, 0.5), (x, y, -0.75), M["rubber"], bevel=0.04)
    box("chart recorder", (1.1, 0.8, 0.7), (1.6, -1.0, 0.35), M["cabinet"], bevel=0.04)
    box("chart", (0.9, 0.02, 0.4), (1.6, -1.41, 0.4), M["paper"], bevel=0)
    noisy_line("chart trace", 1.2, 2.0, 0.4, 0.1, M["red"], r=0.02, y=-1.43, n=16, seed=5)


def binary_pulsar():
    """1.4: a pulsar sweeping its beams as it orbits its companion."""
    ellipse_flat("orbit", 1.4, 0.55, 0, 0, M["orbit"], r=0.035, y=0.0)
    neutron_star((1.4, -0.0, 0), 0.25)
    star((-0.9, 0.1, 0.1), 0.45, M["star_hot"])


def orbital_decay():
    """1.5: the orbit spiralling in as the binary gives up energy to gravitational waves."""
    pts = []
    for i in range(300):
        t = i / 300 * 5 * 2 * math.pi
        r = 1.9 * math.exp(-t / 14)
        pts.append((r * math.cos(t), r * 0.55 * math.sin(t)))
    flat_line("decaying orbit", pts, 0.04, M["orbit"], y=0.0)
    neutron_star((1.9, -0.05, 0), 0.2, beams=False)
    star((0, 0.1, 0), 0.3, M["star_hot"])
    # A ripple going out.
    for k, rr in enumerate((1.0, 1.5, 2.0)):
        ellipse_flat("ripple", rr * 1.35, rr * 1.0, 0, 0, M["grid_dim"], r=0.02, y=0.3)


def thermal_noise_theory():
    """1.6: a hanging test mass and the jitter that heat gives it."""
    c = pendulum((0, 0, 0), 0.55, 1.5)
    noisy_line("thermal jitter", -1.1, 1.1, -0.95, 0.12, M["heat"], r=0.04, y=-0.5, n=60)


def quantum_noise():
    """1.7: photons arriving at a mirror unevenly: shot noise."""
    mirror((1.6, 0, 0), 0.7, 0.3, "x", mount=None)
    rnd = random.Random(4)
    x = -2.0
    while x < 1.2:
        sphere("photon", 0.12, (x, 0, rnd.uniform(-0.25, 0.25)), M["beam"], segments=16)
        x += rnd.uniform(0.18, 0.7)
    beam([(-2.2, 0, 0), (1.4, 0, 0)], 0.025)


def blue_book():
    """1.8: the Blue Book, the report that set the prototypes' noise budgets."""
    top = book((0, 0, 0), 1.8, 2.4, 0.4, rot=math.radians(-12))
    sheet("loose page", 1.6, 2.1, (0.9, -0.6, -0.01), rot=(0, 0, math.radians(18)), lines=9)
    box("title plate", (0.9, 0.35, 0.01), (0, 0, top + 0.005), M["silver"], bevel=0, rot=(0, 0, math.radians(-12)))


def observatory_proposals():
    """1.9: the observatory proposals' plans, a blueprint of an L-shaped site."""
    box("blueprint", (2.6, 2.0, 0.01), (0, -0.2, 0), M["blue_paint"], bevel=0)
    line("plan", [(-0.9, 0.55, 0.012), (-0.9, -0.85, 0.012), (0.95, -0.85, 0.012)], 0.05, M["white_glow"])
    for x, y in ((-0.9, -0.85), (-0.9, 0.55), (0.95, -0.85)):
        ring("plan station", 0.16, 0.11, 0.01, (x, y, 0.015), M["white_glow"], verts=32)
    cyl("rolled blueprint", 0.25, 2.6, (0, 1.0, 0.25), M["blue_paint"], rot=AXIS_X, verts=48)
    ring("roll end", 0.25, 0.12, 0.02, (1.3, 1.0, 0.25), M["white"], rot=AXIS_X, verts=48)


def argon_laser():
    """1.10: an argon-ion laser, its long tube giving a blue-green beam."""
    box("laser housing", (3.2, 0.7, 0.6), (0, 0, 0.3), M["white"], bevel=0.05)
    box("housing window", (2.4, 0.02, 0.25), (-0.1, -0.36, 0.4), M["beam_blue"], bevel=0)
    for i in range(10):
        box("cooling fin", (0.06, 0.74, 0.1), (-1.2 + i * 0.26, 0, 0.62), M["steel_dark"], bevel=0)
    cyl("output", 0.12, 0.2, (1.7, 0, 0.35), M["steel_dark"], rot=AXIS_X, verts=24)
    beam([(1.8, 0, 0.35), (3.6, 0, 0.35)], 0.07, M["beam_blue"])


def fringe_lock():
    """1.11: the interference fringes that the lock holds still."""
    box("screen", (2.6, 0.1, 2.6), (0, 0.06, 0), M["screen"], bevel=0.03)
    for i in range(6):
        r = 0.2 + i * 0.2
        ring("fringe", r, r - 0.08, 0.02, (0, -0.01, 0), M["beam"] if i % 2 == 0 else M["trace_dim"], rot=AXIS_Y,
             verts=64)
    # A padlock in the corner.
    box("lock body", (0.7, 0.3, 0.55), (0.95, -0.2, -0.95), M["gold"], bevel=0.05)
    torus("lock shackle", 0.24, 0.06, (0.95, -0.2, -0.6), M["silver"], rot=AXIS_Y)


def delay_lines():
    """1.12: Herriott delay lines: two mirrors and a beam that bounces between them many
    times, its spots in a ring."""
    for x in (-1.5, 1.5):
        mirror((x, 0, 0), 0.75, 0.25, "x")
    pts = []
    n = 14
    for i in range(n + 1):
        a = i * 2 * math.pi * 5 / n
        x = -1.38 if i % 2 == 0 else 1.38
        pts.append((x, 0.5 * math.cos(a), 0.5 * math.sin(a)))
    beam(pts, 0.025)
    for p in pts:
        sphere("beam spot", 0.05, p, M["beam"], segments=12)


def fabry_perot_cavities():
    """1.13: a Fabry-Perot cavity: two mirrors and the light stored between them."""
    for x in (-1.6, 1.6):
        mirror((x, 0, 0), 0.7, 0.3, "x", mount=-1.1)
    beam([(-1.45, 0, 0), (1.45, 0, 0)], 0.16)
    for z in (-0.25, 0.25):
        beam([(-1.45, 0, z * 0.6), (1.45, 0, -z * 0.6)], 0.02)
    beam([(-3.0, 0, 0), (-1.75, 0, 0)], 0.05)
    box("base", (4.4, 1.0, 0.12), (-0.4, 0, -1.16), M["panel"], bevel=0.02)


def pound_drever_hall():
    """1.14: Pound-Drever-Hall locking: the error signal that steers the laser onto the
    cavity's resonance."""
    pts = []
    for i in range(121):
        x = (i - 60) / 60 * 3
        y = -x / (1 + x * x) + 0.2 * (-(x - 2.2) / (1 + (x - 2.2) ** 2 * 4) - (x + 2.2) / (1 + (x + 2.2) ** 2 * 4))
        pts.append(((i / 120), 0.5 + y * 0.8))
    plot(pts, M["trace"], extra=[([(0.5, 0.05), (0.5, 0.95)], M["beam"])])


def mode_cleaner():
    """1.15: the mode cleaner, a triangle of mirrors that passes only a clean beam."""
    table(3.4, 2.8, holes=False)
    pts = [(-1.1, -0.8), (1.1, -0.8), (0, 1.0)]
    z = 0.5
    for (x, y), ang in zip(pts, (math.radians(30), math.radians(150), math.radians(-90))):
        mirror((x, y, z), 0.22, 0.12, ang, mount=0)
    beam([(p[0], p[1], z) for p in pts + [pts[0]]], 0.045)
    beam([(-2.0, -0.8, z), (-1.1, -0.8, z)], 0.03)
    beam([(1.1, -0.8, z), (2.0, -0.8, z)], 0.06, M["white_glow"])


def power_recycling():
    """1.16: power recycling: a mirror that sends the light back into the interferometer,
    so that the light between it and the beamsplitter builds up."""
    michelson(prm=True, hl="prm", base=False)


def nd_yag_laser():
    """1.17: the Nd:YAG ring laser: a crystal with the beam running round inside it."""
    o = box("crystal", (1.6, 1.0, 0.6), (0, 0, 0.3), M["nd_yag"], bevel=0.04)
    pts = [(-0.6, -0.3, 0.3), (0.6, -0.3, 0.45), (0.5, 0.3, 0.3), (-0.55, 0.25, 0.15), (-0.6, -0.3, 0.3)]
    beam(pts, 0.04)
    beam([(0.8, -0.3, 0.3), (2.4, -0.3, 0.3)], 0.06)
    box("magnet", (1.8, 1.2, 0.2), (0, 0, -0.1), M["magnet"], bevel=0.02)
    box("pump diode", (0.5, 0.5, 0.4), (-1.4, 0, 0.3), M["cabinet"], bevel=0.03)
    beam([(-1.15, 0, 0.3), (-0.8, 0, 0.3)], 0.03, M["beam_violet"])


def schnupp_asymmetry():
    """1.18: the Schnupp asymmetry: arms of slightly different lengths, so that the
    control sidebands leak to the dark port. A gold rule marks the difference."""
    michelson(unequal=1.1, base=False)
    box("rule", (0.25, 2.4, 0.06), (0.55, 1.2, 0.03), M["gold"], bevel=0.01)
    box("rule", (2.4, 0.25, 0.06), (1.2, -0.55, 0.03), M["gold"], bevel=0.01)
    box("difference", (0.35, 1.1, 0.1), (0.55, 1.85, 0.05), M["red"], bevel=0.01)


def signal_recycling():
    """1.19: signal recycling: a mirror at the dark port that sends the signal, in
    violet, back into the interferometer."""
    michelson(srm=True, hl="srm", base=False)


def mizuno_limit():
    """1.20: the Mizuno limit: a noise curve pressed down onto the floor that the
    stored light sets."""
    pts = noise_curve(0.3)
    floor = [(x / 20, 0.27) for x in range(21)]
    plot(pts, M["trace"], extra=[(floor, M["beam"])])


def squeezed_light():
    """1.21: squeezed light: a crystal turns green light into red light whose noise is
    squeezed from a circle to an ellipse."""
    box("crystal", (1.2, 0.8, 0.8), (0, 0, 0), M["nd_yag"], bevel=0.04)
    beam([(-2.0, 0, 0), (-0.6, 0, 0)], 0.1, M["beam_green"])
    beam([(0.6, 0, 0), (2.0, 0, 0)], 0.1)
    ellipse_flat("vacuum noise", 0.6, 0.6, -1.3, 1.3, M["silver"], r=0.07, y=0.0)
    ellipse_flat("squeezed noise", 1.0, 0.25, 1.2, 1.3, M["trace"], r=0.08, y=0.0)


def pendulum_suspension():
    """1.22: a test mass hung as a pendulum, which filters out the ground's motion above
    its resonance."""
    pendulum((0, 0, 0), 0.6, 2.0)


def seismic_isolation():
    """1.23: a passive isolation stack: steel plates on rubber springs."""
    z = 0
    for i in range(4):
        for a in range(3):
            ang = 2 * math.pi * a / 3
            cyl("rubber spring", 0.16, 0.25, (0.7 * math.cos(ang), 0.7 * math.sin(ang), z + 0.125), M["rubber"],
                verts=24)
        z += 0.25
        cyl("steel plate", 1.1 - i * 0.08, 0.3, (0, 0, z + 0.15), M["steel"], verts=64)
        z += 0.3
    mirror((0, 0, z + 0.55), 0.5, 0.4, "y")


def ion_pumps():
    """1.24: a sputter ion pump: magnets round cells of titanium, on its flange."""
    box("pump body", (1.6, 1.0, 1.2), (0, 0, 0.6), M["steel"], bevel=0.04)
    for sx in (-1, 1):
        box("magnet", (1.4, 0.18, 1.0), (0, sx * 0.6, 0.6), M["magnet"], bevel=0.03)
    cyl("pump neck", 0.3, 0.6, (0, 0, 1.5), M["steel"], verts=32)
    ring("pump flange", 0.5, 0.25, 0.1, (0, 0, 1.8), M["steel_dark"], verts=48)
    box("controller cable", (0.12, 0.6, 0.12), (0.7, -0.6, 0.3), M["cable"], bevel=0)


def ultra_high_vacuum():
    """1.25: bakeout: a beam tube wrapped in heating tape, glowing hot."""
    tube((-2.0, 0, 0), (2.0, 0, 0), 0.5, rings=0)
    pts = []
    for i in range(400):
        t = i / 400
        a = t * 2 * math.pi * 9
        pts.append((-1.6 + 3.2 * t, 0.53 * math.cos(a), 0.53 * math.sin(a)))
    line("heating tape", pts, 0.05, M["heat"])
    for x in (-2.0, 2.0):
        ring("flange", 0.65, 0.45, 0.12, (x, 0, 0), M["steel_dark"], rot=AXIS_X)


def local_damping():
    """1.26: local damping: coils and magnets that hold a hanging mass still."""
    c = pendulum((0, 0, 0), 0.5, 1.6)
    for a in (math.radians(30), math.radians(150), math.radians(210), math.radians(330)):
        x, z = 0.78 * math.cos(a), 0.78 * math.sin(a)
        rod("coil", (x * 0.85, -0.1, z * 0.85), (x * 1.2, -0.1, z * 1.2), 0.13, M["copper"])
        rod("coil mount", (x * 1.2, -0.1, z * 1.2), (x * 1.2, 0.3, z * 1.2), 0.05, M["steel_dark"])


def fused_silica():
    """1.27: a fused silica test mass."""
    mirror((0, 0, 0), 1.0, 0.8, "y", mount=None, cell=False)
    for sx in (-1, 1):
        box("silica ear", (0.12, 0.3, 0.25), (sx * 1.02, 0, 0.2), M["silica"], bevel=0.02)


def low_loss_mirrors():
    """1.28: low-loss dielectric mirrors: a coating of many alternating layers, drawn
    pulled apart."""
    mirror((0, 0.4, 0), 0.9, 0.5, "y", mount=None, cell=False)
    for i in range(7):
        mat = M["coating"] if i % 2 == 0 else M["silica"]
        cyl("coating layer", 0.85, 0.05, (0.15 * i, -0.2 - 0.18 * i, 0.08 * i), mat, rot=AXIS_Y, verts=64, bevel=0)


def quantum_nondemolition():
    """1.29: quantum nondemolition: measuring a test mass's momentum without disturbing
    it, so that the light's kicks never reach the reading."""
    mirror((1.2, 0, 0), 0.6, 0.3, "x")
    rnd = random.Random(9)
    for i in range(6):
        x = -1.6 + i * 0.42
        sphere("photon", 0.09, (x, 0, 0.18), M["beam"], segments=12)
        sphere("photon back", 0.09, (x + 0.2, 0, -0.18), M["beam_violet"], segments=12)
    beam([(-1.8, 0, 0.18), (1.0, 0, 0.0), (-1.8, 0, -0.18)], 0.02)
    # A meter that reads the mass.
    box("meter", (1.2, 0.3, 0.9), (-0.6, 0.3, 1.2), M["cabinet"], bevel=0.04)
    box("meter face", (0.95, 0.02, 0.6), (-0.6, 0.14, 1.25), M["meter"], bevel=0)
    rod("needle", (-0.6, 0.12, 1.0), (-0.35, 0.12, 1.45), 0.025, M["panel"])


def two_photon_formalism():
    """1.30: the two-photon formalism: a carrier and its upper and lower sidebands, which
    the formalism treats together."""
    pts = []
    for i in range(201):
        x = i / 200
        y = 0.08 + 0.85 * math.exp(-((x - 0.5) / 0.015) ** 2) + 0.4 * math.exp(-((x - 0.25) / 0.015) ** 2) \
            + 0.4 * math.exp(-((x - 0.75) / 0.015) ** 2)
        pts.append((x, y))
    arc = [(0.25 + 0.5 * i / 30, 0.55 + 0.25 * math.sin(math.pi * i / 30)) for i in range(31)]
    plot(pts, M["trace"], extra=[(arc, M["beam_violet"])])


def milestone_prototype_lock():
    """M1.1: the 40 metre prototype locks."""
    medal()
    line("arm", [(-0.8, -0.25, 0.8), (-0.8, -0.25, -0.6), (0.9, -0.25, -0.6)], 0.1, M["silver"])
    for x, z in ((-0.8, -0.6), (-0.8, 0.8), (0.9, -0.6)):
        cyl("station", 0.22, 0.2, (x, -0.3, z), M["gold"], rot=AXIS_Y, verts=32)
    torus("lock", 0.2, 0.05, (0.55, -0.3, 0.55), M["gold"], rot=AXIS_Y)
    box("lock body", (0.5, 0.15, 0.4), (0.55, -0.3, 0.3), M["gold"], bevel=0.04)


def milestone_strain_record():
    """M1.2: the prototype's first strain record, a trace on a strip of chart."""
    medal()
    box("chart strip", (2.3, 0.05, 1.2), (0, -0.2, 0), M["paper"], bevel=0)
    noisy_line("strain trace", -1.05, 1.05, 0.0, 0.25, M["red"], r=0.035, y=-0.26, n=50, seed=12)


ICONS = {
    "gw-interferometric-detection": (interferometric_detection, "technology", TOP),
    "gw-interferometry": (interferometry, "technology", (0.2, -1, 1.4)),
    "gw-hughes-interferometer": (hughes_interferometer, "technology", TOP),
    "gw-binary-pulsar": (binary_pulsar, "technology", FRONT),
    "gw-orbital-decay": (orbital_decay, "technology", FRONT),
    "gw-thermal-noise-theory": (thermal_noise_theory, "technology", FRONT),
    "gw-quantum-noise": (quantum_noise, "technology", (0.3, -1, 0.4)),
    "gw-blue-book": (blue_book, "technology", (0.3, -1, 1.2)),
    "gw-observatory-proposals": (observatory_proposals, "technology", (0.2, -1, 1.2)),
    "gw-argon-laser": (argon_laser, "technology", THREE_Q),
    "gw-fringe-lock": (fringe_lock, "technology", FRONT),
    "gw-delay-lines": (delay_lines, "technology", (0.6, -1, 0.5)),
    "gw-fabry-perot-cavities": (fabry_perot_cavities, "technology", (0.4, -1, 0.45)),
    "gw-pound-drever-hall": (pound_drever_hall, "technology", FRONT),
    "gw-mode-cleaner": (mode_cleaner, "technology", TOP),
    "gw-power-recycling": (power_recycling, "technology", TOP),
    "gw-nd-yag-laser": (nd_yag_laser, "technology", THREE_Q),
    "gw-schnupp-asymmetry": (schnupp_asymmetry, "technology", TOP),
    "gw-signal-recycling": (signal_recycling, "technology", TOP),
    "gw-mizuno-limit": (mizuno_limit, "technology", FRONT),
    "gw-squeezed-light": (squeezed_light, "technology", (0.3, -1, 0.5)),
    "gw-pendulum-suspension": (pendulum_suspension, "technology", (0.35, -1, 0.35)),
    "gw-seismic-isolation": (seismic_isolation, "technology", (0.4, -1, 0.6)),
    "gw-ion-pumps": (ion_pumps, "technology", THREE_Q),
    "gw-ultra-high-vacuum": (ultra_high_vacuum, "technology", (0.35, -1, 0.5)),
    "gw-local-damping": (local_damping, "technology", (0.45, -1, 0.35)),
    "gw-fused-silica": (fused_silica, "technology", (0.35, -1, 0.4)),
    "gw-low-loss-mirrors": (low_loss_mirrors, "technology", (0.6, -1, 0.4)),
    "gw-quantum-nondemolition": (quantum_nondemolition, "technology", (0.3, -1, 0.4)),
    "gw-two-photon-formalism": (two_photon_formalism, "technology", FRONT),
    "gw-milestone-prototype-lock": (milestone_prototype_lock, "technology", FRONT),
    "gw-milestone-strain-record": (milestone_strain_record, "technology", FRONT),
}
