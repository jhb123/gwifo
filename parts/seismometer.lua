--[[
gw-seismometer, shown in the game as the geophone: unlocked by 2.33 Newtonian noise subtraction
(tech/era2/newtonian_noise_subtraction.lua). The name stays gw-seismometer, which saves use.
A sensor that measures the ground's motion, so that its changing gravity can be subtracted from the data.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-seismometer",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 1,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 2}, {"electronic-circuit", 5}}, time = 2},
  -- Modelled in art/parts/seismometer.py: just render-parts seismometer.
  graphics = "graphics/parts/seismometer/",
  done = {
    "Placed round the end stations, an array of them lowers `nn`, in place of the research alone.",
  },
}
