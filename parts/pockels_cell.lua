--[[
gw-pockels-cell: unlocked by 1.11 Phase modulation and the fringe lock (tech/era1/fringe_lock.lua).
An electro-optic crystal between electrodes, which modulates the phase of the laser light at a
radio frequency, as Weiss proposed in 1972. The photodetector reads the interferometer's fringe
from the sidebands it makes, so a detector does not lock without one. It sits on the laser's
table, so it goes in the laser: clicking a laser opens its bay (scripts/detector/laser_bay.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-pockels-cell",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  recipe = {ingredients = {{"gw-quartz-sand", 4}, {"copper-plate", 4}, {"electronic-circuit", 4}}, time = 5},
  -- Its icon is modelled in art/parts/pockels_cell.py: just render-parts pockels_cell.
  graphics = "graphics/parts/pockels-cell/",
}
