--[[
2.20 Parametric instability dampers
techtree.md, era 2, kilometre scale: section "2.20 Parametric instability dampers".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.20",
  name = "gw-parametric-instability-dampers",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "speed-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-thermal-compensation"},
  count = 300,
  packs = 3,
  data = "intermediate",
  detector = {pi_damping = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}},
}
