--[[
gw-type-a-tower: unlocked by K.8 The Type-A suspension (tech/kagra/type_a_suspension.lua).
A nine-stage passive isolation system 13.5 m tall that hangs a test mass. One in each station
of an underground detector makes it KAGRA-type, whose ground motion K.8 lowers without power
(scripts/detector/underground.lua). An earthquake turns it into a damaged tower, which stops
the detector locking until it is swapped for a sound one; the damaged one is repaired by hand.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-type-a-tower",
  kind = "component",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"steel-plate", 60}, {"iron-gear-wheel", 30}, {"electronic-circuit", 10}}, time = 10},
  -- Its icon is modelled in art/parts/type_a_tower.py: just render-parts type_a_tower.
  graphics = "graphics/parts/type-a-tower/",
  done = {
    "A tall building over each test-mass chamber of a KAGRA-type detector that lowers `ground` without power.",
    "Make it a component in the vertex chamber and end stations, with a damaged tower that an earthquake leaves and a hand recipe that repairs it.",
  },
}
