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
  status = "todo",
  icon = "mining-productivity",  -- TODO(art): an icon of its own
  prerequisites = {"gw-lcgt", "gw-seismic-isolation-2"},
  count = 250,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {ground = 0.01}},  -- applies only to that detector class
  recipes = {"gw-type-a-tower"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
  todo = {
    "Unlock the Type-A tower (parts/type_a_tower.lua) over each test-mass chamber: it lowers `ground` without power and replaces active isolation (2.12) in a KAGRA-type detector.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
