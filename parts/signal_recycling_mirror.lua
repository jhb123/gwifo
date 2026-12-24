--[[
gw-signal-recycling-mirror: unlocked by 1.19 Signal recycling (tech/era1/signal_recycling.lua).
A mirror at the dark port that sends the signal back into the arms.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-signal-recycling-mirror",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "placeholder",
  recipe = {ingredients = {{"electronic-circuit", 2}, {"copper-plate", 5}}, time = 4},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "electronic-circuit", tint = {1.0, 0.6, 0.9}},
  graphics = nil,
  todo = {
    "Require one at the dark port for `signal_recycling` and `rse` to apply.",
  },
}
