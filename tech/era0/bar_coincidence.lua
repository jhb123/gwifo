--[[
0.7 Coincidence between distant bars
techtree.md, era 0, the prologue: section "0.7 Coincidence between distant bars".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.7",
  name = "gw-bar-coincidence",
  era = 0,
  strand = "Spine",
  priority = "optional",
  status = "todo",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-weber-bar"},
  count = 20,
  packs = 1,
  data = "basic",
  time = 15,
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  todo = {
    "A second Weber bar far from the first doubles the strain data output: the network bonus of era 2 with the simplest hardware.",
  },

  -- Runtime hooks (control stage).
  on_update = function(force, ctx)
    -- TODO(game): Double the strain data of Weber bars that have a partner far away (shared/network.lua has the separation rule).
  end,
}
