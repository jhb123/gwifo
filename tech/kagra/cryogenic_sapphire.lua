--[[
K.3 Cryogenic sapphire
techtree.md, the KAGRA track: section "K.3 Cryogenic sapphire".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.3",
  name = "gw-cryogenic-sapphire",
  era = "K",
  strand = "A",
  priority = "keep",
  status = "todo",
  icon = "low-density-structure",  -- TODO(art): an icon of its own
  prerequisites = {"gw-thermal-noise-theory", "gw-fused-silica", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-sapphire-test-mass"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  todo = {
    "Unlock the sapphire test mass (parts/sapphire_test_mass.lua), whose thermal noise falls as `temperature` falls.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
