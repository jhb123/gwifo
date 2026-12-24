--[[
MK.2 Milestone: strain data from a cryogenic detector
techtree.md, the KAGRA track: MK.2, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "MK.2",
  name = "gw-milestone-kagra-intermediate",
  era = "K",
  strand = "Spine",
  priority = "keep",
  status = "todo",
  milestone = true,
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kagra-interferometer"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "Complete when a KAGRA-type detector reaches 10 Mpc. A game target, not history: KAGRA reached 1.3 Mpc in 2023 (techtree.md, open questions).",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    -- TODO(game): Return true once a KAGRA-type detector reaches 10 Mpc and writes intermediate strain data.
    return false
  end,
}
