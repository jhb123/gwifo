# Parts

Each part that a technology unlocks beyond the detector's own parts has one file in this folder.
`index.lua` lists the files.
`shared/parts.lua` loads them for both stages.
The data stage builds an item, a recipe, and, for a part placed in the world, an entity (`prototypes/parts.lua`).
The control stage runs their hooks (`scripts/parts_runtime.lua`).
The names and descriptions are in `locale/en/parts.cfg`.

A part that does nothing yet is a placeholder.
A placeholder can be crafted, built, and picked up, and does nothing else.
Its description says so, and [TODO.md](../TODO.md) lists it with its `todo` list. Move each line to the `done` list as you finish it, set `status` to `"working"` once the list is empty, and run `just todo`.

## Seeing a part

`/gw-gallery parts` lays out every part in a row beside you, each labelled, with a star after each placeholder.
`/gw-gallery gw-squeezer` lays out one part alone.
`/gw-gallery clear` removes them.

## Kinds

| Kind | What the data stage makes |
| --- | --- |
| `building` | An entity copied from the steel chest, of `size`, with one inventory slot |
| `machine` | An assembling machine described by `machine`, which runs one fixed recipe or any recipe of its category |
| `tube` | A beam tube copied from the detector's own tube `tube_of`, which joins it in an arm |
| `powered` | A building of `size` that draws `power`, such as `"100kW"`, made from an electric energy interface |
| `tile` | A floor tile laid from the item, with concrete's edges and its own floor |
| `component` | An item that goes into a chamber, such as a test mass or a mirror |
| `item` | Any other item, such as the burst monitor that goes into a rocket |

## Fields

| Field | Meaning |
| --- | --- |
| `name` | The item, recipe, and entity name |
| `kind` | One of the kinds above |
| `size` | The width of a building or machine in tiles |
| `tube_of` | For a tube, the beam tube it copies and joins |
| `status` | `"placeholder"`, `"partial"` or `"working"` |
| `recipe` | `{ingredients = {{"steel-plate", 10}}, time = 10}`, with `count` for more than one made, `extra` for by-products, such as `{{"stone", 5}}`, and `category` for a recipe made only in one kind of machine, such as `"gw-polishing"` or `"chemistry"`. A fluid ingredient is written `{"petroleum-gas", 50, "fluid"}` |
| `power` | For a powered building, what it draws |
| `graphics` | The folder that holds the part's own `icon.png` and sprites, such as `"graphics/parts/weber-bar/"`. Every part has one |
| `buried` | For a powered part, that it stands below ground: the player walks over it, and the script draws its sprite on the ground (`scripts/detector/tunnel_tubes.lua`), as for the drainage pump |
| `recipe.yield` | The chance, below 1, that a craft makes the part at all; the rest are scrapped, as a scratched substrate is |
| `machine` | For a machine, its crafting category, power use, and crafting speed; for one with a fixed recipe, also that recipe, its seconds per craft, and its result |
| `todo` | What is still to do, one line each, shown with ❌ in `TODO.md` |
| `done` | Tasks that are finished, moved here from `todo`, shown with ✅ |
| `on_built(entity)` | A hook that runs when the part is built |

## Art

Every part has art of its own, and `prototypes/parts.lua` stops the data stage if a part has none.
To give a new part its art, model it in Blender in `art/parts/<file>.py`, named after its file in `parts/`, with a `sprite` view and an `icon` view.
`art/parts/_kit.py` renders both views for a model, as `art/parts/cryostat.py` shows.
A part that is never placed in the world, such as a test mass, sets `ICON_ONLY = True` and has only an icon.
A beam tube sets `TUBE_SPRITES = True` and passes `tube_style` to `run`, which restyles `art/ham-chamber/ham_chamber.py`'s tubes before its 16 variants are drawn, as `art/parts/long_run_beam_tube.py` shows.
A tile has an icon, and its ground is drawn in plain Python, as `art/parts/tunnel_ground.py` does it.
Keep everything that stands up inside the entity's collision box, which for a 3x3 machine is 1.2 tiles from its centre each way, since the player can walk up to it.
The game draws the whole entity over a player beside its north half, so keep tall parts within about 1 tile of the centre from east to west, and draw no plinth or floor, which would cover the player's feet.
`check_footprint` in `_kit.py` stops a render that breaks this. A gate valve, which stands in a line of tube, may reach further.
`just render-parts <file>` renders it into `graphics/parts/<name>/` and writes its sprite sizes to `prototypes/part_sprites/<file>.lua`.
Then set `graphics` to that folder.
The part then joins the last row of `/gw-gallery` by itself, and `just check-icons` checks its icon.
`prototypes/parts.lua` draws a machine, a building and a powered part with its rendered sprite, and a tube with its rendered variants.
