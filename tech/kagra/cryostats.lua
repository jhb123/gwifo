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
  status = "todo",
  icon = "fluid-handling",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryocoolers"},
  count = 200,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-cryostat"},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
  todo = {
    "The cryostat (parts/cryostat.lua) replaces the test-mass chamber in a KAGRA-type detector; it has a cool-down time, and opening it means warming it first.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
