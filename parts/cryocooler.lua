--[[
gw-cryocooler: unlocked by K.4 Low-vibration cryocoolers (tech/kagra/cryocoolers.lua).
A pulse-tube cryocooler that cools a test mass towards 20 K.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryocooler",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 2,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 15}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "heat-boiler", tint = {0.6, 0.95, 1.0}},
  graphics = nil,
  todo = {
    "Consume power and cool the test mass it stands beside. Without K.4, add a vibration line to that test mass.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Find the chamber it cools.
  end,
}
