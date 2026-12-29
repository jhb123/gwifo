# Mechanics

This document describes how the mod plays, one mechanic to a section, and records what is decided, what exists in the code, and what is still open.

It is a living document.
Each section states the design, then its status in the code, then its open questions, and a section may stop at an open question.
The technology-by-technology detail lives in [techtree.md](techtree.md), and this document links to it rather than repeating it.

## Principles

Through scienctific accuracy flows enjoyment.

We believe that this mod should track the historical development of gravitational
wave detectors as close as possible, starting from the original Weiss paper and
ending at the 3rd generation detectors. All technologies and manufacturing must
bear resemblence to a real component in a gravitational wave detector.

However, these instruments are massively complex, so certain aspects of the system
will be simplified to make it easy to actually build the interferometer for
someone who does not know much about the real detectors. For example, the real
advanced LIGO detectors have twelve HAM chambers whereas in this mod, the 
player will only need to make three since that conveys the basic principle that 
an interferometer is L-shaped.

All actions taken by the player must be learnable through only the mod. We would
expect that the player is at least genrally interested in science, but they shouln't need a physics degree to get what they should do next. 

There should be no speculatation such as hypothetical sources.

## Core loop

The player builds a detector from separate parts, and the detector's sensitivity sets how far into the universe it can hear.
Signals arrive at random from real population models, and each detection produces strain data.
Strain data feeds the labs, both as a science pack for the mod's technologies and as a boost to base-game research.
Those technologies improve the detector's parts, which raises its sensitivity, which brings more and better strain data.

## Eras

The mod has a prologue and three eras, and each era looks different.

| Era | Period | Look and scale | What the player builds |
| --- | --- | --- | --- |
| 0 Prologue | 1915 to 1975 | Laboratory | Weber bars |
| 1 Prototypes | 1962 to 1995 | Hand-built, 1 by 1 parts, cables everywhere, parts wrapped in foil | Bench and laboratory interferometers with short arms |
| 2 Kilometre scale | 1989 to the 2030s | Industrial, large buildings, long beam tubes | Kilometre detectors, then the A+, A#, and Voyager upgrades inside the same facilities |
| 3 Third generation | 2030s to the 2040s | Very large infrastructure | The Einstein Telescope, Cosmic Explorer, and LISA |

- **Era 1** is easy to build and teaches the concepts. Its vacuum is quick to pump down, and finishing it reveals the rest of the tree.
- **Era 2** is an engineering challenge. A kilometre detector needs a big factory, a lot of resources and power, and a vacuum system that is hard to run. Upgrades go into the buildings the player already has, so the player adds balanced homodyne readout, a filter cavity, or heavier test masses to an existing detector. Cryogenic silicon optics with a 2 micrometre laser are an optional, proposed branch.
- **Era 3** asks for new infrastructure that no era 2 site has, such as 10 km tunnels, 40 km arms, or spacecraft.

[techtree.md](techtree.md#eras) gives the science packs for each era.


## Tech tree

The tree follows the history of the field, and each technology cites the paper or report it comes from.
Research runs along three strands of hardware.

- **Mirrors and coatings.** Test-mass materials, coatings, and the thermal effects of absorbed light.
- **Seismic isolation, suspensions, and vacuum.** Pendulums, isolation platforms, pumps, and beam tubes.
- **Interferometer, laser, and quantum.** Lasers, topologies, readout techniques, and squeezed light.

A spine of theory, astrophysics, and programme technologies gates the eras.

Three sequences of milestones run through the interferometer strand.

- **Laser wavelength.** Argon-ion at 514.5 nm, then Nd:YAG at 1064 nm, which the third-generation baselines keep. Longer wavelengths for cryogenic silicon, such as Voyager's 2 micrometres, are unproven proposals and form an optional branch.
- **Topologies.** Delay lines, Fabry-Perot arms, power recycling, signal recycling, and the filter cavity.
- **Readout.** Heterodyne readout with a Pockels cell, Pound-Drever-Hall locking, the Schnupp asymmetry, the Mizuno limit, DC readout, and balanced homodyne readout with squeezing.

[techtree.md](techtree.md) lists 109 technologies, each marked "Keep", "Optional", or "Cut first", so that the tree can be cut to size.

**Status.** All 109 technologies and 18 milestones are in the game, one file each in `tech/`, which `shared/techtree.lua` loads. The game adds 2.9a, titanium sublimation pumps, beside the document's entries.

**Open questions.**
- The final number of technologies.

### Occlusion and reveals

The tree reveals itself in three steps.

1. At the start the player sees only general relativity. Researching it reveals the prologue, whose Chapel Hill conference leads to the Weber bar (0.6), which unlocks the bar.
2. The first strain data from a Weber bar ends the prologue and reveals interferometry and era 1.
3. Researching the LIGO and Virgo proposals at the end of era 1 reveals the entire rest of the tree, which is eras 2 and 3 and the KAGRA track.

The prologue and era 1 stay hidden so that the player discovers the field in the order its founders did.
After that the player sees the whole road ahead and can plan for it, while prerequisites still set the order of research.

The reveals use Factorio's `research_trigger`, of types `craft-item` and `scripted`, and the `enabled` and `visible_when_disabled` flags of each technology.

**Status.** All three steps are built (`scripts/tech_runtime.lua`). Each technology names the technology that reveals it in `hidden_until`, and the era sets the default. The Weber bar is a machine whose fixed recipe writes basic strain data, and crafting the first unit researches interferometric detection through a `craft-item` trigger. `scripts/weber_bars.lua` stops a bar while machines within about 12 tiles shake the ground at 1660 Hz.
It adds the data a partner earns by the separation rule of the detector network.
Once Independent bars is researched and era 1 is open, the bars run one second in five.

### Parallel track: KAGRA

KAGRA is underground, cryogenic, and uses sapphire test masses, so it gets its own track beside eras 2 and 3 rather than one entry.
The track adds tunnel tiles that the player digs and drains, cryocoolers, cryostats with a cool-down time, and tall passive suspension towers.
It also adds a heat budget, because a cold test mass must shed the laser power it absorbs through its suspension, which caps the laser power of a KAGRA-type detector.
Its research completes some era 2 and era 3 technologies, such as underground siting and cryogenic suspensions, by another route.

**Open questions.**
- KAGRA's BNS range in 2023 was 1.3 Mpc. Decide whether a KAGRA-type detector should reach tier 2 strain data at all.

**Status.** The track is in the game. The tunnel is a tile that crafting digs out, which yields stone, and it shows as bare mountain rock. A beam tube on tunnel is buried, and shows only as a ridge of crushed stone along the arm (`scripts/detector/tunnel_tubes.lua`). A pump chamber on tunnel is buried as well: its buried twin pumps the same and shows only an access hatch, and a drainage pump shows only its grate. The player can walk over each of them. The stations stand above ground on the rock. A station on tunnel hears a tenth of the ground motion, and a detector that is underground from end to end hears a third of the Newtonian noise. A detector with tunnel under it needs a powered drainage pump for every 100 tiles of tunnel, or it floods (`scripts/detector/underground.lua`). A kilometre detector whose stations stand on tunnel, with a cryostat and a Type-A tower in each, is KAGRA-type, and the track's `class_detector` values apply to it. Cold test masses need sapphire or silicon, and cryogenic stations: a cryogenic vertex chamber and end stations, which hold a cryostat and up to two cryocoolers each, draw their cryocoolers' power, and take cooling water from a pipe against them. Below 100 K a station needs a cryostat. They cool over a minute or so, warm again when a chamber holding them is changed, and settle where their suspension carries away the heat they absorb (`scripts/detector/cryogenics.lua`). Earthquakes turn the Type-A towers in KAGRA-type detectors' stations into damaged towers, which must be swapped for sound ones; a damaged tower is repaired by hand. `just test-kagra` checks all of it.

## The detector

A detector is a facility the player builds from separate parts, which are a laser, a vertex chamber with the beam splitter, two arms of beam tube, end stations with test masses, pumps, and isolation.
Each detector is independent of each other and can be named.
Each part sets one or more terms of the noise curve, so that upgrading a part shows up as a change in a specific term.

- **Prototype arms.** A prototype arm can be any length from 3 tiles. A longer arm is more sensitive but slower to pump down: 10 m locks in two minutes, 40 m in eleven, 100 m in hours, and 150 m never. The limit comes from the vacuum model rather than from a rule, because water enters through the rubber seals along the whole tube and the pumps sit only at its ends. Kilometre beam tubes, welded and pumped along their length, remove it.
- **What holds a prototype back.** A prototype shares its upgrades with the kilometre detector, but its parts limit what they can do: small mirrors, a tube that cannot be baked, three isolation stages, and a table-top laser. Its range stays below 6 Mpc whatever the player researches.
- **Laser.** The laser must touch the main or vertex chamber on the side opposite an arm, in line with the beam, because its light goes through the beam splitter and straight down that arm. The data box can stand up to 3 tiles away.
- **Detector types.** A detector built at the surface at room temperature follows the LIGO line. A detector built in tunnels with cryostats and Type-A towers is KAGRA-type. Both count towards the network.
- **Upgrades in place.** From era 2, new hardware goes into existing facilities. For example, the output mode cleaner, the filter cavity, and the InGaAs photodetector go into the vertex chamber, and the squeezer into the laser's bay.
- **Data box.** Each era has its own data box. The era 1 box resembles a laboratory signal analyser.

**Status.** `shared/detectors.lua` describes two classes of detector. The prototype has 1 by 1 parts of its own, including its data box, and locks with two perpendicular arms of at least 3 tubes. For the kilometre detector, the PoC has `gw-beam-tube`, pump chambers, `gw-laser`, `gw-vertex-chamber`, `gw-end-station`, and `gw-data-recorder`, which the player places, and `gw-seismic-isolation-stack`, `gw-beam-splitter`, `gw-test-mass`, and `gw-photodetector`, which go inside the chambers. Clicking a laser opens its bay, which holds the squeezer. It locks when it has two perpendicular arms of at least 8 tubes, its vacuum is below 1e-6 Torr, and its vertex chamber holds two input test masses and a power-recycling mirror. Research sets what a detector could do, and the parts built into it decide what it does: the delay-line mirrors of a prototype, the recycling mirrors, the frequency reference, the input and output mode cleaners, the InGaAs photodetector, the squeezer and its filter cavity, and geophones each let a parameter take effect, and the tooltips of a chamber's slots say which are missing (`scripts/detector/fittings.lua`).

**Open questions.**
- Scale of components.

## Noise curve and sensitivity

An interferometer measures the phase of light, which tracks a change in arm length `Delta L`.
A gravitational wave stretches space by the strain `h = Delta L / L`, so for a given `Delta L` a longer arm `L` gives a smaller detectable strain.
This is why arm length dominates sensitivity, and why each era's detectors are bigger than the last.

The noise curve is the sum of terms from 1 Hz to 10 kHz, of which the plot shows up to 5 kHz, each tied to hardware the player can change. The range counts only 5 Hz to 5 kHz, where the game is calibrated.

| Term | Set by |
| --- | --- |
| Quantum shot noise and radiation pressure | Laser power, power recycling, optical gain, arm length, wavelength, signal recycling or resonant sideband extraction, readout, squeezing, and test-mass mass |
| Seismic | Isolation stages, active or passive platforms, and siting underground |
| Newtonian | Ground motion near the test masses, and geophone arrays that subtract it |
| Suspension and coating thermal | Materials, mass, beam size, and temperature |
| Residual gas | The vacuum along each arm |
| Laser frequency | Frequency stabilisation and arm-length matching |
| Scattered light | Baffles and wavelength |
| Factory environment | Machines, trains, and explosions near the detector |

The quantum terms are physical. Shot noise is that of a Michelson with Fabry-Perot arms or delay lines, from the light on the beam splitter, the wavelength, the optical gain, and the arm length (Kimble et al., Phys. Rev. D 65, 022002, 2001). Signal recycling narrows the signal's band and resonant sideband extraction widens it, as Buonanno and Chen give for a tuned signal-recycling mirror (Phys. Rev. D 64, 042006, 2001). Radiation pressure follows from the shot noise, because the two multiply to half the square of the standard quantum limit. For Advanced LIGO the model is within 5 % of pygwinc's quantum noise at 10 Hz, 100 Hz, and 1 kHz.

Several technologies add a decision to the curve rather than a better number.

- **Heterodyne readout** carries a shot-noise penalty of sqrt(3/2) compared with DC readout, which removes it.
- **The Mizuno limit** gives signal recycling a tuning dial. Narrowing the band raises the peak, so the player tunes for a pulsar or for a broad inspiral, but cannot gain both.
- **The squeezing angle** must be chosen without a filter cavity, so the player cuts either shot noise or radiation-pressure noise.
- **The standard quantum limit** appears as a line on the noise plot, which the filter cavity lets a detector pass below.

The figure of merit is the binary neutron star (BNS) range, the distance at which the detector hears a merger of two neutron stars, averaged over the sky.

**Status.** `scripts/noise.lua` computes 12 terms, including the factory's own noise, and plots them on the status panel. The script computes the BNS range from the curve, and a 200-tile detector with Advanced LIGO parameters gives 173 Mpc. The quantum terms are physical, as described above. Suspension thermal noise is the structurally damped pendulum of Saulson (Phys. Rev. D 42, 2437, 1990), with a loss angle that each technology's `susp` scales, and it matches the fibre noise of pygwinc's `aLIGO` budget within 4 % from 10 Hz to 100 Hz. The other terms are shapes with fitted constants rather than equations driven by part properties. Third-generation detectors are a work in progress, because their parameters have not been checked against a noise budget, and the game's Cosmic Explorer is 61 times as sensitive as Advanced LIGO where pygwinc gives 23 times. The heterodyne penalty, the signal-recycling dial of the Mizuno limit, the squeezing angle, the readout angle of balanced homodyne readout, and the standard quantum limit on the plot are all in the game, the dials in the vertex chamber's configuration pane.

**Open questions.**
- Should the player just be given a sensibly made interferometer rather than the ability to
  tune the detectors.
- Whether to use pygwinc, the Python Gravitational Wave Interferometer Noise Calculator, as an offline reference for `just calibrate`, comparing each term rather than only the range. It cannot run in the game, which runs Lua.
- Whether to port pygwinc's equations into Lua, so that part properties drive each term.

## Strain data

Detectors produce strain data, which is the mod's science pack and the link to base-game research.
It comes in three tiers, and the sensitivity of the detector that produced it sets the tier, not the point in the tech tree at which the detector became buildable.
A detector produces only one tier at a time, so a good kilometre detector makes no basic data, while a poor one makes nothing else.

| Tier | Produced when | Pays for |
| --- | --- | --- |
| 1 Basic | A Weber bar runs, or a detector with a BNS range below 10 Mpc holds lock | Era 1, and the era 2 technologies that lead to the first detection |
| 2 Intermediate | A detection by a detector with a BNS range of at least 10 Mpc | Era 2 up to the A+ upgrade |
| 3 | A detection by a detector with a BNS range of at least 300 Mpc | The A# and Voyager upgrades, and era 3 |

Each era's entry technologies cost the tier below, so the player can start an era with the detector from the era before.
Tier 1 strain data unlocks only science.
Strain data goes to Factorio's labs, and labs from other mods accept it.

**Status.** All three tiers are built (`shared/strain_data.lua`). Basic data arrives steadily, 1 to 14 a minute depending on the range, and a detector below 10 Mpc detects nothing. `just check-tree` checks that the technologies paid in each tier take a detector past the range of the next. Basic data takes 200-tile arms to 53 Mpc, and intermediate data takes them to 344 Mpc. The 300 Mpc threshold of tier 3 is a game choice that needs playtesting.

**Open questions.**
- How strain data connects to base-game technologies beyond the lab rewards, for example as an ingredient in some vanilla research.
- The 300 Mpc threshold. `just calibrate-prototype` and `just check-tree` check the 10 Mpc one.

## Detections

Signals arrive as a Poisson process.
The rate of each source type scales with the cube of the detector's range, because the volume searched grows with distance cubed.
Each signal's signal-to-noise ratio follows `P(>x) ~ x^-3`, as it does for sources spread uniformly in space.
Every detector sees the same signals, drawn from the real population models.

| Source | Merger rate density (90% interval, GWTC-3) |
| --- | --- |
| Binary neutron star | 10 to 1700 per Gpc^3 per year |
| Neutron star and black hole | 7.8 to 140 per Gpc^3 per year |
| Binary black hole | 17.9 to 44 per Gpc^3 per year |

### Named detections in era 2

Certain detections complete milestones, which unlock technologies and give rewards.

- **GW150914.** The first detection, two black holes 410 Mpc away. It unlocks era 3 research.
- **GW170817.** The first binary neutron star, 40 Mpc away. A gamma-ray burst followed 1.7 s later, so the milestone needs a gamma-ray burst monitor satellite, launched from a rocket silo, in orbit at the time. The event showed that gravitational waves travel at the speed of light, measured the Hubble constant without the cosmic distance ladder, and constrained the neutron-star equation of state. It is among the most observed astronomical events.
- **Later events.** The second neutron-star merger, the first neutron star and black hole pairs, the mass-gap objects, and the loud GW250114, which confirmed Hawking's area theorem.

### Era 3

In era 3 detections arrive in large numbers, and the player collects them for their own sake.
The detection rates come from the third-generation design studies, through the same Poisson model as era 2.
Signals not yet detected by real instruments, such as a galactic supernova, a continuous wave from a known pulsar, or a primordial background, appear only as upper limits.

**Status.** Arrivals, the SNR distribution, and the BNS range exist in the PoC. All detectors share one stream of signals, and each hears a signal at an SNR in proportion to its own range. Detections are capped at one a second, which a range of about 25 Mpc reaches, so a longer range hears the same number of signals, but louder. Strain data counts the SNR as a detector at the cap would hear it, so range past that raises the tier of the data and not its amount (`shared/network.lua`). Milestones complete themselves when a locked detector reaches a range, or after detections of a kind, at an SNR, or heard by several detectors (`scripts/tech_runtime.lua`). Each detection draws the masses of its components, and the mass-gap milestone completes with the first one in a gap. The LISA milestone completes once LISA Pathfinder and LISA's three spacecraft are in orbit; without Space Age they go up from a rocket silo. Pulsar timing (3.8) has working radars spread over 500 tiles time pulsars until they find the nanohertz background, which raises lab productivity.

**Open questions.**
- Whether the game fixes one rate in each interval or draws one at the start of each game.
- Whether detections depend on the source's sky position compared with each detector's arms.

## The detector array

Detectors work together passively, so that the player gains from building several without managing them.

- **Same sky.** Each detector checks every signal against its own sensitivity, so detectors share detections.
- **Network bonus.** A bonus grows with the number of locked detectors, with diminishing returns, so that two are worth building and more than ten add nothing. The game checks it live.
  Each doubling of the network adds 50% to the strain data of every detector in it. The bonus comes on top of the data that each detector records for itself.
- **Sensitivity.** A partner less sensitive than a detector counts for that detector in proportion to its range, because both have to hear an event. A row of prototypes adds nothing to a kilometre detector, but gains from having one as a partner.
- **Separation.** Detectors far apart earn more, because separation is what locates a source on the sky. A triangle detector counts as two.
- **Locked only.** A detector counts only while it holds lock, at its current sensitivity.
- **Explained.** The metrics page shows how the bonus is computed.

**Status.** Built (`shared/network.lua`). A detector's network size is 1 plus the credit of its nine best partners, where credit is separation times sensitivity. Separation counts for 25% on the same site and rises to 100% at 1000 tiles, beyond which no machine or train is heard by both. Two equal, distant detectors get 50% each, three 79%, and ten 166%. Each detector takes its name from a list of real facilities, and the status panel shows how each partner's credit makes up the bonus. In a game of one player, Advanced Virgo (2.30) counts as a distant partner of 50 Mpc. Three kilometre detectors at the corners of a triangle 10 to 600 tiles across count as two once 3.3 is researched. Two locked kilometre detectors within 40 tiles, one of them cold, observe as a xylophone once 3.4 is researched, each with the range of their combined noise curve (`scripts/detector/xylophone.lua`).

**Open questions.**
- Whether 50% for each doubling is the right size, which playtesting will settle.
- Whether a localised event reveals an area of the map, which would tie the network into exploration.

## Metrics pages

Each detector has its own metrics.

- **Lock over time.** When the detector held lock, and what broke it.
- **Noise curve.** The terms of the curve, and which part to upgrade next.
- **BNS range.** The most important number in the field, with an explainer on why. A neutron star's equation of state joins nuclear physics, quantum physics, electrodynamics, thermodynamics, astrophysics, and cosmology, and binary mergers are the only laboratory that reaches it.
- **Network.** The multi-detector bonus and how it is computed.

**Status.** The vertex chamber's window (`scripts/gui/facility.lua`) has a configuration pane, with a slot for each part laid out as the real optics are, and a status pane, with the lock, the noise curve now or when lock was last lost, what each kind of machine in the factory costs in range (`scripts/detector/breakdown.lua`), the range, and the network bonus with each partner's part in it. An end chamber and a laser have only the configuration. The network window (`scripts/gui/network_panel.lua`, ALT+N) lists every detector with its state, range, and bonus, maps the partnerships between them, and has the observatory's statistics on a second tab. A player can rename a detector there or in its vertex chamber. The seismic survey (`scripts/survey.lua`) colours the ground within 64 tiles of each geophone by the range a detector would keep with a chamber there, as an option of the map view or while a vertex chamber is in hand. The player has to place geophones to learn about a site. The window runs the vacuum model ahead on a copy to say when each arm will be ready, or that its pumps are too few (`scripts/vacuum_forecast.lua`). A detector that loses lock raises an alert that says why (`scripts/lock_alerts.lua`). The network window keeps a catalogue of the events detected (`scripts/catalogue.lua`).

**Open questions.**
- Whether the metrics page belongs to each detector or to the network.

## Making mirrors

Every mirror is made from rock, by a chain that takes a real factory to run.
The grinding mill grinds stone into quartz sand, and grinds sand with iron into polishing compound.
The sand becomes a substrate. A furnace melts it into a glass blank (1.2), and a chemical plant fuses it with petroleum gas into a fused silica blank (1.27) or grows a sapphire blank (K.3) or a silicon blank (2.40).
The polishing machine polishes each blank with the compound.
Fused silica is the hardest to make, as LIGO's test masses are. Its blank is annealed in a furnace to relieve the stress that would make it birefringent. The polishing machine then laps it flat, and polishes it for a minute with twice as much compound. One substrate in five comes off the lap scratched and is scrapped.
Polished glass makes the prototype's beam splitter, test masses and mode cleaner by hand or in an assembling machine.
Polished fused silica, sapphire and silicon go to the coating chamber (1.28), which coats them into the kilometre detector's test masses and recycling mirrors.
Its coatings are worn from sputtering targets, which a chemical plant makes from steel, sand and sulfuric acid.
The filter cavities and the output mode cleaner take polished fused silica and targets as well.

**Status.** The chain is in the game (`parts/`, `prototypes/parts.lua`), and `/gw-demo-mirrors` builds a factory that makes input test masses from rock (`scripts/mirror_factory.lua`); `just test-factory` checks that it does.

**Open questions.**

- Whether the numbers of each step, such as a minute to polish fused silica, give a line of a sensible size. The demo's single polisher limits it to about one substrate a minute and a quarter.

## Environment and the factory

The factory shakes the ground, and the detector hears it.
Every machine, train, explosion, and rocket launch has a spectrum, which reaches the test masses through isolation, through gravity, and through scattered light.
Big transients break lock.
Underground siting cuts both the factory's coupling and the natural ground motion.

**Status.** Done in the PoC (`docs/environment.md`).

## Vacuum

Each arm is a chain of cells whose pressure the game follows tile by tile, with hydrogen, water, and air treated separately.
Pump types each work in their own pressure range, from turbo pumps out of air to ion pumps, cryopumps, and getter coatings at ultrahigh vacuum.
Bakeout removes water from the walls, and low-hydrogen steel cuts the hydrogen that diffuses out of them.
The detector locks only below a set pressure, and residual gas adds a noise term.

**Status.** Done in the PoC (`docs/vacuum.md`), with in-line pump chambers.

Gate valves (2.10) sit in line in an arm. One closes when the tube on either side goes up to air, so that a broken tube vents only its own section, and opens once both sides are pumped down again.

## Rewards

Each technology gives a factory reward, such as lab speed, lab productivity, mining productivity, or robot speed, so that research on the detector pays back into the base.
Milestones give larger rewards.

**Status.** The PoC gives each technology and milestone a reward.

## Playtime and pacing

The target is 50 hours, at 30 minutes for each technology.
The tree in [techtree.md](techtree.md) holds 109 technologies, which is 55 hours of research before any building, and 66 if every optional technology goes.

**Open questions.**
- The final playtime and the number of technologies, which playtesting will settle.
