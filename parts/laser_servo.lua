--[[
gw-laser-servo: unlocked by 1.14 Pound-Drever-Hall locking (tech/era1/pound_drever_hall.lua).
The laser's servo: a feedback circuit that holds the laser's amplitude and frequency steady,
correcting the laser from what a photodiode and the reference cavity see. A detector's
frequency stabilisation, from the reference cavity and the prestabilised laser, counts only
with a servo in its laser: clicking a laser opens its bay (scripts/detector/laser_bay.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-laser-servo",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  recipe = {ingredients = {{"electronic-circuit", 10}, {"copper-cable", 10}, {"iron-plate", 2}}, time = 6},
  -- Its icon is modelled in art/parts/laser_servo.py: just render-parts laser_servo.
  graphics = "graphics/parts/laser-servo/",
}
