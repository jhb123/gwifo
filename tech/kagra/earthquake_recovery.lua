--[[
K.15 Earthquake recovery
techtree.md, the KAGRA track: section "K.15 Earthquake recovery".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.15",
  name = "gw-earthquake-recovery",
  era = "K",
  strand = "Spine",
  priority = "cut first",
  prerequisites = {"gw-bkagra"},
  count = 200,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "character-running-speed", modifier = 0.1}},
}
