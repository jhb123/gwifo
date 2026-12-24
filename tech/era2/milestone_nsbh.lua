--[[
M2.7 Milestone: neutron star and black hole
techtree.md, era 2, kilometre scale: M2.7, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.7",
  name = "gw-milestone-nsbh",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "done",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-first-detection"},
  trigger = {detections = {nsbh = 1}},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
