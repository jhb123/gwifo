--[[
gw-squeezer: unlocked by 2.26 Squeezed-light injection (tech/era2/squeezed_light_injection.lua).
An optical parametric oscillator that injects squeezed vacuum into the interferometer's dark port.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-squeezer",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 2,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 10}, {"advanced-circuit", 10}, {"electronic-circuit", 10}}, time = 10},
  placeholder = {icon = "beacon", tint = {0.8, 0.6, 1.0}},
  -- Modelled in art/parts/squeezer.py: just render-parts squeezer.
  graphics = "graphics/parts/squeezer/",
  done = {
    "Stand beside the vertex chamber and set `squeeze_db`, in place of the research alone.",
    "Give it a squeezing angle (1.30) to choose between shot noise and radiation-pressure noise.",
  },
}
