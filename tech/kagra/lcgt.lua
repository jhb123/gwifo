--[[
K.6 From LCGT to KAGRA
techtree.md, the KAGRA track: section "K.6 From LCGT to KAGRA".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.6",
  name = "gw-lcgt",
  era = "K",
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-clio"},
  count = 250,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
