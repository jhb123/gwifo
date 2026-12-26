--[[
gw-quartz-sand: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
Quartz sand, ground from stone in the grinding mill. Melted, fused or reduced, it becomes every
substrate; ground finer, it polishes them.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-quartz-sand",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 100,
  status = "working",
  recipe = {ingredients = {{"stone", 2}}, time = 1, category = "gw-grinding"},
  -- Its icon is modelled in art/parts/quartz_sand.py: just render-parts quartz_sand.
  graphics = "graphics/parts/quartz-sand/",
  done = {
    "Ground from stone in the grinding mill.",
  },
}
