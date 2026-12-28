# Playing the mod

How the mod plays, from the first prototype to the factory's noise.
[development.md](development.md) covers the project commands and the layout of the code.

## Try it

The mod needs Factorio 2.1 or later, base game only.
To install it without any tools, copy or symlink this folder into Factorio's mods folder as `gwifo`.
On macOS that folder is `~/Library/Application Support/factorio/mods`.

1. Run `just link`, or install the mod by hand as above, then start the game.
2. Start a new game with the mod enabled.
3. Type `/gw-demo` in the console.
   It builds a complete, powered interferometer beside you on open ground.
4. Open the vertex chamber, the large chamber on a hazard-striped deck at the corner of the L shape.
   Its window shows the parts inside, whether the detector holds lock, and its noise budget, and then detections start. The demo is built with its vacuum established, as if its arms had been pumped down and conditioned for a year, so it locks at once.

### The prologue scenario

To play era 0 from a small factory that already runs, run `just play-prologue`, or pick "gwifo: the prologue" from the game's scenarios.
A steam plant powers a line that makes automation science packs for four labs, an iron mine feeds three furnaces, and the labs start on "General relativity" at once.
You start with the parts for two Weber bars, poles, a car, and a spare steam plant for a second bar far away.
Biters are peaceful.
The prologue takes about 20 minutes, and ends when the first strain data opens era 1.

### Commands

`/gw-demo-prototype` builds the detector you start with, a small prototype with 10 m arms.
`/gw-demo-prototype 40` gives it 40 m arms.

`/gw-demo 200` builds 200-tube arms, which stand for the 4 km arms of LIGO.
Arms can be up to 2000 tubes long.

`/gw-demo-max` builds the most advanced detector.
It researches every gravitational-wave technology for your force and builds a Cosmic Explorer-class interferometer with 2000-tube (40 km) arms, so it needs open ground 2000 tiles to the east and south.
The detector locks after about a minute and reaches a BNS range of 6.3 Gpc, and all the milestones that its range can reach then complete themselves.
`/gw-demo-max 500` does the same with shorter arms.

`/gw-demo-kagra` builds a KAGRA-type detector with 150-tube (3 km) arms, as at Kamioka.
It researches the KAGRA track and the technologies it needs, and nothing else. It builds the detector with its arms buried in tunnel and drained, and with cryogenic stations above ground that hold sapphire test masses, cryostats, cryocoolers and Type-A towers.
It locks once the arms have pumped down and the cryocoolers have cooled the test masses, which takes about a minute.
`/gw-demo-kagra 50` does the same with shorter arms.

`/gw-demo-mirrors` builds a factory that makes input test masses from rock.
Drills dig stone, and grinding mills grind it into quartz sand and polishing compound.
A chemical plant fuses the sand into fused silica blanks, and an electric furnace anneals them. One polishing machine laps them flat and a second polishes them, scrapping one in five. A coating chamber coats them with sputtering targets from a second chemical plant.
Its first test mass reaches the chest after about a minute.
Infinity chests and pipes stand in for the iron, steel, petroleum gas and sulfuric acid.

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
`/gw-gallery parts` lays out the parts that later technologies unlock, and `/gw-gallery gw-cryostat` shows one part alone.
`/gw-next` researches the next technology or milestone in order and prints what it does, and `/gw-event` makes the detections that milestones wait for ([tech/README.md](../tech/README.md) lists both).
Without the commands, start with "General relativity", which needs only red science, and research your way to the Weber bar.
The Weber bar writes basic strain data slowly, and the first unit researches "Interferometric detection", which opens [the prototype](#the-prototype) era.
Build it at least 12 tiles from running machines, because it stops while they shake the ground near its 1660 Hz resonance, and its status names the loudest.
With "Coincidence between distant bars", a second bar 1000 tiles away doubles what both write, and a bar beside it adds a quarter.

![The corner of a demo interferometer with 220-tube arms, with pumps and substations along each arm](images/demo-site.jpg)

## The prototype

Era 1 is the prototype era: a small interferometer built by hand from 1x1 parts.

![A locked prototype with 10 m arms: the main chamber at the corner, an end chamber at the end of each arm, and a turbo pump beside each](images/prototype.jpg)

Five technologies unlock a complete prototype without strain data from an interferometer.
The Weber bar's first strain data researches "Interferometric detection".
"The Weiss report", "Argon-ion laser", "Phase modulation and the fringe lock", and "Pendulum suspension" follow for red and green science.

- **Main chamber.** Put a beam splitter and a photodetector inside.
- **Arms.** Two straight, perpendicular lines of at least 3 prototype beam tubes, each from a side of the main chamber to an end chamber. Each tile stands for 1 m. The two kinds of beam tube do not join.
- **End chambers.** Put a test mass in each.
- **Pumps.** Every chamber needs a powered prototype turbo pump touching it. Ion pumps are quieter, but only start once turbo pumps have brought the pressure below 1e-5 Torr.
- **Laser.** The argon-ion laser, or the Nd:YAG laser once it is researched, touching the main chamber on the side opposite an arm, powered, so that it shines through the beam splitter and straight down that arm. The argon-ion laser also needs cooling water. Click the laser to open its bay, and put a Pockels cell in it, which the fringe lock needs.
- **Data box.** Within 3 tiles of the main chamber.

A longer arm is more sensitive but slower to pump down, because the rubber seals let water in along the whole tube and the pumps reach it only from the ends.
`just calibrate-prototype` prints this:

| Arm | Time from air to lock | Range at first lock | Range with era 1's technology |
| --- | --- | --- | --- |
| 3 m | 1 minute | 0.012 kpc | 18 kpc |
| 10 m | 1.7 minutes | 0.033 kpc | 50 kpc |
| 40 m | 11 minutes | 0.12 kpc | 183 kpc |
| 100 m | 6.5 hours | 0.31 kpc | 433 kpc |
| 150 m | Never | None | None |

A prototype shares its upgrades with the kilometre detector, as far as its parts can use them.
Its mirrors are small, its tube is sealed with rubber and cannot be baked, and it has room for one table-top laser.
Even with every technology in the tree and a perfect vacuum, its range would stay below 3 Mpc, so it never detects anything.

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

The vertex chamber's status shows the detector's network bonus.
A detector that loses lock stops counting at once.
The bonus does not apply to the one-off data from the Crab pulsar.
These numbers are game choices.

## Building a kilometre interferometer

"Kilometre beam tube" and "The initial LIGO configuration", which follow "The LIGO and Virgo proposals" at the end of era 1, unlock the parts below.

The interferometer is a Michelson interferometer in vacuum, with its mirrors on seismic suspensions, as in Fig. 1 of Weiss's paper.
The script checks the layout once a second.

- **Vertex chamber.** Holds the beam splitter. Put a beam splitter, a photodetector, and up to 4 seismic isolation stacks inside. Later upgrades go in here too: the input and output mode cleaners, the high quantum efficiency InGaAs photodetector, and the filter cavities. Hover on a slot in the chamber's window to see whether your research asks for a part there.
- **Arms.** Two straight lines of at least 8 beam tubes. Each line starts at the middle of one side of the vertex chamber, and the two arms must be perpendicular. Beam tubes cannot be built into corners or T-junctions. They run about 3 m up on supports, so you can walk under them, but not drive under them or through a pump chamber. Each tile stands for 20 m of arm.
- **End stations.** One at the far end of each arm, centred on the tube. Put a test mass and seismic isolation stacks inside.

  ![The end station at the far end of the east arm, with the beam reaching it](images/end-station.jpg)

- **Pump chambers.** Build them into the arm, in line with the tubes: each is 2 tiles along the beam and 3 across, and must be turned so the tube runs through its middle. Each pumps the tube on both sides, and the pressure rises with distance from it. Start with turbo pumping stations, the only pump that starts from air, then research ion pumps, cryopumps, titanium sublimation pumps and getter pumps, and upgrade the chambers in place. Click a pump chamber or a beam tube to see the vacuum there: the pressure of each gas against the arm's mean, the pump's speed, saturation and power, the nearest pumps either side, and where it sits on the pressure profile. See [docs/vacuum.md](vacuum.md).
- **Laser.** Touching the vertex chamber in the middle of the side opposite an arm, powered, so that it shines through the beam splitter and straight down that arm. Click it for its window, which has a slot each for the Pockels cell, the frequency reference cavity and the laser servo that frequency stabilisation needs, and the squeezed-light source once you research squeezed-light injection.
- **Data recorder.** Within 3 tiles of the vertex chamber. Strain data arrives here.

The interferometer locks when every part is present, each arm's mean pressure along its tube is below 1e-6 Torr, and so is each test-mass chamber's.
Lamps on top of the beam tubes, one every 10 tubes and one at each end, show the state: steady green while the detector is locked, and flashing red while it is not.
If you break a tube, that arm vents to atmosphere and has to pump down again. Swapping one pump chamber for another does not vent it.

## The chamber windows

A vertex chamber opens a window with your inventory, a configuration pane and a status pane.
The windows of an end chamber and a laser have only the inventory and the configuration.

The configuration pane has a slot for each part the building takes, laid out as the real ones stand along the beam: the laser and the recycling mirror before the beam splitter, an input test mass towards each arm, and the photodetector at the dark port.
In a prototype, the slot towards each arm takes either a delay-line mirror, which folds the beam many times along the arm, or an input test mass, which makes the arm a cavity. Both arms need the same kind.
Hover on a slot to see which part it is for, and why. Each component's own tooltip names its category, such as end test masses.
A slot's colour says how much it matters:

- Red is empty, and the detector cannot lock without it.
- Green is required, and filled.
- Grey is optional.

Click a slot to take its part out, or to fit the one in your hand or your inventory. SHIFT and a click moves a part straight between the chamber and your inventory.
The name at the top of the pane, and the tuning dials under it, can be changed there too.

The status pane shows the lock and when it was last lost, the noise budget and the figures that sum the detector up. Hover on a figure, or on a problem, for the whole explanation.

When a detector loses lock, the game raises an alert with the reason, as it does for a building under attack; click it to go there. The alert stands until the detector locks again, or for five minutes, and a player who has that detector's window open does not get it.

"Noise", "Environment" and "Vacuum" choose what the pane shows under the lock.
The vacuum view gives the pressure in each arm and in the worst chamber, the gas there is most of, and what will become of it with the pumps you have: when it will be low enough to lock, or that it will still be too high in an hour and what to do about it. "Map" shows you the worst place, or a pump that is not pumping.
A vacuum problem in the list of problems says how long is left too.

## The noise curve

The status pane plots strain noise against frequency from 1 Hz to 5 kHz, with one line for each noise source and a white line for the total.
Hover on a line to see its name, or press "Legend" for a box beside the window that lists them all, which you can move.
The button beside it changes the plot between the noise now and the noise when the detector last lost lock, and names the one it changes to.
Its axes are the same for every detector, from 1e-26 to 1e-14 per root hertz, so a prototype's curve and a third-generation detector's can be compared at a glance.
When a part goes into the detector or comes out, the old total stays on the plot for ten minutes as a dashed grey line, with its range, so that what the part did can be seen.
The thermal and radiation-pressure lines appear once you research "Thermal noise theory" and "Quantum noise of an interferometer"; until then they count only in the total.
The game draws the plot with its rendering API on a hidden surface and shows it in the window through a camera element, because Factorio's GUI has no chart widget.

## Observatory statistics

The statistics tab of the network window, which ALT+H opens, graphs your observatory over time, as the production statistics do for items.
It shows the strain data written, the detections made by each source, and each detector's range.
Its buttons pick a span from 1 minute to 250 hours.
Clear the tick beside a line in the list to hide it.

## Detector network

The network window, which the network button on the shortcut bar and ALT+N open, has tabs for the detectors, the statistics and the catalogue of events.
The first lists every detector you have built, with whether it holds lock, its range, its network bonus, and how many partners it has.
A map beside the list shows your detectors on the current surface, with a line between each pair of partners that is thicker for a larger credit.

Each detector takes the name of a real facility when it is built.
The catalogue lists the last 500 signals you have detected, the newest first: the source, the signal-to-noise ratio, the masses of the two objects, and which detectors heard it.
Events are named as real ones are, by date and time, so GW014_0341 came on day 14 of your game at 03:41.
"Highlights" shows the ones it keeps for good: your first, the loudest of each kind, and those with an object in a mass gap.

To rename a detector, type a new name in the network window or at the top of its vertex chamber's configuration, and clear the name to go back to the one it was given.

![Noise curve of a 4.4 km detector with every technology researched](images/noise-plot.png)

| Term | Colour | Shape | Source | What reduces it |
| --- | --- | --- | --- | --- |
| Quantum shot noise | Purple | Flat, rising above the signal's pole | Weiss 5.1; Kimble et al. 2001; Buonanno and Chen 2001 | Laser power, better mirrors, optical gain, signal recycling, photodetector efficiency, squeezing |
| Radiation pressure | Lilac | `1/f^2` | Weiss 5.4; Kimble et al. 2001 | Heavier test masses, frequency-dependent squeezing |
| Seismic | Brown | `1/f^2`, times a pendulum's transfer function for each isolation stage, which rings at 1 Hz and falls as `1/f^2` above it | Weiss 5.5; Saulson 1994 | Isolation stages, active isolation |
| Newtonian (gravity gradients) | Green | `1/f^4` | Weiss 5.8, white paper INS-1.6 | Newtonian noise subtraction only |
| Suspension thermal | Blue | `f^-2.5` | Weiss 5.3; Saulson 1990 | Fused-silica and silicon suspensions, heavier and colder masses |
| Coating thermal | Red | `f^-0.5` | White paper INS-3 | Better coatings, lower temperature |
| Residual gas | Yellow | Flat, falling above a few kHz | LIGO-M890001 eq. B.35 | More and better pump chambers, bakeout, low-hydrogen steel |
| Gas damping | Ochre | `1/f^2` | Cavalleri et al. 2009 | Lower pressure in the test-mass chambers |
| Laser frequency | Cyan | Flat | Weiss 5.2 | Equal arm lengths, laser stabilisation, balanced homodyne readout |
| Scattered light | Orange | `1/f^2`, grows with arm power; the factory's low-frequency ground motion extends it up to `2 v / lambda` | White paper INS-2.2; Ottaway et al. 2012 | Baffles, 2 micron laser, a quieter factory |
| Factory, through the ground | Tan | The factory's ground motion, times a pendulum's transfer function for each isolation stage | Weiss 5.5 | Distance, isolation stages, active isolation |
| Factory, through gravity | Light green | The factory's ground motion times the Newtonian coupling, plus passing trains' pull | Weiss 5.8, white paper INS-1.6 | Distance, Newtonian noise subtraction |

From the curve, the script computes the binary neutron star (BNS) range, the distance at which the detector could see a merger of two neutron stars.
It uses the standard inspiral integral of `f^(-7/3) / h(f)^2`.
The detection rate is proportional to the volume of space surveyed, so it goes as the range cubed, up to 1 detection a second.
The panel also names the term that limits the detector where it is most sensitive, so that you know which upgrade will help.

The constants in `scripts/noise.lua` are calibrated against the white paper.
`just calibrate` prints the result for the reference detector of each step of the tree.

| Reference detector | Model BNS range | White paper |
| --- | --- | --- |
| Kilometre tube before any upgrade, 27 tiles | 1.6 kpc | None |
| Era 1 technology, 200 tiles | 18 Mpc | None; initial LIGO reached about 15 Mpc |
| Advanced LIGO, 200 tiles | 173 Mpc (set to match) | 173 Mpc, limited by coating noise in mid-band |
| A+, 200 tiles | 295 Mpc | 325 Mpc |
| LIGO Voyager, 200 tiles | 998 Mpc | 1100 Mpc |
| Cosmic Explorer, 2000 tiles | 10.6 Gpc | None; a work in progress, too sensitive by a factor of 2.7 against pygwinc |

## Tech tree

The tech tree follows [techtree.md](../techtree.md), which gives each technology's history and sources.
It has 109 technologies and 18 milestones in five parts.

| Era | From and to | Science | Revealed by |
| --- | --- | --- | --- |
| 0, prologue | General relativity to cryogenic Weber bars | Red, and basic data from the Weber bar | Visible from the start |
| 1, prototypes | Interferometric detection to the LIGO and Virgo proposals | Red, green, basic data | Interferometric detection |
| 2, kilometre detectors | Initial LIGO to LIGO Voyager | Red to yellow, then basic, intermediate, and cosmological data | The LIGO and Virgo proposals |
| KAGRA | TAMA300 to KAGRA's upgrades, underground and cryogenic | Red to blue, with basic and intermediate data | The LIGO and Virgo proposals |
| 3, third generation | Cosmic Explorer, the Einstein Telescope, and LISA | Red to white, cosmological data | The LIGO and Virgo proposals |

Each technology changes the detector, unlocks parts, or gives a factory-wide reward, such as lab speed, lab productivity, mining productivity, or robot speed.
[tech/README.md](../tech/README.md) explains how a technology is written.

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

A detection gives 1 unit of strain data, plus 1 more for every 16 of signal-to-noise ratio (SNR), counted as a detector of 25 Mpc would hear it. A longer range hears each signal louder, but gets no more data for it: it earns a better kind of data instead.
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
"Environment" above the noise curve lists what shakes the detector: each kind of machine, train or blast, its share of the ground noise, where the loudest one stands, and the range you would gain if that kind fell silent. The costliest comes first, and "Map" shows you the loudest one.
The seismic survey helps you choose where to build. It shows only the ground within 64 tiles of a geophone, which the Weiss report unlocks, so place geophones where you might build. A kilometre detector needs one near each of its three stations.
It is an option of the map view: with the map open, click the button at the top left, or press ALT+V. It colours the ground round your geophones by how much of its range a detector would keep with a chamber there, from teal for quiet to dark red for loud. Its window says what share of the range each colour stands for.
Holding a vertex chamber turns it on too, in the world as well as on the map, for that class of detector until you put the chamber away.
It assumes all of your research and arms as long as your longest, and it hears trains only as they pass, so leave it on for a few minutes with the map on that surface. The end stations hear the ground where they stand too, so look for three quiet places.
Hover on the ground motion for a summary, and `/gw-env` shows how many sources the detectors are tracking.
`just calibrate-env` prints how far each source must be from an end station to cost under 1% or 10% of the range: for Advanced LIGO, about 90 tiles for one assembling machine, 290 for a steam turbine, and 900 for a fast train.
[docs/environment.md](environment.md) sets out the physics, its sources, and which numbers are game choices.

### Demo factory

`/gw-demo-factory` builds a small factory inside the L of a demo detector, between 20 and 70 tiles from the vertex chamber.
It has six assembling machines, two of them with speed or productivity modules, four burner furnaces, three electric and two burner mining drills, and a boiler with two steam engines.
A locomotive with two loaded wagons shuttles at 65 km/h along a track 53 tiles south of the east arm.
Infinity chests feed every machine and empty every output, and an infinity pipe supplies the boiler's water, so the factory runs without a supply chain.
These are cheat entities from the base game, so use the demo only to look at the noise.

![The demo factory inside the L of the detector, with the train on its track at the bottom](images/factory.jpg)

With every technology researched and the factory running, the detector reaches 579 Mpc.
The factory's ground motion (tan) and gravity (light green) rise above the detector's own noise between 5 and 40 Hz, and the train is the loudest source.

![Noise curve with the demo factory running: the tan and light green factory terms set the total below 40 Hz](images/noise-plot-factory-on.png)

With `/gw-factory off`, the factory's terms leave the curve at the next update and the range rises to 1015 Mpc.

![Noise curve with the demo factory stopped: the detector's own terms only](images/noise-plot-factory-off.png)

Biter nests near the detector add noise of their own, so the demo's range depends on where you build it.

## Known limitations

- The kilometre detector's laser and data recorder still use placeholder art.
- The sprites use the base game's projection, an orthographic camera 45 degrees down, matched by eye to the storage tank and pipe sprites rather than to a published camera setup. A north-south tube tile is therefore modelled sqrt(2) times as long as an east-west one.
- The factory-noise amplitudes are anchored to vibration standards, but the machine-to-ground coupling, the nests, and the lock-loss threshold are game choices that need playtesting.
- The beam tube is a pipe with its own connection category, so it never joins a fluid network. The chambers are containers with no fluid box, so a tube next to a chamber draws as an end piece with a blind flange.
- The script scans every arm again once a second, which takes 4000 lookups a second for a Cosmic Explorer detector.
