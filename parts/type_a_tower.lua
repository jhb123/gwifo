--[[
gw-type-a-tower: unlocked by K.8 The Type-A suspension (tech/kagra/type_a_suspension.lua).
A nine-stage passive isolation system 13.5 m tall over a test-mass chamber. One touching each
station of an underground detector makes it KAGRA-type, whose ground motion K.8 lowers
without power (scripts/detector/underground.lua). An earthquake (K.15) can damage it, and a
damaged tower stops the detector locking until it is repaired.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-type-a-tower",
  kind = "building",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 60}, {"iron-gear-wheel", 30}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "radar", tint = {0.9, 0.8, 0.6}},
  graphics = nil,
  done = {
    "A tall building over each test-mass chamber of a KAGRA-type detector that lowers `ground` without power.",
  },
}
