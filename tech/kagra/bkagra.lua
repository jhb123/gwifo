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
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryogenic-payload", "gw-ikagra"},
  count = 300,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "A KAGRA-type detector holds lock with cold test masses: without bKAGRA it does not lock once they are below 280 K.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
