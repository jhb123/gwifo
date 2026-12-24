--[[
0.8 Independent bars
techtree.md, era 0, the prologue: section "0.8 Independent bars".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.8",
  name = "gw-independent-bars",
  era = 0,
  strand = "Spine",
  priority = "optional",
  status = "todo",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-bar-coincidence"},
  count = 20,
  packs = 1,
  data = "basic",
  time = 15,
  rewards = {{type = "character-crafting-speed", modifier = 0.05}},
  todo = {
    "Set the Weber bars' tier 1 output to a trickle once era 1 opens.",
  },

  -- Runtime hooks (control stage).
  on_researched = function(force)
    -- TODO(game): Turn the Weber bars' output down to a trickle once era 1 opens.
  end,
}
