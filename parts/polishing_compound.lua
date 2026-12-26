--[[
gw-polishing-compound: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
Polishing compound: jeweller's rouge, iron oxide ground with fine quartz, worked between the lap
and the blank.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polishing-compound",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 100,
  status = "working",
  recipe = {ingredients = {{"gw-quartz-sand", 2}, {"iron-plate", 1}}, time = 2, count = 2, category = "gw-grinding"},
  -- Its icon is modelled in art/parts/polishing_compound.py: just render-parts polishing_compound.
  graphics = "graphics/parts/polishing-compound/",
  done = {
    "Ground from quartz sand and iron in the grinding mill.",
  },
}
