--[[
gw-lisa-spacecraft: unlocked by 3.7 LISA (tech/era3/lisa.lua).
One of LISA's three spacecraft, each with two free-falling test masses and lasers to the
other two across 2.5 million km. All three fit in one rocket, as LISA's are to share one
launch. Three in orbit, after LISA Pathfinder, hold the constellation in lock (M3.2;
scripts/parts_runtime.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-lisa-spacecraft",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  stack_size = 3,
  send_to_orbit_mode = "automated",
  recipe = {ingredients = {{"satellite", 1}, {"gw-fused-silica-test-mass", 2}, {"gw-laser", 2}, {"processing-unit", 100}}, time = 60},
  placeholder = {icon = "satellite", tint = {1.0, 0.85, 0.6}},
  -- Its icon is modelled in art/parts/lisa_spacecraft.py: just render-parts lisa_spacecraft.
  graphics = "graphics/parts/lisa-spacecraft/",
  done = {
    "Launch three from a rocket silo to make LISA's constellation.",
  },
}
