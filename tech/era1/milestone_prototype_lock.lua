--[[
M1.1 Milestone: the 40 metre prototype
techtree.md, era 1, prototypes: M1.1, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "M1.1",
  name = "gw-milestone-prototype-lock",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "gate",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fringe-lock", "gw-pendulum-suspension"},
  trigger = {prototype_lock = 600},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
