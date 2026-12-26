--[[
gw-glass-blank: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
A glass blank: quartz sand melted in a furnace and cast into a disc, the substrate of the
prototype's mirrors.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-glass-blank",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-quartz-sand", 5}}, time = 6.4, category = "smelting"},
  -- Its icon is modelled in art/parts/glass_blank.py: just render-parts glass_blank.
  graphics = "graphics/parts/glass-blank/",
  done = {
    "Melted from quartz sand in a furnace.",
  },
}
