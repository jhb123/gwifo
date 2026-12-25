--[[
gw-superattenuator: unlocked by 2.11 The Virgo superattenuator (tech/era2/superattenuator.lua).
A tall tower over a test-mass chamber: an inverted pendulum under a chain of pendulums and blade-spring filters.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-superattenuator",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 2,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 40}, {"iron-gear-wheel", 20}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "radar", tint = {0.75, 0.75, 0.9}},
  graphics = nil,
  done = {
    "Stand over a test-mass chamber and lower `ground` without power: an alternative to active isolation (2.12).",
  },
}
