--[[
K.10 Cryostats
techtree.md, the KAGRA track: section "K.10 Cryostats".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.10",
  name = "gw-cryostats",
  era = "K",
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "fluid-handling",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryocoolers"},
  count = 200,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-cryostat"},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
  done = {
    "The cryostat (parts/cryostat.lua) holds the cold payload of the test-mass chamber it touches in a KAGRA-type detector; it has a cool-down time, and opening it means warming it first.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
