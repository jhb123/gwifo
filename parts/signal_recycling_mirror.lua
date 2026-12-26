--[[
gw-signal-recycling-mirror: unlocked by 1.19 Signal recycling (tech/era1/signal_recycling.lua).
A mirror at the dark port that sends the signal back into the arms.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-signal-recycling-mirror",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-fused-silica", 1}, {"gw-sputtering-target", 1}}, time = 10, category = "gw-coating"},
  -- Its icon is modelled in art/parts/signal_recycling_mirror.py: just render-parts signal_recycling_mirror.
  graphics = "graphics/parts/signal-recycling-mirror/",
  done = {
    "Require one at the dark port for `signal_recycling` and `rse` to apply.",
    "Make it from a polished fused silica substrate coated in the coating chamber.",
  },
}
