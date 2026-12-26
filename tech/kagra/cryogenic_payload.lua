--[[
K.9 The cryogenic payload
techtree.md, the KAGRA track: section "K.9 The cryogenic payload".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.9",
  name = "gw-cryogenic-payload",
  era = "K",
  strand = "B",
  priority = "keep",
  prerequisites = {"gw-type-a-suspension", "gw-cryogenic-sapphire", "gw-cryocoolers"},
  count = 300,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {temperature = 20}},  -- applies only to that detector class
  completes = {"gw-cryogenic-suspensions"},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
}
