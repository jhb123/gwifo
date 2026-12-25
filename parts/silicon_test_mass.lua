--[[
gw-silicon-test-mass: unlocked by 2.40 Cryogenic silicon test masses
(tech/era2/cryogenic_silicon_test_masses.lua).
A crystalline silicon mirror for LIGO Voyager, at 123 K, where silicon stops expanding with
heat. Silicon is opaque to 1064 nm light: with a Nd:YAG laser it absorbs far more of the
beam than with the 2 µm laser of 2.39 (scripts/detector/cryogenics.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-silicon-test-mass",
  kind = "component",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"steel-plate", 10}, {"processing-unit", 2}}, time = 4},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "steel-plate", tint = {0.55, 0.55, 0.6}},
  graphics = nil,
  done = {
    "A test mass that can run cold at 123 K; with a 1064 nm laser it absorbs far more heat.",
  },
}
