--[[
gw-polishing-machine: unlocked by 1.2 The Weiss report (tech/era1/weiss_report.lua).
A polishing machine: a turning lap under a weighted arm that polishes a blank with rouge until
its surface is flat to a fraction of a wavelength.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polishing-machine",
  kind = "machine",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  machine = {category = "gw-polishing", energy = "200kW"},
  status = "working",
  recipe = {ingredients = {{"steel-plate", 15}, {"iron-gear-wheel", 15}, {"electronic-circuit", 10}}, time = 5},
  -- Modelled in art/parts/polishing_machine.py: just render-parts polishing_machine.
  graphics = "graphics/parts/polishing-machine/",
  done = {
    "Polish every substrate, glass, fused silica, sapphire and silicon, with polishing compound.",
  },
}
