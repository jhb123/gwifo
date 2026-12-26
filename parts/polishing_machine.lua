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
  -- A heavy machine: a cast base that holds the lap flat, a drive of engines and gears, and the
  -- controls that sweep the arm (a game choice).
  recipe = {ingredients = {{"steel-plate", 100}, {"iron-gear-wheel", 60}, {"electronic-circuit", 40},
                           {"engine-unit", 10}, {"stone-brick", 50}, {"pipe", 20}}, time = 30},
  -- Modelled in art/parts/polishing_machine.py: just render-parts polishing_machine.
  graphics = "graphics/parts/polishing-machine/",
  done = {
    "Polish every substrate, glass, fused silica, sapphire and silicon, with polishing compound.",
    "Make it a costly machine to build, so that polishing takes an investment.",
  },
}
