--[[
gw-ingaas-photodetector: unlocked by 2.24 DC readout and the output mode cleaner
(tech/era2/output_mode_cleaner.lua).
A high quantum efficiency InGaAs photodiode, the upgrade of the photodetector in the vertex
chamber. The standard one turns 90 % of the light into signal; this one, 99 %. Light it misses is
loss, which lets vacuum noise back in and undoes squeezing.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-ingaas-photodetector",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-photodetector", 1}, {"advanced-circuit", 5}, {"copper-plate", 10}}, time = 8},
  -- Its icon is modelled in art/parts/ingaas_photodetector.py: just render-parts ingaas_photodetector.
  graphics = "graphics/parts/ingaas-photodetector/",
  done = {
    "Do the photodetector's job, and lift the cap on `readout_eff` above the standard photodetector's 0.9.",
  },
}
