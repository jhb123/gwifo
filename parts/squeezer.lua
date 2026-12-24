--[[
gw-squeezer: unlocked by 2.26 Squeezed-light injection (tech/era2/squeezed_light_injection.lua).
An optical parametric oscillator that injects squeezed vacuum into the interferometer's dark port.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-squeezer",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 2,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 10}, {"advanced-circuit", 10}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "beacon", tint = {0.8, 0.6, 1.0}},
  graphics = nil,
  todo = {
    "Stand beside the vertex chamber and set `squeeze_db`, in place of the research alone.",
    "Give it a squeezing angle (1.30) to choose between shot noise and radiation-pressure noise.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Find the vertex chamber it stands beside.
  end,
}
