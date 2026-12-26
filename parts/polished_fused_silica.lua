--[[
gw-polished-fused-silica: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A polished fused silica substrate, the body of a test mass or a recycling mirror.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-polished-fused-silica",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-fused-silica-blank", 1}, {"gw-polishing-compound", 4}}, time = 20, category = "gw-polishing"},
  -- Its icon is modelled in art/parts/polished_fused_silica.py: just render-parts polished_fused_silica.
  graphics = "graphics/parts/polished-fused-silica/",
  done = {
    "Polished from a fused silica blank in the polishing machine.",
  },
}
