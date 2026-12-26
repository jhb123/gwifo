--[[
K.12 bKAGRA
techtree.md, the KAGRA track: section "K.12 bKAGRA".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.12",
  name = "gw-bkagra",
  era = "K",
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-cryogenic-payload", "gw-ikagra"},
  count = 300,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
