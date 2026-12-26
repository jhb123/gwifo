--[[
gw-grinding-mill: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
A mill that grinds rock. It crushes stone into quartz sand, and grinds sand with iron into the
rouge that polishes optics. The first step of every mirror (mechanics.md, Making mirrors).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-grinding-mill",
  kind = "machine",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  machine = {category = "gw-grinding", energy = "150kW"},
  status = "working",
  recipe = {ingredients = {{"steel-plate", 10}, {"iron-gear-wheel", 10}, {"electronic-circuit", 5}}, time = 5},
  -- Modelled in art/parts/grinding_mill.py: just render-parts grinding_mill.
  graphics = "graphics/parts/grinding-mill/",
  done = {
    "Grind stone into quartz sand and sand into polishing compound, as the first machine of the mirror chain.",
  },
}
