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
  status = "todo",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-lisa"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.5}},
  todo = {
    "Needs Space Age and the LISA constellation (3.7).",
  },

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    -- TODO(game): Return true once the LISA constellation holds lock.
    return false
  end,
}
