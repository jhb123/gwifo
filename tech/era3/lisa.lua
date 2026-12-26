--[[
3.7 LISA
techtree.md, era 3, third generation: section "3.7 LISA".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.7",
  name = "gw-lisa",
  era = 3,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-lisa-pathfinder"},
  count = 3000,
  packs = 6,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-lisa-spacecraft"},
  rewards = {{type = "laboratory-productivity", modifier = 0.2}},
}
