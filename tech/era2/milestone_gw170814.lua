--[[
M2.4 Milestone: GW170814
techtree.md, era 2, kilometre scale: M2.4, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.4",
  name = "gw-milestone-gw170814",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-detector-network"},
  trigger = {heard_by = 3},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
