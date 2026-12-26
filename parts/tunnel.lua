--[[
gw-tunnel: unlocked by K.2 Going underground at Kamioka (tech/kagra/kamioka.lua) and 3.2
Underground siting (tech/era3/underground_siting.lua).
A tunnel through rock. Crafting it is the digging: it takes explosives and a concrete
lining, and yields the stone that comes out. Laid as a tile, it shows as the bare rock of the
mountain over the tunnel and puts what stands on it underground, where it hears less of the
ground and the factory (scripts/detector/underground.lua). A beam tube on it is buried
(scripts/detector/tunnel_tubes.lua). Water seeps from the rock, so a detector with tunnel
under it needs drainage pumps.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-tunnel",
  kind = "tile",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  status = "working",
  stack_size = 100,
  recipe = {ingredients = {{"explosives", 1}, {"concrete", 2}}, time = 2, extra = {{"stone", 5}}},
  map_color = {0.32, 0.29, 0.26},
  -- Its icon is modelled in art/parts/tunnel.py (just render-parts tunnel), and the rock over it
  -- drawn by art/parts/tunnel_ground.py.
  graphics = "graphics/parts/tunnel/",
  done = {
    "Make it a tile the player digs, which yields stone. Detector parts inside see lower `ground` and factory vibration, and the tunnel needs drainage pumps.",
    "Draw it as the natural rock of the mountain, with soft edges, and bury the beam tubes laid on it, so that only the stations stand above ground.",
  },
}
