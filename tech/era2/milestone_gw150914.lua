--[[
M2.3 Milestone: GW150914
techtree.md, era 2, kilometre scale: M2.3, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.3",
  name = "gw-milestone-first-detection",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  trigger = {first_detection = "bbh"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
