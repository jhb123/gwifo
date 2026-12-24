--[[
gw-cryostat: unlocked by K.10 Cryostats (tech/kagra/cryostats.lua).
A chamber with nested radiation shields that keeps a cold test mass from the warm walls round it.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryostat",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 3,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 30}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "storage-tank", tint = {0.7, 0.85, 1.0}},
  graphics = nil,
  todo = {
    "Replace the test-mass chamber in a KAGRA-type detector, with a cool-down time; opening it means warming it first.",
  },
}
