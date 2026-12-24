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
  status = "todo",
  icon = "production-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-clio"},
  count = 250,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "Unlock the KAGRA-type vertex and end stations.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
