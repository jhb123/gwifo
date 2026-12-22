# Project plan: Gravitational Wave Interferometer for Factorio

This plan proposes turning the gwifo proof of concept (PoC) into a full mod in which players assemble a gravitational-wave observatory part by part, from Weiss's 1972 bench design to Cosmic Explorer.
Each research tier makes the detector more sensitive and pays back into the factory.

Factorio players enjoy building large systems whose performance depends on getting many separate parts right, and a gravitational-wave detector is a system of that kind.
Weiss's 1972 report lays it out as a Michelson interferometer in vacuum, with its mirrors on seismic suspensions, and then lists nine noise sources that limit it.
However, no existing mod lets a player build one, and a single "observatory" building would throw away the part of the design that makes it interesting, which is that each noise source needs its own hardware to beat.
The PoC in this repository shows that the idea works in game.
It has 6 placeable parts, 4 internal components, and a nine-term noise curve calibrated against LIGO's published sensitivities.
Its tech tree of 32 technologies and 6 milestones follows the LSC Instrument Science White Paper, and it passes a headless test.
Its parts are still coarse, though, because one chest stands for a whole vacuum chamber, one pump type covers every pressure regime, and most technologies change numbers instead of adding hardware, so the player makes few building decisions.
This plan breaks the detector into the subsystems that the paper and later detectors actually needed, ties each subsystem to the noise term it reduces, and builds a tech tree and reward scheme around that link.

## Source material

The reference is Rainer Weiss, "Electromagnetically Coupled Broadband Gravitational Antenna", MIT RLE Quarterly Progress Report No. 105, 15 April 1972, LIGO-P720002.
The typeset version and the original scan are in `docs/paper/`.

The tech tree follows the LSC Instrument Science White Paper, 2024 edition, LIGO-T2300411, in `docs/references/`.
Its road map divides detector development into five epochs. These are Advanced LIGO, the A+ upgrade, the A-sharp (A#) upgrade, cryogenic LIGO Voyager, and the 40 km Cosmic Explorer.
It also lists the research for each epoch by working group, which is quantum noise, optics, suspensions and seismic isolation, lasers, and interferometer configurations.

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

- **Parts.** `gw-beam-tube`, the pump chambers (`gw-pump-turbo` and others), `gw-laser`, `gw-vertex-chamber`, `gw-end-station`, and `gw-data-recorder` are placeable. `gw-seismic-isolation-stack`, `gw-beam-splitter`, `gw-test-mass`, and `gw-photodetector` go inside the chambers.
- **Arm detection.** Once a second, `control.lua` walks outward from each vertex chamber, counts beam tubes, and looks for an end station on the axis. It requires two perpendicular arms of at least 8 tubes.
- **Vacuum.** Pump chambers sit in line with the tubes. `scripts/vacuum.lua` follows hydrogen, water and air along the tubes with a diffusion model calibrated against the LIGO proposal, and the residual-gas noise comes from each arm's mean pressures (docs/vacuum.md). The interferometer can lock once each arm and each test-mass chamber is below 1e-6 Torr, and an arm vents if a tube is removed.
- **Noise curve.** `scripts/noise.lua` computes nine terms from 5 Hz to 5 kHz, which are quantum shot noise, radiation pressure, seismic, Newtonian, suspension thermal, coating thermal, residual gas, laser frequency, and scattered light. The status panel plots them through a camera element that looks at a hidden surface.
- **Range and detections.** The script computes the binary neutron star (BNS) range from the curve with the inspiral integral. Arrivals are Poisson with a rate proportional to the range cubed. SNR follows `P(>x) ~ x^-3`, as it does for sources spread uniformly in space. Each detection writes `gw-strain-data` into the recorder.
- **Calibration.** With 1 tile = 20 m, a 200-tile detector built to the Advanced LIGO parameters gives 173 Mpc, and the A+ and Voyager parameters give 347 Mpc and 1035 Mpc. The white paper's design ranges are 325 Mpc and 1100 Mpc.
- **Research.** `shared/techtree.lua` defines 31 technologies in six epochs and 6 milestones. Each technology sets detector parameters and gives a factory reward. Each milestone completes itself when a locked detector reaches its range.
- **Tooling.** `/gw-demo`, `/gw-kit`, the status panel, a `justfile`, a headless test, a screenshot run, and a calibration script.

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

Done: pump chambers in line with the tubes, each working only in its own pressure range (turbo stations from air, ion, cryo, TSP and getter pumps below), with saturation and regeneration, bakeout, and the pressure followed tile by tile (docs/vacuum.md). Still to do:

- **Bakeout heater.** An entity that uses power for a fixed time, instead of a technology.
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

- **Ground vibration (done).** Every running machine, moving train, explosion, rocket launch, and biter nest has a spectrum, which a Rayleigh-wave transfer function carries to each test mass. It reaches the strain through isolation, through gravity, and through scattered light, and big transients break lock. [docs/environment.md](docs/environment.md) describes the model.
- **Gravity gradients (done).** Passing carriages pull on the test masses directly, after section 5.8, though this is out of band unless the track runs right by a station. The ground waves' own Newtonian noise matters far more.
- **Cosmic-ray muons.** Glitches that cost strain data unless the test masses are shielded or below ground. In Space Age, this can depend on the planet.
- **Geomagnetic storms.** Random events that ruin data unless the chambers have magnetic shields.

## Phase 2: Simulation

The PoC already has a frequency-dependent noise curve, a BNS range, and a fixed scale at which 1 tile stands for 20 m of arm.
However, its terms are shapes with fitted constants, not the paper's equations.
A part's physical properties therefore do not yet appear in the curve.
Phase 2 closes that gap.

1. Compute each term from the paper's equations and the parameters of the installed parts, such as the test-mass material and mass, the mirror reflectivity, and the quality factor of the suspension.
2. Give each source type its own frequency band and range. Compact binaries sweep upwards through 30 to 1000 Hz, bursts are near 1 kHz, and the Crab pulsar is at 60.4 Hz.
3. Show the binary black hole range beside the BNS range, as the white paper's figures do.
4. Keep `just calibrate` within 10% of the white paper's design ranges.

The game stays playable if the formulas give extreme values, because the rate is capped.

## Phase 3: Tech tree and rewards

The tech tree follows the white paper's road map, so each epoch has a real or planned detector behind it, and each technology is an item of research that the white paper lists.
The PoC implements the tree as detector parameters.
Phase 3 gives the most important technologies their own parts, so that research changes what the player builds as well as the numbers.

| Epoch | White paper section | Technologies in the PoC | Parts to add |
| --- | --- | --- | --- |
| Weiss 1972 | None (Weiss 1972) | Delay lines, seismic isolation stages, ultrahigh vacuum, 2 W laser, Crab pulsar search | None |
| Advanced LIGO | Achieving Advanced LIGO design sensitivity, INS-4.1, INS-5.1, INS-5.5 | Fabry-Perot cavities (finesse 446), power recycling (43), 125 W laser, thermal compensation, output mode cleaner, active isolation, quadruple suspensions | Input test masses, a power-recycling mirror, a laser room, thermal compensation heaters |
| A+ | INS-1.1, INS-2, INS-3.1 | Frequency-dependent squeezing (6 dB), balanced homodyne readout, low-loss coatings, baffles | A squeezer and a 300 m filter cavity, which is a second, shorter arm of beam tube |
| A# | INS-1.2, INS-1.6, INS-3.1 | 100 kg test masses, Newtonian noise subtraction, parametric instability dampers, 1.5 MW arms, 10 dB squeezing, crystalline coatings | Seismometer arrays placed round the end stations |
| LIGO Voyager | INS-1.2, INS-3.2, INS-4.4, INS-5.3 | 2 micron laser, 200 kg silicon test masses at 123 K, amorphous silicon coatings | Cryocoolers that consume power and coolant |
| Cosmic Explorer | INS-1.3, INS-4.5, INS-5.4 | Kilometre-scale filter cavity, 40 km beam tube | A cheaper long-run beam tube |

Each epoch ends in a milestone that completes itself when a locked detector reaches the white paper's design range.
The white paper gives no range for A-sharp or Cosmic Explorer, so those two milestones use game targets, which are 600 Mpc and 5 Gpc.

Rewards come in four kinds.

- **Technology effects.** Lab speed, lab productivity, mining productivity, and robot speed, as in the PoC.
- **Strain data.** The science pack for every tier after the first. Louder and rarer events give more.
- **Milestones.** The PoC has a milestone for the first detection and one for each epoch's design range. Phase 3 adds the first binary neutron star, the first coincidence between two detectors, and the Crab pulsar, each with an achievement.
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
- **Space Age.** Support other planets, where gravity, seismic activity, and the muon rate differ, and consider a LISA-like detector between space platforms.
- **Mod compatibility.** Labs from other mods accept strain data already, through `data-updates.lua`. Check Krastorio 2 and Space Exploration.
- **Testing.** Extend `tests/gwifo-test` to cover venting, unequal arms, missing parts, and every technology. Run `just test` before each release.
- **Release.** Publish through `just package` to the mod portal, with a changelog.

## Milestones

| Milestone | Content | Done when |
| --- | --- | --- |
| M0 | PoC, with noise curve and white-paper tech tree | Done. `just test` passes |
| M1 | Phase 1 vacuum and beam tube | Gate-valve sections pump down separately, and a broken tube vents only its section |
| M2 | Phase 1 laser, optics, and isolation platforms | Each part changes its own noise term, and the status panel shows which part to upgrade |
| M3 | Environment coupling | Done. A train passing an end station raises the factory terms and costs a third of the range in `just test` |
| M4 | Phase 2 simulation | Every term comes from installed parts, and `just calibrate` is within 10% of the white paper's ranges |
| M5 | Phase 3 parts for each epoch | A playtester reaches the A+ milestone in a normal game and judges the rewards worth the cost |
| M6 | Art, sound, Factoriopedia | No placeholder sprites remain |
| M7 | Release 1.0 | Published on the mod portal |

## Risks and open questions

- **Balance.** The `(1/h)^3` rate makes long arms very strong. Tube cost, pump count, and supports must grow with length to offset it.
- **Complexity.** Too many parts may put players off. Each part must solve a problem the player can see in the status panel, or it should be cut.
- **Scale.** A 40 km Cosmic Explorer arm at 1 tile = 20 m is 2000 tiles. That fits in a map but crosses many chunks, so the script must not scan it every second.
- **Licensing.** The paper is in `docs/paper/` for reference, and `just package` leaves it out of the mod. Any text quoted in game must be short.
- **Historical accuracy.** The tier 2 to 6 dates and parameters need checking against sources before they appear in game text.
