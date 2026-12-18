# Project plan: Gravitational Wave Interferometer for Factorio

This plan proposes turning the gwifo proof of concept (PoC) into a full mod in which players assemble a gravitational-wave observatory part by part, from Weiss's 1972 bench design to a kilometre-scale detector network.
Each research tier makes the detector more sensitive and pays back into the factory.

Factorio players enjoy building large systems whose performance depends on getting many separate parts right, and a gravitational-wave detector is a system of that kind.
Weiss's 1972 report lays it out as a Michelson interferometer in vacuum, with its mirrors on seismic suspensions, and then lists nine noise sources that limit it.
However, no existing mod lets a player build one, and a single "observatory" building would throw away the part of the design that makes it interesting, which is that each noise source needs its own hardware to beat.
The PoC in this repository shows that the idea works in game.
It has 6 placeable parts, 4 internal components, a five-term noise budget, and 8 technologies, and it passes a headless test.
Its parts are still coarse, though, because one chest stands for a whole vacuum chamber and one pump type covers every pressure regime, so the player makes few real decisions.
This plan breaks the detector into the subsystems that the paper and later detectors actually needed, ties each subsystem to the noise term it reduces, and builds a tech tree and reward scheme around that link.

## Source material

The reference is Rainer Weiss, "Electromagnetically Coupled Broadband Gravitational Antenna", MIT RLE Quarterly Progress Report No. 105, 15 April 1972, LIGO-P720002.
The typeset version and the original scan are in `docs/paper/`.

The paper gives the mod its structure.
Section 4 gives the layout, and section 5 gives the problems the player solves.

| Paper | Content | Game mechanic |
| --- | --- | --- |
| 4 | Free masses, Michelson interferometer in vacuum, horizontal seismometer suspensions, delay lines with many passes, Pockels-cell phase modulation, servo held on a fixed fringe | The parts list and the lock condition |
| 5.1 | Shot noise, `dx^2 ~ hc lambda / (8 pi^2 epsilon P b^2 e^{-b(1-R)})`, optimum at `b = 2/(1-R)`. Example 0.5 W at 5000 Angstrom, R = 99.5%, gives 1e-33 cm^2/Hz | Laser power, photodetector efficiency, delay-line passes, mirror reflectivity |
| 5.2 | Laser frequency noise couples through unequal arm lengths | Arm length matching, frequency stabilisation |
| 5.3 | Thermal noise of masses and suspensions, `4kT / (omega_0^3 m Q)`. Quartz Q 1e6, aluminium 1e5 | Test-mass material, mass, and suspension Q |
| 5.4 | Radiation-pressure noise, 1e-6 of thermal at the sample parameters | Becomes relevant only at high laser power |
| 5.5 | Seismic noise, isolation `(f_0/f)^4` per stage, stages multiply, and periods over 20 s are difficult to build | Seismic isolation platforms, stages in series, site choice |
| 5.6 | Thermal-gradient noise through residual gas at 1e-8 mm Hg | Vacuum system |
| 5.7 | Cosmic-ray muons, 1 kick a second at sea level, 3e-2 at 20 m depth, 1e-4 at 200 m | Underground siting, glitches |
| 5.8 | Gravity-gradient noise from ground density changes | Distance from heavy machinery, trains, and explosions |
| 5.9 | Electric and magnetic field noise, geomagnetic storms | Shielding, storm events |
| 6 | 1 m arms see Weber-type events at SNR 100, 1 km arms find the Crab pulsar in 1 day | Milestones and the continuous-wave search |

## What the PoC does

The PoC is the starting point for every phase below.

- **Parts.** `gw-beam-tube`, `gw-vacuum-pump`, `gw-laser`, `gw-vertex-chamber`, `gw-end-station`, and `gw-data-recorder` are placeable. `gw-seismic-isolation-stack`, `gw-beam-splitter`, `gw-test-mass`, and `gw-photodetector` go inside the chambers.
- **Arm detection.** Once a second, `control.lua` walks outward from each vertex chamber, counts beam tubes, and looks for an end station on the axis. It requires two perpendicular arms of at least 8 tubes.
- **Vacuum.** Each arm starts at 760 Torr and pumps down with a fast roughing regime above 1e-2 Torr. The equilibrium pressure is outgassing divided by pumping speed. The interferometer can lock once both arms are below 1e-6 Torr, and an arm vents if a tube is removed.
- **Noise budget.** There are terms for shot noise, frequency noise, thermal noise, seismic noise, and residual gas, added in quadrature and divided by the mean arm length.
- **Detections.** Arrivals are Poisson with a rate proportional to `(1/h)^3`. SNR follows `P(>x) ~ x^-3`, as it does for sources spread uniformly in space. Each detection writes `gw-strain-data` into the recorder.
- **Research.** There are 8 technologies, each with a detector upgrade and a factory reward. The last one enables a Crab pulsar search that integrates while the detector is locked.
- **Tooling.** `/gw-demo`, `/gw-kit`, a status panel on the vertex chamber, a `justfile`, and a headless test.

## Phase 1: Separate parts

Phase 1 gives every subsystem its own buildings, so that each noise term has hardware the player places and supplies.

### Beam tube

The single `gw-beam-tube` becomes a family of parts.

- **Straight tube**, as now.
- **Expansion bellows.** One is required every N tubes, or the arm takes damage when it heats up.
- **Gate valve.** Splits an arm into sections, so that a broken tube vents only its own section. The circuit network can open and close it.
- **Baffles.** Reduce scattered light, which becomes a new noise term at high laser power.
- **Tube supports.** Arms longer than one chunk need supports, and a missing support makes the arm sag and lose alignment.

### Vacuum system

Vacuum becomes a sequence of stages, each of which works only in its own pressure range.

- **Roughing pump.** Works from 760 Torr down to 1e-2 Torr.
- **Turbomolecular pump.** Works below 1e-2 Torr and needs a roughing pump behind it.
- **Ion pump.** Holds ultrahigh vacuum with low power use but cannot start from high pressure.
- **Bakeout heater.** Uses power for a fixed time and lowers outgassing permanently for that section.
- **Vacuum gauge.** Sends the section's pressure to the circuit network.
- **Leaks.** Biter damage, nearby explosions, and age cause leaks that a player finds with a gauge and repairs.

The script stores the pressure of each gate-valve section instead of each arm.

### Laser and readout

The `gw-laser` splits into parts that each set one term of the noise budget.

- **Laser head**, with output power set by tier: a 0.5 W argon-ion laser, then a 10 W YAG laser, then a 200 W laser.
- **Laser power supply and cooling**, which consumes water.
- **Frequency stabilisation cavity**, which reduces the section 5.2 term.
- **Pockels-cell phase modulator** and **photodetector**, which set the readout efficiency `epsilon` from section 5.1.
- **Servo rack**, which holds the fringe. It emits a circuit signal while locked.

### Optics and test masses

- **Test mass** in aluminium (Q 1e5), then fused silica (Q 1e6), as in section 5.3. Heavier masses reduce thermal noise and cost more.
- **Delay-line mirror set**, with reflectivity R as a quality tier. The optimum passes `b = 2/(1-R)` comes from the paper.
- **Beam splitter.**

Optics have a cleanliness value that falls when the player installs them outside a cleanroom.
Dirty optics absorb power, which drives the section 5.6 thermal-gradient term.

### Seismic isolation platforms

A placed 5 by 5 `gw-isolation-platform` replaces the item inside the chamber, and the chamber goes on top of it.
Each platform tier sets the suspension's resonant frequency `f_0` and its quality factor `Q`.
Platforms stack in series up to the researched limit, and each extra stage adds a cross-coupling penalty, which is the trade-off the paper describes.

### Environment

The environment couples the factory to the detector, and this is what makes the mod feel like Factorio.

- **Ground vibration.** Trains, mining drills, pumpjacks, and explosions within a radius add to the seismic term in proportion to their activity and distance. The player has to keep heavy industry away from the arms.
- **Gravity gradients.** Large moving masses near an end station, such as trains, add a term from section 5.8.
- **Cosmic-ray muons.** Glitches that cost strain data unless the test masses are shielded or below ground. In Space Age, this can depend on the planet.
- **Geomagnetic storms.** Random events that ruin data unless the chambers have magnetic shields.

## Phase 2: Simulation

Phase 2 replaces the arbitrary noise units with the paper's formulas.

1. Compute each term as a displacement spectral density in cm^2/Hz at a set of frequencies from 10 Hz to 10 kHz, using the paper's equations and the parameters of the installed parts.
2. Show the noise curve in the status panel as a log-log plot, with one line for each term and the total.
3. Set each source type to its own frequency band. Compact binaries sweep upwards through 30 to 1000 Hz, bursts are near 1 kHz, and the Crab pulsar is at 60.4 Hz.
4. Compute the detection range for each source type from the noise curve, and the rate from the range cubed.
5. Make arm length in tiles map to physical length through a fixed scale, so that the game's numbers can be checked against the paper. With 1 tile = 10 m, a 100-tile arm is 1 km, which matches the paper's pulsar example.

The game stays playable if the formulas give extreme values, because the rate is capped and the noise terms are clamped.

## Phase 3: Tech tree and rewards

The tech tree follows the history of the field, so each tier has a real detector behind it.

| Tier | Historical detector | New parts and effects | Example reward |
| --- | --- | --- | --- |
| 1 | Weiss 1972 MIT prototype, 1.5 m arms | Everything in phase 1 at its lowest tier | Strain data unlocked |
| 2 | Early prototypes, such as the 30 m Garching interferometer | Delay lines, roughing pumps, turbo pumps, and 2-stage isolation | Lab speed |
| 3 | Caltech 40 m prototype | Fabry-Perot arm cavities, which replace delay lines and give a much larger effective length, plus a YAG laser | Mining productivity |
| 4 | Initial LIGO, 4 km arms | Power recycling, ion pumps, bakeout, gate valves | Robot speed, lab productivity |
| 5 | Advanced LIGO | Signal recycling, active isolation, fused-silica suspensions, 200 W laser | Mining and lab productivity |
| 6 | Squeezed light, as used since O3 | Squeezed-light injector that cuts shot noise without more power | Unique building |
| 7 | Space Age only, LISA-like | An interferometer between three space platforms | Space Age rewards |

Rewards come in four kinds.

- **Technology effects.** Lab speed, lab productivity, mining productivity, and robot speed, as in the PoC.
- **Strain data.** The science pack for every tier after the first. Louder and rarer events give more.
- **Milestones.** The first detection, the first binary neutron star, the first coincidence between two detectors, and the Crab pulsar each give a one-off reward and an achievement.
- **Multi-detector network.** Two or more locked detectors far apart can localise a source on the sky. A localised event can reveal a map area, which ties into radar and exploration.

The cost of each tier must stay below what the factory gets back from the rewards over a reasonable play session, or players will skip the mod.
Balancing this needs playtest data, so phase 5 includes it.

## Phase 4: Art, sound, and documentation

- Sprites for every part, with a long tube that reads well at map zoom.
- A laser beam effect along each arm while locked.
- Sounds for pumps, the lock, and detections. A detection could play a chirp.
- Factoriopedia entries and tips-and-tricks pages that explain each noise term, quoting the paper.
- A thumbnail and a mod portal page.

## Phase 5: Performance, compatibility, and release

- **Caching.** Store each arm's tubes and pumps when they are built, and invalidate the cache on build and removal events, instead of scanning them every second.
- **Multiplayer.** Keep all randomness on the game's deterministic `math.random` and keep all state in `storage`. Add a multiplayer synchronisation test.
- **Space Age.** Support other planets, where gravity, seismic activity, and the muon rate differ, and add the space-platform detector from tier 7.
- **Mod compatibility.** Labs from other mods accept strain data already, through `data-updates.lua`. Check Krastorio 2 and Space Exploration.
- **Testing.** Extend `tests/gwifo-test` to cover venting, unequal arms, missing parts, and every technology. Run `just test` before each release.
- **Release.** Publish through `just package` to the mod portal, with a changelog.

## Milestones

| Milestone | Content | Done when |
| --- | --- | --- |
| M0 | PoC | Done. `just test` passes |
| M1 | Phase 1 vacuum and beam tube | Gate-valve sections pump down separately, and a broken tube vents only its section |
| M2 | Phase 1 laser, optics, and isolation platforms | Each part changes its own noise term, and the status panel shows which part to upgrade |
| M3 | Environment coupling | A train passing an end station visibly raises the seismic term |
| M4 | Phase 2 simulation | The noise curve at the paper's sample parameters matches the paper's numbers to within a factor of 2 |
| M5 | Tech tiers 1 to 5 with rewards | A playtester reaches tier 5 in a normal game and judges the rewards worth the cost |
| M6 | Art, sound, Factoriopedia | No placeholder sprites remain |
| M7 | Release 1.0 | Published on the mod portal |

## Risks and open questions

- **Balance.** The `(1/h)^3` rate makes long arms very strong. Tube cost, pump count, and supports must grow with length to offset it.
- **Complexity.** Too many parts may put players off. Each part must solve a problem the player can see in the status panel, or it should be cut.
- **Scale.** A 4 km arm at 1 tile = 10 m is 400 tiles. That fits in a map but crosses many chunks, so the script must not scan it every second.
- **Licensing.** The paper is in `docs/paper/` for reference, and `just package` leaves it out of the mod. Any text quoted in game must be short.
- **Historical accuracy.** The tier 2 to 6 dates and parameters need checking against sources before they appear in game text.
