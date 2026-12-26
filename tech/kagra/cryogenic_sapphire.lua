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
  prerequisites = {"gw-thermal-noise-theory", "gw-fused-silica", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-sapphire-test-mass", "gw-sapphire-blank", "gw-polished-sapphire"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
