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
  milestone = true,
  prerequisites = {"gw-kagra-interferometer"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    return (ctx.stats.kagra_range or 0) >= 10
  end,
}
