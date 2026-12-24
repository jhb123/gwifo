--[[
M2.6 Milestone: the second neutron-star merger
techtree.md, era 2, kilometre scale: M2.6, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.6",
  name = "gw-milestone-gw190425",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "done",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-first-detection"},
  trigger = {detections = {bns = 2}},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
