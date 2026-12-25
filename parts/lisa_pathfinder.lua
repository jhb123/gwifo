--[[
gw-lisa-pathfinder: unlocked by 3.6 LISA Pathfinder (tech/era3/lisa_pathfinder.lua).
A spacecraft that holds two test masses in free fall and flies round them. A rocket silo
launches it as soon as it is loaded, and once it has flown, LISA's spacecraft can hold
their constellation (scripts/parts_runtime.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-lisa-pathfinder",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  stack_size = 1,
  send_to_orbit_mode = "automated",
  recipe = {ingredients = {{"satellite", 1}, {"gw-fused-silica-test-mass", 2}, {"processing-unit", 50}}, time = 30},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "satellite", tint = {0.75, 0.85, 1.0}},
  graphics = nil,
  done = {
    "Launch it from a rocket silo, which proves the drag-free flight LISA needs.",
  },
}
