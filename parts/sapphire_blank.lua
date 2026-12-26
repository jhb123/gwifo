--[[
gw-sapphire-blank: unlocked by K.3 Cryogenic sapphire (tech/kagra/cryogenic_sapphire.lua).
A sapphire blank: alumina leached from rock with acid and grown into a single crystal, as KAGRA's
23 kg test masses were.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-sapphire-blank",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"stone", 20}, {"coal", 5}, {"sulfuric-acid", 40, "fluid"}}, time = 30, category = "chemistry"},
  -- Its icon is modelled in art/parts/sapphire_blank.py: just render-parts sapphire_blank.
  graphics = "graphics/parts/sapphire-blank/",
  done = {
    "Grown from stone, coal and sulfuric acid in a chemical plant.",
  },
}
