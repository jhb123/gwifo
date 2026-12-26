--[[
gw-fused-silica-blank: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A fused silica blank: quartz sand fused in a hydrogen and oxygen flame, fed here by petroleum gas,
into glass so pure that it barely absorbs the laser and rings for a long time when struck. It is
the first of the four stages of a polished fused silica substrate (mechanics.md, Making mirrors).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-fused-silica-blank",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-quartz-sand", 20}, {"petroleum-gas", 100, "fluid"}}, time = 20, category = "chemistry"},
  -- Its icon is modelled in art/parts/fused_silica_blank.py: just render-parts fused_silica_blank.
  graphics = "graphics/parts/fused-silica-blank/",
  done = {
    "Fused from quartz sand and petroleum gas in a chemical plant.",
  },
}
