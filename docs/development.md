# Developing the mod

The project commands and the layout of the code.
[AGENTS.md](../AGENTS.md) describes how the project is worked on.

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
| `just test-bars` | Runs `tests/gwifo-test-bars`, which builds two Weber bars 1000 tiles apart and checks that each writes data alone, that coincidence doubles it, that a running assembler beside a bar stops it, and that Independent bars slows them to a trickle |
| `just test-scenario` | Loads the prologue scenario headless with `--test-scenario` and checks that its steam plant, science line, labs, and furnaces run and that the player has the kit |
| `just play-prologue` | Links the mod and starts the prologue scenario in the game |
| `just test-factory` | Runs `tests/gwifo-test-factory`, which builds the demo factory and checks that every machine runs, its noise reaches the curve, and `/gw-factory off` removes it. It also builds the mirror factory and checks that it makes input test masses |
| `just test-kagra` | Runs `tests/gwifo-test-kagra`, which builds a KAGRA-type detector in tunnel and checks its drainage, its cooling within the heat budget, the iKAGRA and bKAGRA gates, an earthquake, and the rule for beam tubes on tunnel |
| `just test-network` | Runs `tests/gwifo-test-network`, which builds four detectors and checks that they share detections, that each one's bonus follows from its partners, that one out of lock does not count, that Advanced Virgo counts as a distant partner, and that gate valves keep the vacuum of a broken arm |
| `just test-gui` | Runs `tests/gwifo-test-gui`, which gives a headless game a player, opens every window, moves parts in and out of a chamber's slots, breaks the lock to see the graph of the last lock loss, and turns the network window's tabs |
| `just test-sequence` | Runs `tests/gwifo-test-sequence`, which checks that each era appears in turn, steps through every technology with `/gw-next`, completes milestones with `/gw-event`, lays out every part, and launches a gamma-ray burst monitor into orbit in a rocket |
| `just screenshots-factory` | Runs the demo-factory test with graphics and saves its screenshots to `.build/factory/write/script-output/gwifo-factory/` |
| `just screenshots-prototype` | Runs the prototype test, then saves pictures of a prototype to `.build/prototype/write/script-output/gwifo-prototype/` |
| `just screenshots-bars` | Runs the Weber bar test, then saves pictures of a working bar by day and by night to `.build/bars/write/script-output/gwifo-bars/` |
| `just screenshots-gui` | Runs the window test, then saves a picture of each window to `.build/gui/write/script-output/gwifo-gui/` |
| `just screenshots` | Runs the same test with graphics and saves screenshots of the noise plot and the demo to `.build/write/script-output/gwifo/` |
| `just calibrate` | Prints the BNS range and limiting noise of each step's reference detector, using plain Lua |
| `just calibrate-prototype` | Prints the prototype's pump-down time and range against arm length, and fails if one could ever reach 10 Mpc |
| `just check-network` | Prints the network bonus by number and distance, and checks that shared signals give each detector its own rate |
| `just check-tree` | Checks the tech tree's prerequisites, science packs, tiers of strain data, text, and ids against `techtree.md`, and how long era 1 takes to pay for |
| `just calibrate-env` | Prints the exclusion distance of each factory noise source, and the lock-loss radius of blasts and launches |
| `just sprites` | Lists the animation cycle measured for each noisy machine at the data stage |
| `just render-art` | Renders the beam tube, chamber, and icon art in Blender, and rebuilds `graphics/` and `prototypes/sprite_data.lua`; takes about 10 minutes |
| `just render-cryo` | Renders the cryogenic vertex chamber and end station, and rebuilds their sprites, icons and `prototypes/cryo_sprite_data.lua` |
| `just render-bench` | Renders only the prototype's sprites and icons; takes about 3 minutes |
| `just render-icons` | Renders the technology and strain data icons that `art/icons/icons.py` models into `graphics/technology/` and `graphics/icons/`, or only those named, such as `just render-icons gw-weber-bar`; takes about 5 seconds an icon |
| `just check-icons` | Checks every icon against the technology tree's red, yellow, tan and green slots at the size the game shows it, and draws them all on each colour in `.build/icon-check.png`. `just render-icons` runs it at the end |
| `just render-parts` | Renders the parts that `art/parts/` models into `graphics/parts/` and `prototypes/part_sprites/`, or only those named, such as `just render-parts weber_bar` |
| `just render-lasers` | Renders the kilometre detector's laser and the era 3 laser with their icons in Blender, and rebuilds `graphics/entity/laser/` and `prototypes/laser_sprite_data.lua`; takes about a minute |
| `just package` | Builds `dist/gwifo_<version>.zip` without the docs, tests, or plan |
| `just log` | Shows gwifo lines and errors from the game's last log |
| `just lint-docs` | Lints `README.md`, `AGENTS.md`, `docs/guide.md` and `docs/development.md` with `harper-cli` |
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
- `tech/` holds one file for each technology and milestone, by era, with its values and hooks. [tech/README.md](../tech/README.md) describes the fields.
- `shared/techtree.lua` loads `tech/`, fills in the defaults, and works out a force's detector parameters.
- `parts/` holds one file for each part that a technology unlocks, and `shared/parts.lua` loads them. [parts/README.md](../parts/README.md) describes the fields.
- `shared/components.lua`: the categories of component that go into chambers and lasers, and the items in each.
- `shared/detectors.lua`: the two classes of detector, their parts, and what those parts can take.
- `shared/strain_data.lua`: the three tiers of strain data, and how fast each arrives.
- `shared/network.lua`: the shared signals, and the bonus for detectors working together.
- `scripts/noise.lua`: the noise model, the BNS range, and the limiting term. It has no game calls, so it also runs under plain Lua.
- `scripts/plot.lua`: draws the noise curve on the hidden plot surface.
- `scripts/ground.lua`, `scripts/sources.lua`: the ground transfer function and every noise source's spectrum. Plain Lua, like the noise model.
- `scripts/environment.lua`: tracks the factory's noise sources and sums them at each detector.
- `scripts/weber_bars.lua`: the Weber bars of the prologue. It stops a bar while machines nearby shake the ground, adds the data a distant partner earns, and slows the bars once era 1 opens.
- `scripts/prologue_start.lua`: builds the prologue scenario's starter factory, a small base that makes automation science from ore: a steam plant on a lake, drills feeding furnaces, belts to a gear and a science assembler, and a belt past four labs. Everything has a fixed place; only the directions of pumps, boilers, engines and inserters are searched for, keeping the one that connects.
- `scenarios/prologue/`: the prologue scenario. Its `control.lua` calls `build_prologue_start`, gives the player a kit, and with `--test-arg check` checks the factory.
- `scripts/demo_factory.lua`: builds the demo factory for `/gw-demo-factory`, drives its train, and starts and stops it for `/gw-factory`.
- `scripts/mirror_factory.lua`: builds the mirror factory for `/gw-demo-mirrors`, a line that makes input test masses from rock, with the site helpers of `prologue_start.lua`.
- `data-final-fixes.lua`: measures each machine's animation cycle and gives explosions a script trigger and a yield.
- `control.lua` wires the game's events to the modules in `scripts/`.
- `scripts/detector/` holds the detector runtime. `state.lua` keeps the registry, `geometry.lua` finds the arms, `envelope.lua` pumps the vacuum, `evaluate.lua` works out one detector, `observe.lua` records strain data and detections, `lamps.lua` lights the tubes, and `update.lua` runs it all once a second. `fittings.lua` holds the parts that let research take effect, and `laser_bay.lua` the hidden inventory that each laser holds its squeezer in. `underground.lua` holds the tunnel, drainage, the KAGRA type and earthquakes, and `tunnel_tubes.lua` the beam tubes and pumps buried in tunnel and what they show on the ground. `cryogenics.lua` holds cold test masses, the cryogenic stations and their heat budget, `xylophone.lua` two detectors that share a site, and `breakdown.lua` what each kind of noise source costs a detector in range. `scripts/pulsar_timing.lua` times pulsars with radars (3.8).
- `scripts/tech_runtime.lua` runs the tech tree in play, with reveals, completions, milestone triggers, and each technology's hooks. `scripts/parts_runtime.lua` does the same for parts.
- `scripts/vacuum_forecast.lua` runs the vacuum model ahead on a copy, `scripts/detector/vacuum_outlook.lua` does so for a detector whose window is open, and `scripts/gui/vacuum_view.lua` shows it. `just calibrate-vacuum` checks the forecasts against the model run at the game's own pace.
- `scripts/catalogue.lua` keeps the events that each force has detected, which `scripts/gui/catalogue.lua` shows.
- `scripts/lock_alerts.lua` raises the alert when a detector loses lock.
- `scripts/survey.lua` is the seismic survey, which draws over the world and the map, and `scripts/siting.lua` works out how good a place is for a detector. `just calibrate-env` checks it against the whole noise curve.
- `scripts/gui/` holds the windows. `facility.lua` is the window of a vertex chamber, an end chamber or a laser: the inventory, the configuration pane, whose slots `slots.lua` defines, and for a vertex chamber the status pane (`status_panel.lua`, with the Environment view in `environment_view.lua`) and the dials (`tuning.lua`). `network_panel.lua` is the detector network, with the statistics (`observatory.lua`) as its second tab, and `widgets.lua` holds what they share. The vacuum panel is a window of its own. `prototypes/styles.lua` holds the styles and sprites they use. `scripts/stats.lua` keeps the statistics it draws (strain data, detections, and range) over six time scales, as the production statistics do.
- `scripts/sequence.lua` holds `/gw-next` and `/gw-event`, `scripts/commands.lua` the other console commands, `scripts/demos.lua` the demo builders, `scripts/remote.lua` the remote interface the tests use, and `scripts/tube_rules.lua` the rule that beam tubes run straight.
- `locale/en/gwifo.cfg` holds the English text, `locale/en/tech-<era>.cfg` each technology's name and description, and `locale/en/parts.cfg` the parts'.
- `graphics/`: the rendered sprites and icons. `prototypes/sprite_data.lua` gives each sprite's size and offset; `just render-art` writes both, so do not edit them by hand.
- `art/ham-chamber/ham_chamber.py`: the Blender model of the HAM chamber, its seismic isolation, and the beam tube, after Matichard et al. 2015 and `LIGO-D0901094`. It models only what the game shows, so the chamber's insides are left out, and renders every game sprite with its shadow, and the arm lamps with their glow. `make_sprites.py` cuts the renders into game sprites. The package leaves `art/` out.
- `art/laser/laser.py`: the Blender models of the lasers, one for each era. The argon-ion laser for era 1 covers one tile. The Mephisto, the Nd:YAG laser that 1.17 unlocks, covers 2 by 2 tiles, and the high-power laser for era 3, a water-cooled design made up for the game, covers 3 by 3. The Mephisto follows the mechanical drawing in its datasheet. The script borrows the materials and render passes of `ham_chamber.py`. Only the Mephisto is in the game so far, on `gw-laser`, which lights both the prototype and the kilometre detector.
- `art/parts/`: one Blender model for each part with art of its own, named after its file in `parts/`, such as `weber_bar.py`, the Weber bar after Weber's 1969 paper. Each has a `sprite` view and an `icon` view, or only an icon for a part that is never placed, or a `tubes` view and an icon for a beam tube, and borrows the materials and render passes of `ham_chamber.py`. `_kit.py` renders the views for the newer models, with the shapes of `art/icons/kit.py`. `data_recorder.py` models the kilometre detector's data recorder, which is not a part. Three scripts in plain Python draw the ground over a tunnel: `tunnel_ground.py` the rock, `tunnel_tube.py` the ridge over a buried tube, and `tunnel_pumps.py` the hatches of buried pumps.
- `art/icons/icons.py`: the Blender scenes for the prologue's and the strain data's icons, one function each, with those of eras 1 to 3 and the KAGRA track in `era1.py`, `era2.py`, `era3.py` and `kagra.py`, and the materials and shapes they share in `kit.py`. `finish_icons.py` trims each render, gives it the dark outline of `outline.py`, and scales it to the game's icon size. `check_icons.py` is `just check-icons`. `shortcut_icon.py` draws the detector network's shortcut button in plain Python.
- `tests/gwifo-test/`: the test harness, a separate mod used only by `just test`, `just test-max`, and `just screenshots`.
- `tests/gwifo-test-max/`: an empty marker mod that switches the test harness to 2000-tube arms.
- `tests/gwifo-test-factory/`: the demo-factory test, a separate mod used only by `just test-factory` and `just screenshots-factory`.
- `tests/gwifo-test-bars/`: the Weber bar test, used only by `just test-bars` and `just screenshots-bars`.
- `tests/gwifo-test-prototype/`: the prototype test, used only by `just test-prototype` and `just screenshots-prototype`.
- `tests/gwifo-test-gui/`: the test of the windows, used only by `just test-gui` and `just screenshots-gui`.
- `tests/gwifo-test-network/`: the detector-array test, used only by `just test-network`.
- `tests/gwifo-test-kagra/`: the KAGRA test, used only by `just test-kagra`.
- `tests/gwifo-test-sequence/`: the tech-tree test, used only by `just test-sequence`.
- `AGENTS.md`: how the project is worked on, for people and coding agents.
- `docs/guide.md` and `docs/development.md`: how the mod plays, and this document.
- `tests/noise_calibration.lua`: the calibration script behind `just calibrate`.
- `tests/environment_calibration.lua`: the exclusion-distance table behind `just calibrate-env`.
- `tests/prototype_calibration.lua`, `tests/techtree_check.lua`, `tests/network_check.lua`: the scripts behind `just calibrate-prototype`, `just check-tree` and `just check-network`.
- `docs/environment.md`: the physics of the factory's noise, with references.
- `docs/finesse-gwinc-feasibility.md`: a feasibility study of using pygwinc and Finesse to check the noise model and to generate its tables, with a comparison of the game's curves against pygwinc.
- `docs/paper/`: Weiss's paper, typeset (`weiss-1972-typeset-P720002-01.pdf`) and as the original 1972 scan (`weiss-1972-original-scan-P720002-00.pdf`).
- `docs/references/`: LIGO documents the mod draws on:
  - the white paper behind the tech tree (`LIGO-T2300411-instrument-science-white-paper-2024.pdf`);
  - the 1989 proposal to the National Science Foundation that founded LIGO, volume 1, "LIGO Science and Concepts" (`LIGO-M890001-ligo-proposal-1989-volume-1.pdf`);
  - Aston et al. 2012, "Update on Quadruple Suspension Design for Advanced LIGO" (`LIGO-P1200056-aston-2012-quadruple-suspension-design.pdf`);
  - the LIGO Scientific Collaboration 2015, "Advanced LIGO", arXiv:1411.4547 (`LIGO-P1400177-advanced-ligo-2015-arXiv-1411.4547.pdf`).
- `docs/images/`: the screenshots in this README, made by `just screenshots` and `just screenshots-factory`.
