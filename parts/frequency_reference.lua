--[[
gw-frequency-reference: unlocked by 1.14 Pound-Drever-Hall locking (tech/era1/pound_drever_hall.lua).
A reference cavity: two mirrors bonded to a spacer of ultra-stable glass, in a small vacuum
can on the laser's table. The servo holds the laser's frequency to the cavity's resonance by
Pound-Drever-Hall locking. It sits on the laser's table, so it goes in the laser: clicking a
laser opens its bay (scripts/detector/laser_bay.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-frequency-reference",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  recipe = {ingredients = {{"steel-plate", 5}, {"electronic-circuit", 10}}, time = 10},
  -- Its icon is modelled in art/parts/frequency_reference.py: just render-parts frequency_reference.
  graphics = "graphics/parts/frequency-reference/",
}
