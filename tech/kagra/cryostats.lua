--[[
K.10 Cryostats
techtree.md, the KAGRA track: section "K.10 Cryostats".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.10",
  name = "gw-cryostats",
  era = "K",
  strand = "B",
  priority = "optional",
  prerequisites = {"gw-cryocoolers"},
  count = 200,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-cryostat"},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
}
