--[[
3.2 Underground siting
techtree.md, era 3, third generation: section "3.2 Underground siting".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.2",
  name = "gw-underground-siting",
  era = 3,
  strand = "B",
  priority = "optional",
  prerequisites = {"gw-third-generation-studies"},
  count = 1500,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-tunnel", "gw-drainage-pump"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
