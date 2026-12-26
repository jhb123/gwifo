--[[
2.6 The detector network
techtree.md, era 2, kilometre scale: section "2.6 The detector network".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.6",
  name = "gw-detector-network",
  era = 2,
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-initial-ligo"},
  count = 200,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
