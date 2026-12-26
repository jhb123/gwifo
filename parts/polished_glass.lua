--[[
gw-polished-glass: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
A polished glass substrate, ready to be silvered into a beam splitter or hung as a test mass.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polished-glass",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-glass-blank", 1}, {"gw-polishing-compound", 2}}, time = 10, category = "gw-polishing"},
  -- Its icon is modelled in art/parts/polished_glass.py: just render-parts polished_glass.
  graphics = "graphics/parts/polished-glass/",
  done = {
    "Polished from a glass blank in the polishing machine.",
  },
}
