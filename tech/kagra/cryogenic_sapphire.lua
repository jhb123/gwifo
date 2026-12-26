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
  status = "done",
  prerequisites = {"gw-thermal-noise-theory", "gw-fused-silica", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-sapphire-test-mass", "gw-sapphire-blank", "gw-polished-sapphire"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "Unlock the sapphire test mass (parts/sapphire_test_mass.lua), whose thermal noise falls as `temperature` falls, which fused silica cannot (scripts/detector/cryogenics.lua).",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
    "Grow sapphire blanks in a chemical plant and polish them, for the coated sapphire test masses.",
  },
}
