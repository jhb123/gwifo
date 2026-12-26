--[[
gw-polished-fused-silica: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A polished fused silica substrate, the body of a test mass or a recycling mirror. It is the
last of four stages: fused in a flame, annealed in a furnace, lapped flat, then polished to a
fraction of a nanometre, which is slow and scratches one in five (mechanics.md, Making mirrors).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polished-fused-silica",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  -- Polishing to a fraction of a nanometre is slow, and one substrate in five comes off the lap
  -- scratched and is scrapped (yield).
  recipe = {ingredients = {{"gw-lapped-fused-silica", 1}, {"gw-polishing-compound", 12}}, time = 60,
            category = "gw-polishing", yield = 0.8},
  -- Its icon is modelled in art/parts/polished_fused_silica.py: just render-parts polished_fused_silica.
  graphics = "graphics/parts/polished-fused-silica/",
  done = {
    "Polished from a fused silica blank in the polishing machine.",
    "Make it hard to make: a blank twice as costly, annealed in a furnace, lapped, then polished for a minute with three times the compound, and one in five scratched and scrapped.",
  },
}
