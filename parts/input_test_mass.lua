--[[
gw-input-test-mass: unlocked by 1.13 Fabry-Perot arm cavities (tech/era1/fabry_perot_cavities.lua).
The near mirror of an arm cavity, in the vertex chamber. Light builds up between it and the end test mass.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-input-test-mass",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 10}, {"copper-plate", 5}}, time = 4},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "steel-plate", tint = {0.8, 1.0, 1.0}},
  graphics = nil,
  todo = {
    "Require one in the vertex chamber for each arm once `finesse` is above 0.",
  },
}
