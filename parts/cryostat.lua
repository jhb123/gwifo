--[[
gw-cryostat: unlocked by K.10 Cryostats (tech/kagra/cryostats.lua) and 2.43 Cryogenic sapphire
test masses (tech/era2/cryogenic_sapphire_test_masses.lua).
A vessel with nested radiation shields that keeps a cold test mass from the warm walls round
it. It goes in a cryogenic vertex chamber or end station and holds its cold payload: below
100 K a mass needs one, and a KAGRA-type detector has one at each station
(scripts/detector/cryogenics.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryostat",
  kind = "component",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"steel-plate", 30}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Its icon is modelled in art/parts/cryostat.py: just render-parts cryostat.
  graphics = "graphics/parts/cryostat/",
  done = {
    "Hold the cold payload of the test-mass chamber it touches in a KAGRA-type detector, with a cool-down time; opening it means warming it first.",
    "Make it a component in a cryogenic vertex chamber or end station, in place of a building beside the chamber.",
  },
}
