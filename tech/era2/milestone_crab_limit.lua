--[[
M2.2 Milestone: beat the Crab spin-down limit
techtree.md, era 2, kilometre scale: M2.2, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.2",
  name = "gw-milestone-crab-limit",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  trigger = {crab = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}},
}
