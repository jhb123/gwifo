--[[
gw-annealed-fused-silica: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A fused silica blank annealed in a furnace: held hot and cooled slowly, so that the stress frozen
into it as it left the flame relaxes. Stressed silica is birefringent, and would turn the
polarisation of the light that passes through a test mass. It is the second of the four
stages of a polished fused silica substrate (mechanics.md, Making mirrors).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-annealed-fused-silica",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 20,
  status = "working",
  recipe = {ingredients = {{"gw-fused-silica-blank", 1}}, time = 32, category = "smelting"},
  -- Its icon is modelled in art/parts/annealed_fused_silica.py: just render-parts annealed_fused_silica.
  graphics = "graphics/parts/annealed-fused-silica/",
  done = {
    "Anneal a fused silica blank in a furnace, slowly, before it is cut and ground.",
  },
}
