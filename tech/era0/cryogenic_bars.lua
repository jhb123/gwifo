--[[
0.9 Cryogenic bars
techtree.md, era 0, the prologue: section "0.9 Cryogenic bars".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.9",
  name = "gw-cryogenic-bars",
  era = 0,
  strand = "B",
  priority = "cut first",
  status = "done",
  icon = "fluid-handling",  -- TODO(art): an icon of its own
  hidden_until = "gw-interferometric-detection",
  prerequisites = {"gw-independent-bars", "gw-interferometry"},
  count = 40,
  packs = 2,
  data = "basic",
  time = 15,
  effects = {{type = "change-recipe-productivity", recipe = "gw-weber-bar-observation", change = 0.5}},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
}
