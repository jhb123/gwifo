--[[
gw-cryocooler: unlocked by K.4 Low-vibration cryocoolers (tech/kagra/cryocoolers.lua) and
2.40 Cryogenic silicon test masses (tech/era2/cryogenic_silicon_test_masses.lua).
A pulse-tube cryocooler that cools the test mass of the chamber it touches. It needs power,
and cooling water for its compressor from a pipe or tank beside it. Without K.4's vibration
damping it shakes the mass it cools (scripts/detector/cryogenics.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryocooler",
  kind = "powered",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 2,
  power = "100kW",
  status = "working",
  recipe = {ingredients = {{"steel-plate", 15}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "heat-boiler", tint = {0.6, 0.95, 1.0}},
  graphics = nil,
  done = {
    "Consume power and cool the test mass it stands beside. Without K.4, add a vibration line to that test mass.",
  },
}
