--[[
2.15 Newtonian noise
techtree.md, era 2, kilometre scale: section "2.15 Newtonian noise".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.15",
  name = "gw-newtonian-noise",
  era = 2,
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "uranium-mining",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kilometre-beam-tube"},
  count = 150,
  packs = 3,
  data = "basic",
  reveals = {"newtonian"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
}
