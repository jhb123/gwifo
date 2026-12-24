--[[
M2.11 Milestone: A♯
techtree.md, era 2, kilometre scale: M2.11, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.11",
  name = "gw-milestone-asharp",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "productivity-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-aplus", "gw-heavy-test-masses", "gw-heavier-suspensions", "gw-newtonian-noise-subtraction", "gw-megawatt-arms", "gw-10db-squeezing", "gw-crystalline-coatings"},
  trigger = {range = 600},
  rewards = {{type = "laboratory-productivity", modifier = 0.2}, {type = "mining-drill-productivity-bonus", modifier = 0.2}},
}
