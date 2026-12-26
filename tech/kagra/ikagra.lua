--[[
K.11 iKAGRA
techtree.md, the KAGRA track: section "K.11 iKAGRA".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.11",
  name = "gw-ikagra",
  era = "K",
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-underground-arms"},
  count = 250,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
