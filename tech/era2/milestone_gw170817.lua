--[[
M2.5 Milestone: GW170817
techtree.md, era 2, kilometre scale: M2.5, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.5",
  name = "gw-milestone-gw170817",
  era = 2,
  strand = "Spine",
  priority = "keep",
  milestone = true,
  prerequisites = {"gw-gamma-ray-burst-monitor"},
  trigger = {bns_with_grb = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}, {type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
