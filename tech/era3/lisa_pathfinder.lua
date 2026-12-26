--[[
3.6 LISA Pathfinder
techtree.md, era 3, third generation: section "3.6 LISA Pathfinder".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.6",
  name = "gw-lisa-pathfinder",
  era = 3,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-third-generation-studies", "space-science-pack"},
  count = 1000,
  packs = 6,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-lisa-pathfinder"},
  rewards = {{type = "worker-robot-speed", modifier = 0.2}},
}
