--[[
gw-weber-bar: unlocked by 0.6 The Weber bar (tech/era0/weber_bar.lua).
A tonne of aluminium with piezoelectric crystals round its middle. Writes basic strain data slowly while it has power.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-weber-bar",
  kind = "machine",  -- building, machine, component or item (parts/README.md)
  size = 3,
  status = "partial",  -- placeholder, partial or working (parts/README.md)
  recipe = {ingredients = {{"steel-plate", 20}, {"copper-cable", 20}, {"electronic-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "assembling-machine-1", tint = {0.85, 0.85, 0.95}},
  graphics = nil,
  -- It runs a fixed recipe that turns nothing into strain data: Factorio counts what it
  -- makes, which is what reveals era 1 (tech/era1/interferometric_detection.lua).
  machine = {category = "gw-weber-bar", recipe = "gw-weber-bar-observation", seconds = 30,
             energy = "150kW", result = "gw-basic-strain-data"},
  todo = {
    "Make it need vibration isolation, and let the factory's noise (scripts/environment.lua) spoil its data.",
    "Coincidence between distant bars (0.7) and independent bars (0.8) change its output: see their files.",
  },
}
