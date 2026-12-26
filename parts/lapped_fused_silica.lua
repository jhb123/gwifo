--[[
gw-lapped-fused-silica: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
An annealed boule cut to a disc and lapped flat in the polishing machine with coarse compound:
the right shape, but its faces still frosted. It is the third of the four stages of a polished
fused silica substrate (mechanics.md, Making mirrors).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-lapped-fused-silica",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 20,
  status = "working",
  recipe = {ingredients = {{"gw-annealed-fused-silica", 1}, {"gw-polishing-compound", 6}}, time = 30,
            category = "gw-polishing"},
  -- Its icon is modelled in art/parts/lapped_fused_silica.py: just render-parts lapped_fused_silica.
  graphics = "graphics/parts/lapped-fused-silica/",
  done = {
    "Cut and lap an annealed blank flat in the polishing machine, before it is polished.",
  },
}
