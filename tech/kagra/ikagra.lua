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
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-underground-arms"},
  count = 250,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "A KAGRA-type detector holds lock at room temperature, before its cryostats work: without iKAGRA it does not lock.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
