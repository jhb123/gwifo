--[[
2.5 Gamma-ray burst monitor
techtree.md, era 2, kilometre scale: section "2.5 Gamma-ray burst monitor".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.5",
  name = "gw-gamma-ray-burst-monitor",
  era = 2,
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-detector-network"},
  count = 300,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-grb-monitor"},
  rewards = {{type = "worker-robot-speed", modifier = 0.1}},
}
