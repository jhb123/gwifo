--[[
2.28 The initial LIGO science runs
techtree.md, era 2, kilometre scale: section "2.28 The initial LIGO science runs".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.28",
  name = "gw-initial-ligo-science-runs",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "todo",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
  todo = {
    "Complete after 1000 hours of lock. It tells the player that a working detector can still find nothing.",
  },

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    -- TODO(game): Count hours of lock (storage.tech_stats[force].lock_hours) and complete at 1000.
    return false
  end,
}
