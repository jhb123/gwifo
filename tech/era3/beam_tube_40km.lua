--[[
3.5 Cosmic Explorer beam tube
techtree.md, era 3, third generation: section "3.5 Cosmic Explorer beam tube".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.5",
  name = "gw-cosmic-explorer-vacuum",
  era = 3,
  strand = "B",
  priority = "keep",
  prerequisites = {"gw-third-generation-studies", "gw-neg-pumps"},
  count = 2000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {scatter = 0.03, neg_coating = true},
  recipes = {"gw-long-run-beam-tube"},
  rewards = {{type = "laboratory-productivity", modifier = 0.2}},
}
