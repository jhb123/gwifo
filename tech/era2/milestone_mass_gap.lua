--[[
M2.8 Milestone: mass gaps
techtree.md, era 2, kilometre scale: M2.8, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.8",
  name = "gw-milestone-mass-gap",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "done",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-first-detection"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "Give detections masses, some of them in a mass gap below 5 or above 65 solar masses (GW190521, GW190814, GW230529).",
  },

  -- Runtime hooks (control stage).
  -- Each detection draws its component masses (scripts/detector/observe.lua); a few fall in
  -- the gap below 5 solar masses or above 65.
  condition = function(force, ctx)
    return (ctx.stats.mass_gap or 0) > 0
  end,
}
