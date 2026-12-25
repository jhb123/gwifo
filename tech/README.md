# Technologies

Each technology and milestone of [techtree.md](../techtree.md) has one file in this folder, under the folder of its era (`era0`, `era1`, `era2`, `era3`, and `kagra`).
`index.lua` lists the files in the order of `techtree.md`.
`shared/techtree.lua` loads them and fills in the defaults.
The data stage builds a technology prototype from each file (`prototypes/technology.lua`).
The control stage runs their hooks and milestones (`scripts/tech_runtime.lua`).

A file returns one table.
Its header names the section of `techtree.md` that describes the technology, with its history and sources.

## Working on a technology

1. Pick a task from [TODO.md](../TODO.md), or run `just status 1.13` to see one technology's tasks.
2. Open the technology's file and read its `todo` list.
3. Write the game effect in the file's hooks, or in the module the `todo` list names.
4. Move each `todo` line to `done` as you finish it, set `status` to `"done"` once the list is empty, and run `just todo` to update `TODO.md` and the progress in the README.
5. Start a game and run `/gw-next 1.13` to research the technology and everything before it. `/gw-next` prints the technology's `todo` list as it researches it.
6. Run `just check-tree` and `just test-sequence`.

To add a technology, write its file, add its line to `index.lua`, and add its name and description to `locale/en/tech-<era>.cfg`.
`just check-tree` fails if a technology has no text, if a prerequisite does not exist, or if an id is missing from the tables of `techtree.md`.

## Fields

| Field | Meaning |
| --- | --- |
| `id` | The id in `techtree.md`, such as `"1.13"`, `"M2.3"` or `"K.7"` |
| `name` | The prototype name. Names that existed before 0.3.0 keep their old spelling, so that saves keep their research |
| `era` | `0`, `1`, `2`, `3`, or `"K"` for the KAGRA track |
| `strand`, `priority` | The strand and priority columns of `techtree.md`, kept for reference |
| `status` | `"done"`, `"partial"` (some of the effect is in the game), or `"todo"` (none of it is). A technology that is not done says so in its description |
| `icon` | A base-game technology icon to borrow, marked `TODO(art)`, until the technology has an icon of its own. Leave it out once `art/icons/icons.py`, or the module for its era beside it, models the icon and `just render-icons` has rendered it to `graphics/technology/` |
| `prerequisites` | Technology names. Names without the `gw-` prefix are base-game technologies, such as `chemical-science-pack` |
| `count`, `time` | Research units, and seconds per unit. `time` defaults to 15 for technologies that cost no strain data and 30 for the rest |
| `packs` | How many of the base game's science packs each unit costs, from red (1) to white (6). The era sets the default |
| `data` | The strain data each unit costs, `"basic"`, `"intermediate"`, `"cosmological"`, or `false` for none. The era sets the default |
| `data_per_unit` | How many units of strain data each research unit costs. Defaults to 1 |
| `detector` | Detector parameters, such as `{finesse = 150}`. A force uses the best value among its researched technologies, by the rules in `shared/techtree.lua` (`BETTER` and `RANKS`) |
| `class_detector` | Detector parameters for one class of detector only, such as `{kagra = {temperature = 20}}` |
| `reveals` | Noise terms the noise curve shows once this technology is researched, such as `{"newtonian"}` |
| `recipes` | Recipes the technology unlocks. A part of `parts/` has a recipe of the same name |
| `rewards` | Factory-wide Factorio effects, such as `{type = "laboratory-speed", modifier = 0.1}` |
| `effects` | Raw Factorio technology effects, for anything the other fields do not cover |
| `completes` | Technologies that researching this one also completes. The KAGRA track uses it where it converges with eras 2 and 3 |
| `hidden_until` | The technology whose research reveals this one. The era sets the default (`shared/techtree.lua`, `ERAS`). `false` means visible from the start |
| `research_trigger` | A Factorio research trigger in place of science packs. Interferometric detection (1.1) uses it, so that crafting the first unit of basic strain data researches it |
| `levels` | A technology in levels. Each entry is a table of fields that override the file's own, and must give its own `name`. The levels share the file's name and description |
| `factoriopedia` | `true` to give the technology its own Factoriopedia text, from the `[gw-factoriopedia]` section of `locale/en/tech-<era>.cfg` |
| `tip` | `true` to add a Tips and Tricks entry, unlocked when the technology is researched, that shows its Factoriopedia text (`prototypes/tips.lua`). Needs `factoriopedia` |
| `tip_image` | A picture for the Tips and Tricks entry, such as `"graphics/tips/chirp.png"`, drawn by a script in `art/tips/` |
| `todo` | What is still to do, one line each. `TODO.md` shows each line with ❌, and `just status` and `/gw-next` print them |
| `done` | Tasks that are finished, moved here from `todo`. `TODO.md` shows each line with ✅ |

## Milestones

A milestone has a `trigger` and no cost.
`scripts/tech_runtime.lua` checks every trigger once a second and completes a milestone whose prerequisites are researched and whose trigger is met.
A trigger may hold several conditions, all of which must hold.

| Trigger | Met when |
| --- | --- |
| `range = 15` | A locked detector of the force reaches a binary neutron star range of 15 Mpc |
| `prototype_lock = 600` | A prototype holds lock for 600 seconds |
| `basic_data = 100` | The force has recorded 100 units of basic strain data |
| `first_detection = "bbh"` | The force has detected a source of that kind (`bbh`, `bns`, `nsbh`, or `burst`) |
| `detections = {bns = 2}` | The force has made that many detections of each kind |
| `snr = {bbh = 80}` | A detection of that kind reached that signal-to-noise ratio |
| `heard_by = 3` | One signal was heard by that many detectors at once |
| `bns_with_grb = true` | A binary neutron star was detected while a gamma-ray burst monitor was in orbit |
| `crab = true` | The Crab pulsar search has finished |
| `custom = true` | The file's `condition` hook returns true |

## Hooks

A file may define these functions.
They run in the control stage only.

| Hook | When it runs |
| --- | --- |
| `on_researched(force)` | After the technology is researched, by a lab, a script, or `/gw-next` |
| `on_update(force, ctx)` | Once a second while the technology is researched. `ctx.best_range` is the best range of the force's locked detectors in Mpc, `ctx.best_lock` the longest a prototype has held lock in seconds, and `ctx.stats` the force's detection statistics |
| `on_detection(force, detection)` | After each detection while the technology is researched. `detection` holds `source`, `snr`, `heard_by`, `detector` (the loudest, or nil for one made by `/gw-event`), and `record(amount)`, which writes extra strain data at that detector |
| `condition(force, ctx)` | For a milestone with a `custom` trigger. Returns true when the milestone is met |

Numerical relativity (`era2/numerical_relativity.lua`) is a working example of `on_detection`.
Keep any state a hook needs in `storage`, because the files are loaded again each time a save loads.

## Stepping through the tree

`/gw-next` researches the next technology or milestone in order, prerequisites first and otherwise in the order of `index.lua`.
Each step runs everything that research runs in play, which includes reveals, completions, and `on_researched`.

| Command | What it does |
| --- | --- |
| `/gw-next` | Researches the next technology |
| `/gw-next 5` | Researches the next five |
| `/gw-next 1.13` | Researches 1.13 and everything before it. A name works too, with or without `gw-` |
| `/gw-next list` | Shows how far the force has got, and the next ten |
| `/gw-next reset` | Forgets every technology of the mod |
| `/gw-event detection bbh 90 3` | Makes a binary black hole detection at SNR 90, heard by three detectors |
| `/gw-event grb` | Puts a gamma-ray burst monitor in orbit, for GW170817 |
| `/gw-event crab` | Finishes the Crab pulsar search |

`/gw-next` researches milestones as it reaches them.
To see a milestone complete from its trigger, stop before it, then build a detector or use `/gw-event`.
