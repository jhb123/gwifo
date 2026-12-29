# How this project is worked on

gwifo is a Factorio 2.1 mod about gravitational-wave detectors, written in Lua.
This file is for the people and the coding agents who work on it.
[docs/development.md](docs/development.md) lists every project command and the layout of the code.

## Where things are

| Where | What it holds |
| --- | --- |
| `tech/<era>/<name>.lua` | One file for each technology and milestone, with its values and hooks. [tech/README.md](tech/README.md) describes the fields |
| `parts/<name>.lua` | One file for each part that a technology unlocks. [parts/README.md](parts/README.md) describes the fields |
| [techtree.md](techtree.md) | The history, the design, and the sources of every technology, by its id, such as `1.13` |
| [mechanics.md](mechanics.md) | The design of each mechanic, and what is still open |

## Making a change

1. Read the file you are changing, and the section of `techtree.md` or `mechanics.md` that describes it.
2. Make the change. A technology's own behaviour goes in its hooks (`on_researched`, `on_update`, `on_detection`, `condition`), and shared behaviour goes in `scripts/`.
3. Update `techtree.md` or `mechanics.md` if the game now does something different.
4. Run the checks below.

In a game, `/gw-next 1.13` researches 1.13 and everything before it, and `/gw-event` makes the detections that milestones wait for.

## Checks

| Changed | Run |
| --- | --- |
| Any technology or part | `just check-tree` |
| The noise model, detector parameters or tech values | `just calibrate`, `just calibrate-prototype` and `just check-tree` |
| Anything in the data stage (`data*.lua`, `prototypes/`) | `just check` |
| Anything in the control stage (`control.lua`, `scripts/`, hooks) | `just check`, `just test` and `just test-sequence` |
| Prototypes, networks, the demo factory, the Weber bars, the KAGRA track, or the prologue scenario | Also `just test-prototype`, `just test-network`, `just test-factory`, `just test-bars`, `just test-kagra`, or `just test-scenario` |
| Any window (`scripts/gui/`, `prototypes/styles.lua`) | Also `just test-gui`, then `just screenshots-gui`, and look at the pictures |
| Any art: `art/`, `graphics/`, or a part's `graphics` | `just check-icons`, and look at `.build/icon-check.png`; `just test`, which checks the gallery |
| Documentation | `just lint-docs` |

The plain-Lua checks take seconds.
The headless game tests take from one to ten minutes each and use their own profile in `.build/`.

## Conventions

- Factorio 2.1 differs from 2.0 in places. For example, a recipe takes `categories = {...}`, not `category`. Run `just check` after any data-stage change.
- Keep the names of technologies and items that saves already use. A rename or a removal needs a migration in `migrations/`.
- Every part, technology and entity has art of its own, with no tinted base-game sprites; `prototypes/parts.lua` stops the data stage if a part has none. The art is modelled in Blender scripts under `art/`: a part's model in `art/parts/<file>.py` (`just render-parts`), and the icons of technologies and strain data in `art/icons/icons.py` and the module for each era beside it (`just render-icons`). Look at every render before committing it.
- Every icon must stand out on the red, yellow, tan and green slots that the technology tree draws it on. `just check-icons` measures each icon at the size the game shows it and fails if too much of it blends into a slot, and it draws every icon on each colour in `.build/icon-check.png` for a look by eye. Thin lines vanish at 64 px, so draw them thick; `finish_icons.py` and `make_sprites.py` give every icon a dark outline.
- Every entity with art of its own appears in `/gw-gallery`. A part with `graphics` joins its last row by itself, and `just test` fails if one is missing. Any other entity with art is added to `scripts/gallery.lua` by hand.
- A building's collision box stops short of its footprint, and the player can walk up to it, so a model keeps everything that stands up inside the collision box, as base-game buildings do. The game draws the whole building over a player who stands beside its north half, so tall parts also keep clear of its east and west sides, and the sprite has no plinth or floor, which would cover the feet of a player at its north edge. `check_footprint` in `art/parts/weber_bar.py` stops a render that breaks this.
- Write in British English, in plain sentences, and lint documentation with `just lint-docs`.
- Commit on a branch, never on `main`, with a subject line in the imperative.
