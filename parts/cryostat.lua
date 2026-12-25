--[[
gw-cryostat: unlocked by K.10 Cryostats (tech/kagra/cryostats.lua) and 2.43 Cryogenic sapphire
test masses (tech/era2/cryogenic_sapphire_test_masses.lua).
A chamber with nested radiation shields that keeps a cold test mass from the warm walls round
it. It stands against a test-mass chamber and holds its cold payload: below 100 K a mass
needs one, and a KAGRA-type detector has one at each station. A cold cryostat is warmed
before its chamber can be opened (scripts/detector/cryogenics.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryostat",
  kind = "building",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 30}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "storage-tank", tint = {0.7, 0.85, 1.0}},
  graphics = nil,
  done = {
    "Hold the cold payload of the test-mass chamber it touches in a KAGRA-type detector, with a cool-down time; opening it means warming it first.",
  },
}
