--[[
gw-type-a-tower: unlocked by K.8 The Type-A suspension (tech/kagra/type_a_suspension.lua).
A nine-stage passive isolation system 13.5 m tall over a test-mass chamber.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-type-a-tower",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 3,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 60}, {"iron-gear-wheel", 30}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "radar", tint = {0.9, 0.8, 0.6}},
  graphics = nil,
  todo = {
    "A tall building over each test-mass chamber of a KAGRA-type detector that lowers `ground` without power.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Find the chamber it stands over.
  end,
}
