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
  status = "todo",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryogenic-payload", "gw-ikagra"},
  count = 300,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "A KAGRA-type detector holds lock with cold test masses.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
