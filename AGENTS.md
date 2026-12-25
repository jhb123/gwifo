# How this project is worked on

gwifo is a Factorio 2.1 mod about gravitational-wave detectors, written in Lua.
This file is for the people and the coding agents who work on it.
[docs/development.md](docs/development.md) lists every project command and the layout of the code.

## Where the work is

[TODO.md](TODO.md) is a checklist of the whole mod, with ✅ for what is in the game and ❌ for what is not.
`just todo` generates it, with the progress line in [README.md](README.md), from three sources.

| Source | What it holds |
| --- | --- |
| `tech/<era>/<name>.lua` | One file for each technology and milestone, with its `status` (`done`, `partial` or `todo`), its `todo` list, and its `done` list. [tech/README.md](tech/README.md) describes the fields |
| `parts/<name>.lua` | One file for each part that a technology unlocks, with its `status` (`working`, `partial` or `placeholder`), its `todo` list, and its `done` list. [parts/README.md](parts/README.md) describes the fields |
| `TODO(<kind>)` comments in the code | Work found in the code, such as `TODO(game)`, `TODO(balance)` and `TODO(art)` |

Never edit `TODO.md`, or the README between `<!-- progress -->` and `<!-- /progress -->`, by hand, because `just todo` overwrites both.

[techtree.md](techtree.md) gives the history, the design, and the sources of every technology, by its id, such as `1.13`.
[mechanics.md](mechanics.md) gives the design of each mechanic and what is still open.

## Doing a task

1. Pick a task from `TODO.md`. It names the file that holds it.
2. Read that file, and the section of `techtree.md` its header names.
3. Make the change. A technology's own behaviour goes in its hooks (`on_researched`, `on_update`, `on_detection`, `condition`), and shared behaviour goes in `scripts/`.
4. Move the task's line from the `todo` list to the `done` list of its file, so that `TODO.md` shows it ticked. A `TODO(...)` comment is deleted instead.
5. Once a technology's `todo` list is empty and it does what `techtree.md` asks, set its `status` to `"done"`. Use `"partial"` while some of it works. Use `"partial"` for a part that does some of its job, and `"working"` once its list is empty. `just todo` fails if an entry marked `done` or `working` still has tasks.
6. Write down any new work you find as a `todo` line in the technology or part it belongs to, or as a `TODO(<kind>)` comment where it belongs in the code.
7. Run `just todo`, then the checks below.
8. Commit `TODO.md` and `README.md` with the change, so that the progress always matches the code.

`just status 1.13` shows one technology's tasks in the terminal.
In a game, `/gw-next 1.13` researches 1.13 and everything before it and prints its tasks, and `/gw-event` makes the detections that milestones wait for.

## Checks

| Changed | Run |
| --- | --- |
| Any technology, part or `TODO` comment | `just todo`, then `just todo-check` and `just check-tree` |
| The noise model, detector parameters or tech values | `just calibrate`, `just calibrate-prototype` and `just check-tree` |
| Anything in the data stage (`data*.lua`, `prototypes/`) | `just check` |
| Anything in the control stage (`control.lua`, `scripts/`, hooks) | `just check`, `just test` and `just test-sequence` |
| Prototypes, networks, the demo factory, the Weber bars, the KAGRA track, or the prologue scenario | Also `just test-prototype`, `just test-network`, `just test-factory`, `just test-bars`, `just test-kagra`, or `just test-scenario` |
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
