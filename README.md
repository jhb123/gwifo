# Gravitational Wave Interferometer (gwifo)

A Factorio 2.1 mod in which you build a laser-interferometric gravitational-wave detector from separate parts, watch its noise curve, and research your way from a 1972 bench prototype to Cosmic Explorer.

![The corner station of the demo interferometer, locked, with a detection label above the vertex chamber](docs/images/vertex.jpg)

The detector design follows Rainer Weiss, "Electromagnetically Coupled Broadband Gravitational Antenna", MIT Research Laboratory of Electronics Quarterly Progress Report No. 105 (1972), LIGO document [P720002](https://dcc.ligo.org/LIGO-P720002/public).
The tech tree follows the road map in the LSC Instrument Science White Paper, 2024 edition, LIGO document [T2300411](https://dcc-llo.ligo.org/public/0190/T2300411/001/Instrument_Science_White_Paper_2024ed.pdf).
Both are in `docs/`.

The mod is a proof of concept (PoC).
The beam tubes, the chambers, the pumps, and the prototype's parts have their own art, rendered in Blender; the kilometre detector's chambers follow a model of an Advanced LIGO HAM chamber.
The kilometre detector's laser has its own art too, a Mephisto laser.
The other parts use tinted base-game sprites, and `PLAN.md` describes the full project.

## Try it

The mod needs Factorio 2.1 or later, base game only.
To install it without any tools, copy or symlink this folder into Factorio's mods folder as `gwifo`.
On macOS that folder is `~/Library/Application Support/factorio/mods`.

1. Run `just link`, or install the mod by hand as above, then start the game.
2. Start a new game with the mod enabled.
3. Type `/gw-demo` in the console.
   It builds a complete, powered interferometer beside you on open ground.
4. Open the vertex chamber, the large chamber on a hazard-striped deck at the corner of the L shape.
   The panel beside its inventory shows the noise curve, the vacuum along both arms, and the lock, and then detections start. The demo is built with its vacuum established, as if its arms had been pumped down and conditioned for a year, so it locks at once.

`/gw-demo-prototype` builds the detector you start with, a small prototype with 10 m arms.
`/gw-demo-prototype 40` gives it 40 m arms.

`/gw-demo 200` builds 200-tube arms, which stand for the 4 km arms of LIGO.
Arms can be up to 2000 tubes long.

`/gw-demo-max` builds the most advanced detector.
It researches every gravitational-wave technology for your force and builds a Cosmic Explorer-class interferometer with 2000-tube (40 km) arms, so it needs open ground 2000 tiles to the east and south.
The detector locks after about a minute and reaches a BNS range of 6.3 Gpc, and all the milestones that its range can reach then complete themselves.
`/gw-demo-max 500` does the same with shorter arms.

`/gw-demo-factory` builds a detector with 200-tube arms and a running factory inside its L, to show the factory's noise on the noise curve.
It researches every gravitational-wave technology, as `/gw-demo-max` does, and unlocks the engine unit recipe for the factory's assemblers.
`/gw-factory off` stops the factory and its train, and `/gw-factory on` starts them again, so you can watch the factory's lines leave the curve and come back.
The section on the factory's noise below has screenshots.

`/gw-fast` makes you run 5 times faster, for getting along long arms.
`/gw-fast 10` sets the extra speed to 10, which is 11 times normal, and `/gw-fast 0` puts it back.
`/gw-kit` gives you everything needed to build an interferometer by hand.
That includes the chambers, tubes, pumps, laser, optics, isolation stacks, and data recorder, and for power an infinite power source, substations, medium poles, and copper cable.
`/gw-kit 200` sizes the tubes, pumps, and substations for 200-tube arms.
The infinite power source is a cheat item from the base game, so use it only to try the mod.
`/gw-gallery` lays out every part that has its own art beside you, on powered ground, to show how the art looks in the game.
It shows the prototype's parts, the chambers, the two lasers, beam tubes with their lamps, and each pump chamber facing each way.
`/gw-gallery night` holds the time at midnight to show the glows, `/gw-gallery day` lets time run again, and `/gw-gallery clear` removes the gallery.
`/gw-gallery parts` lays out the parts that later technologies unlock, most of them placeholders, and `/gw-gallery gw-squeezer` shows one part alone.
`/gw-next` researches the next technology or milestone in order and prints what it does and what it still has to do, and `/gw-event` makes the detections that milestones wait for ([tech/README.md](tech/README.md) lists both).
Without the commands, start with "General relativity", which needs only red science, and research your way to the Weber bar.
The Weber bar writes basic strain data slowly, and the first unit researches "Interferometric detection", which opens [the prototype](#the-prototype) era.

![The corner of a demo interferometer with 220-tube arms, with pumps and substations along each arm](docs/images/demo-site.jpg)

## The prototype

Era 1 is the prototype era: a small interferometer built by hand from 1x1 parts.

![A locked prototype with 10 m arms: the main chamber at the corner, an end chamber at the end of each arm, and a turbo pump beside each](docs/images/prototype.jpg)

Five technologies unlock a complete prototype without strain data from an interferometer.
The Weber bar's first strain data researches "Interferometric detection".
"The Weiss report", "Argon-ion laser", "Phase modulation and the fringe lock", and "Pendulum suspension" follow for red and green science.

- **Main chamber.** Put a beam splitter and a photodetector inside.
- **Arms.** Two straight, perpendicular lines of at least 3 prototype beam tubes, each from a side of the main chamber to an end chamber. Each tile stands for 1 m. The two kinds of beam tube do not join.
- **End chambers.** Put a test mass in each.
- **Pumps.** Every chamber needs a powered prototype turbo pump touching it. Ion pumps are quieter, but only start once turbo pumps have brought the pressure below 1e-5 Torr.
- **Bench laser.** Touching the main chamber on the side opposite an arm, powered, so that it shines through the beam splitter and straight down that arm.
- **Data box.** Within 3 tiles of the main chamber.

A longer arm is more sensitive but slower to pump down, because the rubber seals let water in along the whole tube and the pumps reach it only from the ends.
`just calibrate-prototype` prints this:

| Arm | Time from air to lock | Range at first lock | Range with era 1's technology |
| --- | --- | --- | --- |
| 3 m | 1 minute | 0.004 kpc | 14 kpc |
| 10 m | 1.7 minutes | 0.011 kpc | 38 kpc |
| 40 m | 11 minutes | 0.042 kpc | 134 kpc |
| 100 m | 6.5 hours | 0.10 kpc | 309 kpc |
| 150 m | Never | None | None |

A prototype shares its upgrades with the kilometre detector, as far as its parts can use them.
Its mirrors are small, its tube is sealed with rubber and cannot be baked, and it has room for one table-top laser.
Even with every technology in the tree and a perfect vacuum, its range would stay below 6 Mpc, so it never detects anything.

## Strain data

A locked detector produces one kind of strain data, which depends only on how sensitive it is.

| Range | Data | How it arrives |
| --- | --- | --- |
| Below 10 Mpc | Basic strain data | Steadily, from 1 to 14 a minute, faster with a better range |
| 10 Mpc to 300 Mpc | Intermediate strain data | With each detection |
| 300 Mpc or more | Cosmological strain data | With each detection |

Prototypes make basic data.
So does a kilometre detector that is short or not yet upgraded, until it passes 10 Mpc.

## Detectors working together

Your interferometers work together by themselves, wherever they stand.

They hear the same signals.
Each one detects a signal if its own range allows, and records its own strain data, so an event that three detectors hear is one detection.

Each one also records more strain data for every partner that holds lock at the same time.
A partner's credit is its separation times its sensitivity.

- **Separation.** 25% on the same site, rising to 100% at 1000 tiles. Detectors that close hear the same machines, and cannot tell where on the sky a signal came from.
- **Sensitivity.** The partner's range divided by this detector's, up to 100%, because both have to hear an event.

The network size is 1 plus the credit of the nine best partners, and each doubling of it adds 50%.
`just check-network` prints the bonus for equal detectors:

| Detectors | Same site | 500 tiles apart in a row | 1000 tiles or more apart |
| --- | --- | --- | --- |
| 2 | 16% | 35% | 50% |
| 3 | 29% | 70% | 79% |
| 5 | 50% | 110% | 116% |
| 10 or more | 85% | 163% | 166% |

The status panel shows the detector's network bonus.
A detector that loses lock stops counting at once.
The bonus does not apply to the one-off data from the Crab pulsar.
These numbers are game choices.

## Building a kilometre interferometer

"The LIGO and Virgo proposals", at the end of era 1, unlocks the parts below.

The interferometer is a Michelson interferometer in vacuum, with its mirrors on seismic suspensions, as in Fig. 1 of Weiss's paper.
The script checks the layout once a second.

- **Vertex chamber.** Holds the beam splitter. Put a beam splitter, a photodetector, and up to 4 seismic isolation stacks inside.
- **Arms.** Two straight lines of at least 8 beam tubes. Each line starts at the middle of one side of the vertex chamber, and the two arms must be perpendicular. Beam tubes cannot be built into corners or T-junctions. They run about 3 m up on supports, so you can walk under them, but not drive under them or through a pump chamber. Each tile stands for 20 m of arm.
- **End stations.** One at the far end of each arm, centred on the tube. Put a test mass and seismic isolation stacks inside.

  ![The end station at the far end of the east arm, with the beam reaching it](docs/images/end-station.jpg)

- **Pump chambers.** Build them into the arm, in line with the tubes: each is 2 tiles along the beam and 3 across, and must be turned so the tube runs through its middle. Each pumps the tube on both sides, and the pressure rises with distance from it. Start with turbo pumping stations, the only pump that starts from air, then research ion pumps, cryopumps, titanium sublimation pumps and getter pumps, and upgrade the chambers in place. Click a pump chamber or a beam tube to see the vacuum there: the pressure of each gas against the arm's mean, the pump's speed, saturation and power, the nearest pumps either side, and where it sits on the pressure profile. See [docs/vacuum.md](docs/vacuum.md).
- **Laser.** Touching the vertex chamber in the middle of the side opposite an arm, powered, so that it shines through the beam splitter and straight down that arm.
- **Data recorder.** Within 3 tiles of the vertex chamber. Strain data arrives here.

The interferometer locks when every part is present, each arm's mean pressure along its tube is below 1e-6 Torr, and so is each test-mass chamber's.
Lamps on top of the beam tubes, one every 10 tubes and one at each end, show the state: steady green while the detector is locked, and flashing red while it is not.
If you break a tube, that arm vents to atmosphere and has to pump down again. Swapping one pump chamber for another does not vent it.

## The noise curve

The status panel plots strain noise against frequency from 5 Hz to 5 kHz, with one line for each noise source and a white line for the total.
The thermal and radiation-pressure lines appear once you research "Thermal noise theory" and "Quantum noise of an interferometer"; until then they count only in the total.
The game draws the plot with its rendering API on a hidden surface and shows it in the panel through a camera element, because Factorio's GUI has no chart widget.

![Noise curve of a 4.4 km detector with every technology researched](docs/images/noise-plot.png)

| Term | Colour | Shape | Source | What reduces it |
| --- | --- | --- | --- | --- |
| Quantum shot noise | Purple | Flat, rising above the cavity pole | Weiss 5.1 | Laser power, better mirrors, optical gain, signal recycling, photodetector efficiency, squeezing |
| Radiation pressure | Lilac | `1/f^2` | Weiss 5.4 | Heavier test masses, frequency-dependent squeezing |
| Seismic | Brown | `1/f^2`, times `1/f^2` for each isolation stage | Weiss 5.5 | Isolation stages, active isolation |
| Newtonian (gravity gradients) | Green | `1/f^4` | Weiss 5.8, white paper INS-1.6 | Newtonian noise subtraction only |
| Suspension thermal | Blue | `f^-2.5` | Weiss 5.3 | Fused-silica and silicon suspensions, heavier and colder masses |
| Coating thermal | Red | `f^-0.5` | White paper INS-3 | Better coatings, lower temperature |
| Residual gas | Yellow | Flat, falling above a few kHz | LIGO-M890001 eq. B.35 | More and better pump chambers, bakeout, low-hydrogen steel |
| Gas damping | Ochre | `1/f^2` | Cavalleri et al. 2009 | Lower pressure in the test-mass chambers |
| Laser frequency | Cyan | Flat | Weiss 5.2 | Equal arm lengths, laser stabilisation, balanced homodyne readout |
| Scattered light | Orange | `1/f^2`, grows with arm power; the factory's low-frequency ground motion extends it up to `2 v / lambda` | White paper INS-2.2; Ottaway et al. 2012 | Baffles, 2 micron laser, a quieter factory |
| Factory, through the ground | Tan | The factory's ground motion, times `1/f^2` for each isolation stage | Weiss 5.5 | Distance, isolation stages, active isolation |
| Factory, through gravity | Light green | The factory's ground motion times the Newtonian coupling, plus passing trains' pull | Weiss 5.8, white paper INS-1.6 | Distance, Newtonian noise subtraction |

From the curve, the script computes the binary neutron star (BNS) range, the distance at which the detector could see a merger of two neutron stars.
It uses the standard inspiral integral of `f^(-7/3) / h(f)^2`.
The detection rate is proportional to the volume of space surveyed, so it goes as the range cubed, up to 1 detection a second.
The panel also names the term that limits the detector where it is most sensitive, so that you know which upgrade will help.

The constants in `scripts/noise.lua` are calibrated against the white paper.
`just calibrate` prints the result for the reference detector of each step of the tree.

| Reference detector | Model BNS range | White paper |
| --- | --- | --- |
| Kilometre tube before any upgrade, 24 tiles | 0.6 kpc | None |
| Era 1 technology, 200 tiles | 12 Mpc | None; initial LIGO reached about 15 Mpc |
| Advanced LIGO, 200 tiles | 173 Mpc (set to match) | 173 Mpc, limited by coating noise in mid-band |
| A+, 200 tiles | 347 Mpc | 325 Mpc |
| LIGO Voyager, 200 tiles | 1035 Mpc | 1100 Mpc |
| Cosmic Explorer, 2000 tiles | 7.2 Gpc | None |

## Tech tree

The tech tree follows [techtree.md](techtree.md), which gives each technology's history and sources.
It has 109 technologies and 18 milestones in five parts.

| Era | From and to | Science | Revealed by |
| --- | --- | --- | --- |
| 0, prologue | General relativity to cryogenic Weber bars | Red, and basic data from the Weber bar | Visible from the start |
| 1, prototypes | Interferometric detection to the LIGO and Virgo proposals | Red, green, basic data | Interferometric detection |
| 2, kilometre detectors | Initial LIGO to LIGO Voyager | Red to yellow, then basic, intermediate, and cosmological data | The LIGO and Virgo proposals |
| KAGRA | TAMA300 to KAGRA's upgrades, underground and cryogenic | Red to blue, with basic and intermediate data | The LIGO and Virgo proposals |
| 3, third generation | Cosmic Explorer, the Einstein Telescope, and LISA | Red to white, cosmological data | The LIGO and Virgo proposals |

Each technology changes the detector, unlocks parts, or gives a factory-wide reward, such as lab speed, lab productivity, mining productivity, or robot speed.
Many are not finished in the game yet.
Their descriptions say so, `just status` lists them with what each still needs, and [tech/README.md](tech/README.md) explains how to finish one.

The parameters come from the white paper where it gives them.
Examples are finesse 446, power recycling factor 43, readout efficiency 0.9, 6 dB and then 10 dB of squeezing, 100 kg and then 200 kg test masses, and a temperature of 123 K for Voyager.
Each technology has its own file in `tech/`, and both the technology prototypes and the runtime script read them through `shared/techtree.lua`.

Two technologies are constraints as well as upgrades.
Without thermal compensation, the beam splitter can take at most 500 W of power.
Without parametric instability dampers, an arm power above 1 MW makes the interferometer lose lock about once a minute.

### Milestones

A milestone is a scripted technology that completes itself when your interferometers reach its condition, and many later technologies need one.

| Milestone | Condition |
| --- | --- |
| The 40 metre prototype | A prototype holds lock for 10 minutes |
| Prototype strain record | 100 units of basic strain data recorded |
| Initial LIGO design | BNS range of 15 Mpc, the range initial LIGO reached in S5 |
| The Crab pulsar limit | Initial LIGO's search of the Crab pulsar finishes |
| GW150914 | A binary black hole detection |
| GW170814 | A signal heard by three detectors at once |
| GW170817 | A binary neutron star detected while a gamma-ray burst monitor is in orbit |
| GW190425, GW200105 | Binary neutron star and neutron star–black hole detections |
| GW250114 | A binary black hole at SNR 80 |
| A+ design sensitivity | BNS range of 325 Mpc, from the white paper |
| A# | BNS range of 600 Mpc, a game target because the white paper gives no figure |
| LIGO Voyager | BNS range of 1100 Mpc, from the white paper |
| Cosmic Explorer | BNS range of 5 Gpc, a game target, which needs arms well over 1000 tiles |

Four more milestones wait for conditions that are not in the game yet: the mass gap, LISA, and two for KAGRA.
`just check-tree` checks that each tier of strain data can be reached with the technologies that cost the tier below.

A detection gives 1 unit of strain data, plus 1 more for every 16 of signal-to-noise ratio (SNR).
The Crab pulsar search gives 50 units of intermediate data.

## The factory's noise

Every running machine, moving train, explosion, rocket launch, and biter nest shakes the ground.
Each source has a frequency spectrum built from its real mechanism: motor lines at 29.5 Hz and stator hum at 120 Hz on 60 Hz mains, gear meshes with sidebands, a turbine's 60 Hz rotor and blade-pass lines, a burner drill's four-stroke half orders, a train's sleeper-passing line that sweeps with speed.
A working lab is a thunderstorm under glass: flashes of arcs, thunder, and the planet's Schumann resonances at 7.8 Hz and up.
Mechanism rates come from each machine's own animation.
Speed modules raise mechanism frequencies, productivity raises their amplitude, and efficiency modules quieten motors.
The ground carries the noise to the vertex and end stations as Rayleigh waves, which spread and are damped faster at high frequency, so a 60 Hz turbine is a local problem and a train is heard from much further away.
The noise reaches the strain through the isolation stack, through gravity, and through scattered light.
Blasts and launches near a test mass break lock, as earthquakes do at LIGO, and biter nests, which are louder in a polluted, crowded chorus, are a reason to clear the area round a detector.

Environment uses Factorio's own scale of 1 tile = 1 m; only the strain uses 20 m a tile.
The status panel lists the five loudest contributors with their share of the noise and a map tag, and `/gw-env` shows how many sources the detectors are tracking.
`just calibrate-env` prints how far each source must be from an end station to cost under 1% or 10% of the range: for Advanced LIGO, about 90 tiles for one assembling machine, 290 for a steam turbine, and 900 for a fast train.
[docs/environment.md](docs/environment.md) sets out the physics, its sources, and which numbers are game choices.

### Demo factory

`/gw-demo-factory` builds a small factory inside the L of a demo detector, between 20 and 70 tiles from the vertex chamber.
It has six assembling machines, two of them with speed or productivity modules, four burner furnaces, three electric and two burner mining drills, and a boiler with two steam engines.
A locomotive with two loaded wagons shuttles at 65 km/h along a track 53 tiles south of the east arm.
Infinity chests feed every machine and empty every output, and an infinity pipe supplies the boiler's water, so the factory runs without a supply chain.
These are cheat entities from the base game, so use the demo only to look at the noise.

![The demo factory inside the L of the detector, with the train on its track at the bottom](docs/images/factory.jpg)

With every technology researched and the factory running, the detector reaches 579 Mpc.
The factory's ground motion (tan) and gravity (light green) rise above the detector's own noise between 5 and 40 Hz, and the train is the loudest source.

![Noise curve with the demo factory running: the tan and light green factory terms set the total below 40 Hz](docs/images/noise-plot-factory-on.png)

With `/gw-factory off`, the factory's terms leave the curve at the next update and the range rises to 1015 Mpc.

![Noise curve with the demo factory stopped: the detector's own terms only](docs/images/noise-plot-factory-off.png)

Biter nests near the detector add noise of their own, so the demo's range depends on where you build it.

## Project commands

The `justfile` holds the project commands for macOS and Windows.
Install `just` with `brew install just` or `winget install Casey.Just`, and run `just` to list the commands.
On Windows, run it from Git Bash, which the recipes need.
Run `just doctor` first, which finds Factorio and says how to install anything missing.

The commands find Factorio in the Steam library, in `/Applications`, or in `~/Applications`, so both the Steam copy and the download from factorio.com work.
Set `FACTORIO_BIN` to the game's executable to use another copy, and `FACTORIO_USER_DATA` if your Factorio data folder is not `~/Library/Application Support/factorio`.
Only three commands need more than macOS and Factorio.
`just calibrate` needs Lua (`brew install lua`, or `winget install DEVCOM.Lua`), `just lint-docs` needs `harper-cli` (`cargo install harper-cli`), and `just render-art` needs Blender (`brew install --cask blender`, or set `BLENDER` to its executable).

| Command | What it does |
| --- | --- |
| `just doctor` | Checks for Factorio 2.1 or later, the mods folder, Lua, and `harper-cli` |
| `just link` | Symlinks this folder into the game's mods folder |
| `just unlink` | Removes that symlink |
| `just play` | Starts Factorio, through Steam if that is where it is installed |
| `just check` | Loads the mod in a headless game in `.build/`, which checks every prototype and `on_init` |
| `just test` | Runs `tests/gwifo-test`, a headless test described below |
| `just test-max` | Runs the same test with 2000-tube arms, which must complete every milestone including Cosmic Explorer |
| `just test-prototype` | Runs `tests/gwifo-test-prototype`, which checks the prototype's shape rules, that it pumps down from air and locks, that a 150 m one never does, and that it writes basic data and detects nothing |
| `just test-factory` | Runs `tests/gwifo-test-factory`, which builds the demo factory and checks that every machine runs, its noise reaches the curve, and `/gw-factory off` removes it |
| `just test-network` | Runs `tests/gwifo-test-network`, which builds four detectors and checks that they share detections, that each one's bonus follows from its partners, and that one out of lock does not count |
| `just test-sequence` | Runs `tests/gwifo-test-sequence`, which checks that each era appears in turn, steps through every technology with `/gw-next`, completes milestones with `/gw-event`, and lays out every part |
| `just screenshots-factory` | Runs the demo-factory test with graphics and saves its screenshots to `.build/factory/write/script-output/gwifo-factory/` |
| `just screenshots-prototype` | Runs the prototype test, then saves pictures of a prototype to `.build/prototype/write/script-output/gwifo-prototype/` |
| `just screenshots` | Runs the same test with graphics and saves screenshots of the noise plot and the demo to `.build/write/script-output/gwifo/` |
| `just calibrate` | Prints the BNS range and limiting noise of each step's reference detector, using plain Lua |
| `just calibrate-prototype` | Prints the prototype's pump-down time and range against arm length, and fails if one could ever reach 10 Mpc |
| `just check-network` | Prints the network bonus by number and distance, and checks that shared signals give each detector its own rate |
| `just check-tree` | Checks the tech tree's prerequisites, science packs, tiers of strain data, text, and ids against `techtree.md`, and how long era 1 takes to pay for |
| `just status` | Lists the unfinished technologies and parts with their `todo` lists. `just status todo`, `just status partial`, and `just status placeholder` filter by status, and `just status 1.13` shows one technology |
| `just calibrate-env` | Prints the exclusion distance of each factory noise source, and the lock-loss radius of blasts and launches |
| `just sprites` | Lists the animation cycle measured for each noisy machine at the data stage |
| `just render-art` | Renders the beam tube, chamber, and icon art in Blender, and rebuilds `graphics/` and `prototypes/sprite_data.lua`; takes about 10 minutes |
| `just render-bench` | Renders only the prototype's sprites and icons; takes about 3 minutes |
| `just render-lasers` | Renders the kilometre detector's laser and the era 3 laser with their icons in Blender, and rebuilds `graphics/entity/laser/` and `prototypes/laser_sprite_data.lua`; takes about a minute |
| `just package` | Builds `dist/gwifo_<version>.zip` without the docs, tests, or plan |
| `just log` | Shows gwifo lines and errors from the game's last log |
| `just lint-docs` | Lints `README.md` and `PLAN.md` with `harper-cli` |
| `just clean` | Deletes `.build/` and `dist/` |

`just test` builds a demo with 220-tube arms and waits for it to pump down, lock, and detect.
While its range is below 10 Mpc it must write basic data and detect nothing, and only the prologue may be visible.
It then researches every technology and checks four things.
The range must rise by more than 1000 times.
The range milestones up to Voyager, initial LIGO, and GW150914 must complete themselves.
The Cosmic Explorer milestone must not complete.
The noise plot must draw.
Then it tests the factory's noise.
Four electric drills 30 tiles from the vertex must raise the factory terms and cost range.
Four working labs in the same place must be the loudest source and cost range.
A train passing the east end station must be the loudest source and cost more than 10% of the range.
A 7 kg blast 40 tiles away must break lock.

The headless commands use their own profile in `.build/`, so they do not touch your saves, settings, or log.
`just screenshots` opens a Factorio window for about 30 seconds while it renders.
With the Steam copy, Steam quits the first window and relaunches the game, and the command waits for the relaunched game to finish.

## Layout

- `info.json`: mod metadata.
- `data.lua`, `data-updates.lua`, `prototypes/`: items, entities, recipes, and technologies. `data-updates.lua` lets labs accept strain data.
- `tech/` holds one file for each technology and milestone, by era, with its `todo` list and hooks. [tech/README.md](tech/README.md) describes the fields.
- `shared/techtree.lua` loads `tech/`, fills in the defaults, and works out a force's detector parameters.
- `parts/` holds one file for each part that a technology unlocks, most of them placeholders, and `shared/parts.lua` loads them. [parts/README.md](parts/README.md) describes the fields.
- `shared/detectors.lua`: the two classes of detector, their parts, and what those parts can take.
- `shared/strain_data.lua`: the three tiers of strain data, and how fast each arrives.
- `shared/network.lua`: the shared signals, and the bonus for detectors working together.
- `scripts/noise.lua`: the noise model, the BNS range, and the limiting term. It has no game calls, so it also runs under plain Lua.
- `scripts/plot.lua`: draws the noise curve on the hidden plot surface.
- `scripts/ground.lua`, `scripts/sources.lua`: the ground transfer function and every noise source's spectrum. Plain Lua, like the noise model.
- `scripts/environment.lua`: tracks the factory's noise sources and sums them at each detector.
- `scripts/demo_factory.lua`: builds the demo factory for `/gw-demo-factory`, drives its train, and starts and stops it for `/gw-factory`.
- `data-final-fixes.lua`: measures each machine's animation cycle and gives explosions a script trigger and a yield.
- `control.lua` wires the game's events to the modules in `scripts/`.
- `scripts/detector/` holds the detector runtime. `state.lua` keeps the registry, `geometry.lua` finds the arms, `envelope.lua` pumps the vacuum, `evaluate.lua` works out one detector, `observe.lua` records strain data and detections, `lamps.lua` lights the tubes, and `update.lua` runs it all once a second.
- `scripts/tech_runtime.lua` runs the tech tree in play, with reveals, completions, milestone triggers, and each technology's hooks. `scripts/parts_runtime.lua` does the same for parts.
- `scripts/gui/` holds the status panel and the vacuum panel.
- `scripts/sequence.lua` holds `/gw-next` and `/gw-event`, `scripts/commands.lua` the other console commands, `scripts/demos.lua` the demo builders, `scripts/remote.lua` the remote interface the tests use, and `scripts/tube_rules.lua` the rule that beam tubes run straight.
- `locale/en/gwifo.cfg` holds the English text, `locale/en/tech-<era>.cfg` each technology's name and description, and `locale/en/parts.cfg` the parts'.
- `graphics/`: the rendered sprites and icons. `prototypes/sprite_data.lua` gives each sprite's size and offset; `just render-art` writes both, so do not edit them by hand.
- `art/ham-chamber/ham_chamber.py`: the Blender model of the HAM chamber, its seismic isolation, and the beam tube, after Matichard et al. 2015 and `LIGO-D0901094`. It models only what the game shows, so the chamber's insides are left out, and renders every game sprite with its shadow, and the arm lamps with their glow. `make_sprites.py` cuts the renders into game sprites. The package leaves `art/` out.
- `art/laser/laser.py`: the Blender models of the lasers, one for each era. The argon-ion laser for era 1 covers one tile. The Mephisto for era 2 covers 2 by 2 tiles, and the high-power laser for era 3, a water-cooled design made up for the game, covers 3 by 3. The Mephisto follows the mechanical drawing in its datasheet. The script borrows the materials and render passes of `ham_chamber.py`. Only the Mephisto is in the game so far, on `gw-laser`.
- `tests/gwifo-test/`: the test harness, a separate mod used only by `just test`, `just test-max`, and `just screenshots`.
- `tests/gwifo-test-max/`: an empty marker mod that switches the test harness to 2000-tube arms.
- `tests/gwifo-test-factory/`: the demo-factory test, a separate mod used only by `just test-factory` and `just screenshots-factory`.
- `tests/gwifo-test-prototype/`: the prototype test, used only by `just test-prototype` and `just screenshots-prototype`.
- `tests/gwifo-test-network/`: the detector-array test, used only by `just test-network`.
- `tests/gwifo-test-sequence/`: the tech-tree test, used only by `just test-sequence`.
- `tests/status.lua`: the report behind `just status`.
- `tests/noise_calibration.lua`: the calibration script behind `just calibrate`.
- `tests/environment_calibration.lua`: the exclusion-distance table behind `just calibrate-env`.
- `tests/prototype_calibration.lua`, `tests/techtree_check.lua`, `tests/network_check.lua`: the scripts behind `just calibrate-prototype`, `just check-tree` and `just check-network`.
- `docs/environment.md`: the physics of the factory's noise, with references.
- `docs/paper/`: Weiss's paper, typeset (`weiss-1972-typeset-P720002-01.pdf`) and as the original 1972 scan (`weiss-1972-original-scan-P720002-00.pdf`).
- `docs/references/`: LIGO documents the mod draws on:
  - the white paper behind the tech tree (`LIGO-T2300411-instrument-science-white-paper-2024.pdf`);
  - the 1989 proposal to the National Science Foundation that founded LIGO, volume 1, "LIGO Science and Concepts" (`LIGO-M890001-ligo-proposal-1989-volume-1.pdf`);
  - Aston et al. 2012, "Update on Quadruple Suspension Design for Advanced LIGO" (`LIGO-P1200056-aston-2012-quadruple-suspension-design.pdf`);
  - the LIGO Scientific Collaboration 2015, "Advanced LIGO", arXiv:1411.4547 (`LIGO-P1400177-advanced-ligo-2015-arXiv-1411.4547.pdf`).
- `docs/images/`: the screenshots in this README, made by `just screenshots` and `just screenshots-factory`.
- `PLAN.md`: the project plan.

## Known limitations

- No one has opened the status panel in the game yet. The screenshots show that the plot surface renders, but not the panel's camera element.
- The kilometre detector's laser and data recorder still use placeholder art.
- The sprites use the base game's projection, an orthographic camera 45 degrees down, matched by eye to the storage tank and pipe sprites rather than to a published camera setup. A north-south tube tile is therefore modelled sqrt(2) times as long as an east-west one.
- The factory-noise amplitudes are anchored to vibration standards, but the machine-to-ground coupling, the nests, and the lock-loss threshold are game choices that need playtesting.
- Many technologies are not finished, and most of the parts they unlock are placeholders that do nothing. `just status` lists them.
- Technologies and parts borrow base-game icons until they have their own art. Each place is marked `TODO(art)`.
- The beam tube is a pipe with its own connection category, so it never joins a fluid network. The chambers are containers with no fluid box, so a tube next to a chamber draws as an end piece with a blind flange.
- The script scans every arm again once a second, which takes 4000 lookups a second for a Cosmic Explorer detector.
