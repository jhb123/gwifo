# Gravitational Wave Interferometer (gwifo)

A Factorio 2.1 mod in which you build a laser-interferometric gravitational-wave detector from separate parts and research upgrades with the data it records.

The design follows Rainer Weiss, "Electromagnetically Coupled Broadband Gravitational Antenna", MIT Research Laboratory of Electronics Quarterly Progress Report No. 105 (1972), LIGO document [P720002](https://dcc.ligo.org/LIGO-P720002/public).
Copies of the paper are in `docs/paper/`.

This is a proof of concept (PoC).
The art is tinted base-game sprites, and the physics is a simplified noise model.
`PLAN.md` describes the full project.

## Try it

1. Run `just link` to symlink this folder into Factorio's mods folder, then start the game.
2. Start a new game with the mod enabled.
3. Type `/gw-demo` in the console.
   It builds a complete, powered interferometer beside you on open ground.
4. Open the vertex chamber (the green chest at the corner of the L) to see the status panel.
   The arms pump down from atmosphere and lock after 65 seconds, and then detections start.

`/gw-demo 60` builds 60-tube arms instead of 24.
`/gw-kit` gives you one interferometer's worth of parts to build by hand.

Without the commands, research "Laser interferometric gravitational antenna" with red and green science to unlock the recipes.

## Building an interferometer

The interferometer is a Michelson interferometer in vacuum, with its mirrors on seismic suspensions, as in Fig. 1 of the paper.
The script checks the layout once a second.

- **Vertex chamber.** Holds the beam splitter. Put a beam splitter, a photodetector, and one or more seismic isolation stacks inside.
- **Arms.** Two straight lines of at least 8 beam tubes. Each line starts at the middle of one side of the vertex chamber, and the two arms must be perpendicular.
- **End stations.** One at the far end of each arm, centred on the tube. Put a test mass and seismic isolation stacks inside.
- **Vacuum pumps.** Place them beside the tubes, within 2 tiles. They need power. More pumps pump down faster and reach a lower pressure.
- **Laser.** Within 3 tiles of the vertex chamber, powered.
- **Data recorder.** Within 3 tiles of the vertex chamber. Detections put strain data here.

The interferometer locks when every part is present and both arms are below 1e-6 Torr.
While it is locked, a green beam runs down each arm.
If you break a tube, that arm vents to atmosphere and has to pump down again.

## How the physics maps to the game

The status panel shows a noise budget with one term for each noise source in section 5 of the paper.
The total noise, divided by the mean arm length, gives the strain noise.
The detection rate is proportional to the volume of space surveyed, which goes as one over the strain noise cubed, so doubling the arm length gives 8 times the detections.

| Term | Paper | What reduces it in the game |
| --- | --- | --- |
| Laser shot noise | 5.1 | More delay-line passes, more laser power |
| Laser frequency noise | 5.2 | Equal arm lengths |
| Thermal noise | 5.3 | Fixed floor in the PoC |
| Seismic noise | 5.5 | More isolation stages in series |
| Residual gas | 5.6 | Lower pressure |

Delay-line passes reduce shot noise but not seismic noise, because each pass also picks up the mirror's motion.
An upgrade only helps if it reduces the term that is limiting the detector, and the panel names that term.

## Technology and rewards

Every technology after the first costs strain data as well as red and green science.
Each one improves the interferometer and gives a factory-wide reward.

| Technology | Interferometer effect | Reward |
| --- | --- | --- |
| Laser interferometric gravitational antenna | Unlocks all parts | None |
| Multipass delay lines 1 to 3 | 4, 16, then 64 passes | Lab speed +10%, +15%, +20% |
| Multistage seismic isolation 1 and 2 | 2, then 3 usable stages | Mining productivity +10%, +15% |
| Ultrahigh vacuum | Pressure floor divided by 10, pumps twice as fast | Lab productivity +10% |
| High-power laser | Laser goes from 0.5 W to 2 W | Character mining speed +50% |
| Crab pulsar search | Continuous-wave search for the Crab pulsar | Lab productivity +20%, mining productivity +20% |

A detection gives 1 strain data, plus 1 more for every 16 of signal-to-noise ratio (SNR).
Detecting the Crab pulsar gives 50.

## Project commands

The `justfile` holds the project commands.
Run `just` to list them.

| Command | What it does |
| --- | --- |
| `just link` | Symlinks this folder into the game's mods folder |
| `just unlink` | Removes that symlink |
| `just play` | Starts Factorio through Steam |
| `just check` | Loads the mod in a headless game in `.build/`, which checks every prototype and `on_init` |
| `just test` | Runs `tests/gwifo-test`, a headless test that builds the demo, waits for lock and detections, researches every upgrade, and checks that the strain noise falls by more than 5 times |
| `just package` | Builds `dist/gwifo_<version>.zip` without the docs, tests, or plan |
| `just log` | Shows gwifo lines and errors from the game's last log |
| `just lint-docs` | Lints `README.md` and `PLAN.md` with `harper-cli` |
| `just clean` | Deletes `.build/` and `dist/` |

The headless commands use their own profile in `.build/`, so they do not touch your saves, settings, or log.
Set `FACTORIO_BIN` or `FACTORIO_USER_DATA` if the game is not in the default Steam location on macOS.

## Layout

- `info.json`: mod metadata.
- `data.lua`, `data-updates.lua`, `prototypes/`: items, entities, recipes, and technologies. `data-updates.lua` lets labs accept strain data.
- `control.lua`: arm detection, vacuum, the noise budget, detections, the status panel, and the `/gw-demo` and `/gw-kit` commands.
- `locale/en/gwifo.cfg`: English text.
- `tests/gwifo-test/`: the headless test harness, a separate mod used only by `just test`.
- `docs/paper/`: the typeset paper (`weiss-1972-typeset-P720002-01.pdf`) and the original 1972 scan (`weiss-1972-original-scan-P720002-00.pdf`), from the LIGO document archive.
- `PLAN.md`: the project plan.

## Known limitations

- The status panel has not been tested by a person in the game yet. The headless test cannot open a GUI.
- All art is placeholder.
- The beam tube is a pipe with its own connection category, so it draws pipe joints but never joins a fluid network.
- The script scans every arm again once a second. That is enough for a few interferometers but will need caching for many.
