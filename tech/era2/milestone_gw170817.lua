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
  status = "partial",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-gamma-ray-burst-monitor"},
  trigger = {bns_with_grb = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}, {type = "mining-drill-productivity-bonus", modifier = 0.1}},
  todo = {
    "Nothing puts a gamma-ray burst monitor in orbit yet (see 2.5), so this cannot complete.",
  },
}
