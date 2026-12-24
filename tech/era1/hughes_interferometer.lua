--[[
1.3 The Hughes interferometer
techtree.md, era 1, prototypes: 1.3, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.3",
  name = "gw-hughes-interferometer",
  era = 1,
  strand = "Spine",
  priority = "optional",
  status = "done",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry", "gw-fringe-lock"},
  trigger = {basic_data = 1},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
