--[[
MK.1 Milestone: O3GK
techtree.md, the KAGRA track: MK.1, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "MK.1",
  name = "gw-milestone-o3gk",
  era = "K",
  strand = "Spine",
  priority = "keep",
  status = "todo",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-bkagra"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "Complete when a KAGRA-type detector observes alongside another detector for 100 hours.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    -- TODO(game): Return true once a KAGRA-type detector has observed alongside another detector for 100 hours.
    return false
  end,
}
