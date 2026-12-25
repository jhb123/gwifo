--[[
gw-fused-silica-test-mass: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A test mass of fused silica for an end station. Its low mechanical loss is what lets the
suspension research lower `susp`: with a steel test mass the thermal noise stays at its
default (scripts/detector/fittings.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-fused-silica-test-mass",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"stone-brick", 10}, {"steel-plate", 2}}, time = 4},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "steel-plate", tint = {0.85, 0.95, 1.0}},
  graphics = nil,
  done = {
    "Hold one in each end station in place of the steel test mass, so that suspension research lowers `susp`.",
  },
}
