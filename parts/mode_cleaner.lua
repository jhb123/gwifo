--[[
gw-mode-cleaner: unlocked by 1.15 The mode cleaner (tech/era1/mode_cleaner.lua).
A short cavity between the laser and the vertex chamber that lets only a steady, round beam through.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-mode-cleaner",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 2,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 10}, {"pipe", 4}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "storage-tank", tint = {0.6, 0.9, 1.0}},
  graphics = nil,
  todo = {
    "A chamber between the laser and the vertex chamber that lowers the laser noise terms, in place of the research alone.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Check it stands between the laser and the vertex chamber.
  end,
}
