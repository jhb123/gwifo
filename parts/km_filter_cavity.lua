--[[
gw-km-filter-cavity: unlocked by 3.10 Kilometre filter cavity (tech/era3/km_filter_cavity.lua).
A kilometre filter cavity, with lower loss per metre than the 300 m one, so that squeezing past
10 dB survives the trip through it. It goes in the vertex chamber, and does the 300 m one's job too.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-km-filter-cavity",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-filter-cavity", 1}, {"gw-polished-fused-silica", 2}, {"gw-sputtering-target", 4}, {"steel-plate", 100}, {"processing-unit", 10}}, time = 30},
  -- Its icon is modelled in art/parts/km_filter_cavity.py: just render-parts km_filter_cavity.
  graphics = "graphics/parts/km-filter-cavity/",
  done = {
    "Require one in the vertex chamber for squeezing above 10 dB, in place of a kilometre of beam tube.",
    "Make its larger mirrors from polished fused silica and sputtering targets.",
  },
}
