--[[
M3.1 Milestone: Cosmic Explorer
techtree.md, era 3, third generation: M3.1, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "M3.1",
  name = "gw-milestone-cosmic-explorer",
  era = 3,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-km-filter-cavity", "gw-cosmic-explorer-vacuum"},
  trigger = {range = 5000},
  rewards = {{type = "laboratory-productivity", modifier = 0.5}, {type = "mining-drill-productivity-bonus", modifier = 0.5}},
}
