--[[
gw-coating-chamber: unlocked by 1.28 Low-loss dielectric mirrors (tech/era1/low_loss_mirrors.lua).
An ion-beam sputtering chamber: in vacuum, an ion gun knocks atoms off tantala and silica targets
onto a polished substrate, layer upon layer, until it reflects all but a few parts in a million.
Every mirror of a kilometre detector is coated in one.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-coating-chamber",
  kind = "machine",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  machine = {category = "gw-coating", energy = "400kW"},
  status = "working",
  recipe = {ingredients = {{"steel-plate", 30}, {"pipe", 10}, {"engine-unit", 4}, {"electronic-circuit", 20}}, time = 10},
  -- Modelled in art/parts/coating_chamber.py: just render-parts coating_chamber.
  graphics = "graphics/parts/coating-chamber/",
  done = {
    "Coat polished substrates with sputtering targets into the detector's mirrors.",
  },
}
