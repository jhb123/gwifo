--[[
gw-tunnel: unlocked by K.2 Going underground at Kamioka (tech/kagra/kamioka.lua).
A tunnel through rock. Parts inside it hear less of the ground and the factory.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-tunnel",
  kind = "item",  -- building, machine, component or item (parts/README.md)
  status = "placeholder",
  recipe = {ingredients = {{"stone-brick", 10}, {"steel-plate", 2}}, time = 2},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "refined-concrete", tint = {0.6, 0.55, 0.5}},
  graphics = nil,
  todo = {
    "Make it a tile the player digs, which yields stone. Detector parts inside see lower `ground` and factory vibration, and the tunnel needs drainage pumps.",
  },
}
