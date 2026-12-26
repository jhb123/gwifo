--[[
gw-drainage-pump: unlocked by K.2 Going underground at Kamioka (tech/kagra/kamioka.lua) and
3.2 Underground siting (tech/era3/underground_siting.lua).
Water seeps from the rock into a tunnel, as it does at Kamioka, and must be pumped out. A
detector with tunnel under it needs one powered drainage pump on its tunnel for every
DRAINAGE_TILES tiles of it, or it floods and cannot lock (scripts/detector/underground.lua).
The pump itself is down in the tunnel's sump: above ground only its grate shows, flush with
the rock, and the player walks over it (`buried`).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-drainage-pump",
  kind = "powered",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 1,
  power = "30kW",
  buried = true,
  status = "working",
  recipe = {ingredients = {{"pipe", 5}, {"electric-engine-unit", 1}, {"steel-plate", 2}}, time = 4},
  -- Modelled in art/parts/drainage_pump.py: just render-parts drainage_pump.
  graphics = "graphics/parts/drainage-pump/",
  done = {
    "Keep a detector's tunnel dry while it has power: one for every 100 tiles of tunnel under the detector.",
    "Put the pump below ground, showing only a grate flush with the rock that the player walks over.",
  },
}
