--[[
gw-seismometer: unlocked by 2.33 Newtonian noise subtraction (tech/era2/newtonian_noise_subtraction.lua).
A sensor that measures the ground's motion, so that its changing gravity can be subtracted from the data.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-seismometer",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 1,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 2}, {"electronic-circuit", 5}}, time = 2},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "small-lamp", tint = {0.5, 1.0, 0.6}},
  graphics = nil,
  todo = {
    "Placed round the end stations, an array of them lowers `nn`, in place of the research alone.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Find the end station it is near.
  end,
}
