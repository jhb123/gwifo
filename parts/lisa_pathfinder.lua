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
  placeholder = {icon = "satellite", tint = {0.75, 0.85, 1.0}},
  -- Its icon is modelled in art/parts/lisa_pathfinder.py: just render-parts lisa_pathfinder.
  graphics = "graphics/parts/lisa-pathfinder/",
  done = {
    "Launch it from a rocket silo, which proves the drag-free flight LISA needs.",
  },
}
