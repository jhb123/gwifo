--[[
M2.1 Milestone: initial LIGO design
techtree.md, era 2, kilometre scale: M2.1, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.1",
  name = "gw-milestone-initial-ligo",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  trigger = {range = 15},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
}
