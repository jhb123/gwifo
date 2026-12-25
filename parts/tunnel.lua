--[[
gw-tunnel: unlocked by K.2 Going underground at Kamioka (tech/kagra/kamioka.lua) and 3.2
Underground siting (tech/era3/underground_siting.lua).
A tunnel through rock. Crafting it is the digging: it takes explosives and a concrete
lining, and yields the stone that comes out. Laid as a floor tile, it puts what stands on
it underground, where it hears less of the ground and the factory
(scripts/detector/underground.lua). Water seeps from the rock, so a detector with tunnel
under it needs drainage pumps.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-tunnel",
  kind = "tile",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  stack_size = 100,
  recipe = {ingredients = {{"explosives", 1}, {"concrete", 2}}, time = 2, extra = {{"stone", 5}}},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "refined-concrete", tint = {0.6, 0.55, 0.5}},
  map_color = {0.32, 0.29, 0.26},
  graphics = nil,
  done = {
    "Make it a tile the player digs, which yields stone. Detector parts inside see lower `ground` and factory vibration, and the tunnel needs drainage pumps.",
  },
}
