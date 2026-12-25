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
  status = "done",
  icon = "nuclear-power",  -- TODO(art): an icon of its own
  prerequisites = {"gw-type-a-suspension", "gw-cryogenic-sapphire", "gw-cryocoolers"},
  count = 300,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {temperature = 20}},  -- applies only to that detector class
  completes = {"gw-cryogenic-suspensions"},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
  done = {
    "Add the heat budget: the heat links' capacity limits the power a cold test mass can absorb (scripts/detector/cryogenics.lua).",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
