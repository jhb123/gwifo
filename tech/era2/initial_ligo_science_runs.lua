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
  prerequisites = {"gw-initial-ligo"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},

  -- Runtime hooks (control stage).
  -- Each second that a kilometre detector of the force holds lock stands for an hour of a
  -- science run (scripts/detector/update.lua counts them), so 1000 hours take about 17
  -- minutes of lock, or less with several detectors.
  condition = function(force, ctx)
    return (ctx.stats.lock_seconds or 0) >= 1000
  end,
}
