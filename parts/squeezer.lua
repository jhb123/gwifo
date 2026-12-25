--[[
gw-squeezer: unlocked by 2.26 Squeezed-light injection (tech/era2/squeezed_light_injection.lua).
An optical parametric oscillator that injects squeezed vacuum into the interferometer's dark port.
It is pumped by light split from the main laser, so it goes in the laser: clicking a laser opens
its bay (scripts/detector/laser_bay.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-squeezer",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"steel-plate", 10}, {"advanced-circuit", 10}, {"electronic-circuit", 10}}, time = 10},
  -- Its icon is modelled in art/parts/squeezer.py: just render-parts squeezer.
  graphics = "graphics/parts/squeezer/",
  done = {
    "Stand beside the vertex chamber and set `squeeze_db`, in place of the research alone.",
    "Give it a squeezing angle (1.30) to choose between shot noise and radiation-pressure noise.",
    "Make it a component that goes in the laser, whose light pumps it.",
  },
}
