--[[
gw-input-test-mass: unlocked by 1.13 Fabry-Perot arm cavities (tech/era1/fabry_perot_cavities.lua).
The near mirror of an arm cavity, in the vertex chamber. Light builds up between it and the end test mass.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-input-test-mass",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-fused-silica", 1}, {"gw-sputtering-target", 2}}, time = 15, category = "gw-coating"},
  -- Its icon is modelled in art/parts/input_test_mass.py: just render-parts input_test_mass.
  graphics = "graphics/parts/input-test-mass/",
  done = {
    "Require one in the vertex chamber for each arm once `finesse` is above 0.",
    "Make it from a polished fused silica substrate coated in the coating chamber.",
  },
}
