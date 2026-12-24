--[[
M2.12 Milestone: LIGO Voyager
techtree.md, era 2, kilometre scale: M2.12, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.12",
  name = "gw-milestone-voyager",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "done",
  milestone = true,
  icon = "rocket-silo",  -- TODO(art): an icon of its own
  prerequisites = {"gw-amorphous-silicon-coatings", "gw-newtonian-noise-subtraction-2"},
  trigger = {range = 1100},
  rewards = {{type = "laboratory-productivity", modifier = 0.25}, {type = "mining-drill-productivity-bonus", modifier = 0.25}},
}
