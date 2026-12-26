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
  milestone = true,
  prerequisites = {"gw-bkagra"},
  trigger = {custom = true},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},

  -- Runtime hooks (control stage).
  condition = function(force, ctx)
    return (ctx.stats.kagra_network_seconds or 0) >= 100
  end,
}
