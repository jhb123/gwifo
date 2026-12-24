--[[
M1.2 Milestone: prototype strain record
techtree.md, era 1, prototypes: M1.2, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "M1.2",
  name = "gw-milestone-strain-record",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "automation-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-prototype-lock"},
  trigger = {basic_data = 100},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
}
