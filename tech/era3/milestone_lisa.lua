--[[
M3.2 Milestone: LISA locks
techtree.md, era 3, third generation: M3.2, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "M3.2",
  name = "gw-milestone-lisa",
  era = 3,
  strand = "Spine",
  priority = "optional",
  milestone = true,
  prerequisites = {"gw-lisa"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.5}},

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    return ctx.lisa_locked
  end,
}
