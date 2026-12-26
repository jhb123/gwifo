--[[
gw-cryocooler: unlocked by K.4 Low-vibration cryocoolers (tech/kagra/cryocoolers.lua) and
2.40 Cryogenic silicon test masses (tech/era2/cryogenic_silicon_test_masses.lua).
A pulse-tube cryocooler that cools the test mass of the cryogenic station it goes in. The
station's plant draws 100 kW for each, and its compressors take cooling water from a pipe
against the station. Without K.4's vibration damping it shakes the mass it cools
(scripts/detector/cryogenics.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cryocooler",
  kind = "component",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"steel-plate", 15}, {"pipe", 10}, {"advanced-circuit", 5}}, time = 10},
  -- Its icon is modelled in art/parts/cryocooler.py: just render-parts cryocooler.
  graphics = "graphics/parts/cryocooler/",
  done = {
    "Consume power and cool the test mass it stands beside. Without K.4, add a vibration line to that test mass.",
    "Make it a component in a cryogenic vertex chamber or end station, whose plant draws its power.",
  },
}
