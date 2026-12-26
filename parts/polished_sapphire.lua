--[[
gw-polished-sapphire: unlocked by K.3 Cryogenic sapphire (tech/kagra/cryogenic_sapphire.lua).
A polished sapphire substrate. Sapphire is hard, so it takes long and much compound to polish.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polished-sapphire",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-sapphire-blank", 1}, {"gw-polishing-compound", 8}}, time = 40, category = "gw-polishing"},
  -- Its icon is modelled in art/parts/polished_sapphire.py: just render-parts polished_sapphire.
  graphics = "graphics/parts/polished-sapphire/",
  done = {
    "Polished from a sapphire blank in the polishing machine.",
  },
}
