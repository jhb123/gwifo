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
  status = "todo",
  milestone = true,
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-first-detection"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  todo = {
    "Detections have no masses yet, so nothing can fall in a mass gap. Give some detections a mass-gap remnant or component (GW190521, GW190814, GW230529).",
  },

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    -- TODO(game): Decide how a detection turns out to be a mass-gap object, then return true once one has.
    return false
  end,
}
