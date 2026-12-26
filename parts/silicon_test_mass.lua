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
  recipe = {ingredients = {{"gw-polished-silicon", 1}, {"gw-sputtering-target", 2}}, time = 20, category = "gw-coating"},
  -- Its icon is modelled in art/parts/silicon_test_mass.py: just render-parts silicon_test_mass.
  graphics = "graphics/parts/silicon-test-mass/",
  done = {
    "A test mass that can run cold at 123 K; with a 1064 nm laser it absorbs far more heat.",
    "Make it from a polished silicon substrate coated in the coating chamber.",
  },
}
