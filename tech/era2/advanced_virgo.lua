--[[
2.30 Advanced Virgo
techtree.md, era 2, kilometre scale: section "2.30 Advanced Virgo".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.30",
  name = "gw-advanced-virgo",
  era = 2,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-detector-network", "gw-advanced-ligo"},
  count = 300,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
