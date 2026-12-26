--[[
K.8 The Type-A suspension
techtree.md, the KAGRA track: section "K.8 The Type-A suspension".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.8",
  name = "gw-type-a-suspension",
  era = "K",
  strand = "B",
  priority = "keep",
  prerequisites = {"gw-lcgt", "gw-seismic-isolation-2"},
  count = 250,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {ground = 0.01}},  -- applies only to that detector class
  recipes = {"gw-type-a-tower", "gw-repair-type-a-tower"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
