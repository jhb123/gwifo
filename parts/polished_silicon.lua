--[[
gw-polished-silicon: unlocked by 2.40 Cryogenic silicon test masses (tech/era2/cryogenic_silicon_test_masses.lua).
A polished silicon substrate, for a cold test mass.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polished-silicon",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-silicon-blank", 1}, {"gw-polishing-compound", 6}}, time = 30, category = "gw-polishing"},
  -- Its icon is modelled in art/parts/polished_silicon.py: just render-parts polished_silicon.
  graphics = "graphics/parts/polished-silicon/",
  done = {
    "Polished from a silicon blank in the polishing machine.",
  },
}
