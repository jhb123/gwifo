--[[
2.43 Cryogenic sapphire test masses
techtree.md, era 2, kilometre scale: section "2.43 Cryogenic sapphire test masses".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.43",
  name = "gw-cryogenic-sapphire-test-masses",
  era = 2,
  strand = "A",
  priority = "optional",
  prerequisites = {"gw-heavy-fused-silica", "gw-milestone-asharp", "utility-science-pack"},
  count = 1000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {temperature = 20, sapphire_mass = 40},
  recipes = {"gw-cryostat", "gw-cryocooler", "gw-cryogenic-vertex-chamber", "gw-cryogenic-end-station"},
  rewards = {{type = "worker-robot-speed", modifier = 0.2}},
}
