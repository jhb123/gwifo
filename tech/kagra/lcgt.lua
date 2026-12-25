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
  status = "done",
  icon = "production-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-clio"},
  count = 250,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "Let a kilometre detector become KAGRA-type: its vertex and end stations stand on tunnel, each with a cryostat and a Type-A tower against it.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
