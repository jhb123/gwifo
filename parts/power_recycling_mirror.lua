--[[
gw-power-recycling-mirror: unlocked by 1.16 Power recycling (tech/era1/power_recycling.lua).
A mirror between the laser and the beam splitter that returns the light an interferometer on a dark fringe sends back.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-power-recycling-mirror",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"electronic-circuit", 2}, {"copper-plate", 5}}, time = 4},
  placeholder = {icon = "electronic-circuit", tint = {1.0, 0.9, 0.5}},
  -- Its icon is modelled in art/parts/power_recycling_mirror.py: just render-parts power_recycling_mirror.
  graphics = "graphics/parts/power-recycling-mirror/",
  done = {
    "Require one in the vertex chamber for `recycling` to apply.",
  },
}
