--[[
gw-frequency-reference: unlocked by 1.14 Pound-Drever-Hall locking (tech/era1/pound_drever_hall.lua).
A reference cavity beside the laser. The laser's frequency is held to its resonance.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-frequency-reference",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 1,
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 5}, {"electronic-circuit", 10}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "pipe-to-ground", tint = {0.7, 0.9, 1.0}},
  graphics = nil,
  todo = {
    "Stand beside the laser and lower the laser frequency noise (`freq`), in place of the research alone.",
  },

  -- Runtime hooks (control stage).
  on_built = function(entity)
    -- TODO(game): Find the laser this stands beside.
  end,
}
