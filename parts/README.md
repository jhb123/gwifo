# Parts

Each part that a technology unlocks beyond the detector's own parts has one file in this folder.
`index.lua` lists the files.
`shared/parts.lua` loads them for both stages.
The data stage builds an item, a recipe, and, for a part placed in the world, an entity (`prototypes/parts.lua`).
The control stage runs their hooks (`scripts/parts_runtime.lua`).
The names and descriptions are in `locale/en/parts.cfg`.

Most parts are placeholders.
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
| `component` | An item that goes into a chamber, such as a test mass or a mirror |
| `item` | Any other item, such as the burst monitor that goes into a rocket |

## Fields

| Field | Meaning |
| --- | --- |
| `name` | The item, recipe, and entity name |
| `kind` | One of the kinds above |
| `size` | The width of a building or machine in tiles |
| `status` | `"placeholder"`, `"partial"` or `"working"` |
| `recipe` | `{ingredients = {{"steel-plate", 10}}, time = 10}` |
| `placeholder` | The base-game icon and tint the part borrows until it has art of its own |
| `graphics` | The folder that holds the part's own `icon.png`, such as `"graphics/parts/squeezer/"`. When it is set, the item uses that icon in place of the placeholder |
| `machine` | For a machine, its crafting category, fixed recipe, seconds per craft, power use, and result |
| `todo` | What is still to do, one line each, shown with ❌ in `TODO.md` |
| `done` | Tasks that are finished, moved here from `todo`, shown with ✅ |
| `on_built(entity)` | A hook that runs when the part is built |

## Art

Every file marks its art slot with `TODO(art)`.
To give a part its art, put the icon in `graphics/`, set `graphics`, and give the entity its sprites in `prototypes/parts.lua` in place of the chest's.
`grep -rn "TODO(art)"` lists every slot still waiting.
