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
| `building` | An entity copied from the steel chest, scaled to `size` and tinted, with one inventory slot |
| `machine` | An assembling machine that runs one fixed recipe, described by `machine` |
| `tube` | A beam tube copied from the detector's own tube `tube_of`, which joins it in an arm |
| `powered` | A building of `size` that draws `power`, such as `"100kW"`, made from an electric energy interface |
| `tile` | A floor tile laid from the item, copied from concrete and tinted |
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
| `recipe` | `{ingredients = {{"steel-plate", 10}}, time = 10}`, with `count` for more than one made and `extra` for by-products, such as `{{"stone", 5}}` |
| `power` | For a powered building, what it draws |
| `placeholder` | The base-game icon and tint the part borrows until it has art of its own |
| `graphics` | The folder that holds the part's own `icon.png` and sprites, such as `"graphics/parts/weber-bar/"`. When it is set, the item and the entity use them in place of the placeholder |
| `machine` | For a machine, its crafting category, fixed recipe, seconds per craft, power use, and result |
| `todo` | What is still to do, one line each, shown with ❌ in `TODO.md` |
| `done` | Tasks that are finished, moved here from `todo`, shown with ✅ |
| `on_built(entity)` | A hook that runs when the part is built |

## Art

Every part without art marks its art slot with `TODO(art)`.
To give a part its art, model it in Blender in `art/parts/<file>.py`, named after its file in `parts/`, with a `sprite` view and an `icon` view, as `art/parts/weber_bar.py` does.
Keep everything that stands up inside the entity's collision box, which for a 3x3 machine is 1.2 tiles from its centre each way, since the player can walk up to it.
The game draws the whole entity over a player beside its north half, so keep tall parts within about 1 tile of the centre from east to west, and draw no plinth or floor, which would cover the player's feet.
The model's `check_footprint`, as in `weber_bar.py`, stops a render that breaks this.
`just render-parts <file>` renders it into `graphics/parts/<name>/` and writes its sprite sizes to `prototypes/part_sprites/<file>.lua`.
Then set `graphics` to that folder, and delete the `TODO(art)` comment.
The part then joins the last row of `/gw-gallery` by itself, and `just check-icons` checks its icon.
`prototypes/parts.lua` draws a machine with its rendered sprite. A building still needs its sprite added there in place of the chest's.
`grep -rn "TODO(art)"` lists every slot still waiting.
