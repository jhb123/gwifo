--[[
2.42 Cryogenic suspensions
techtree.md, era 2, kilometre scale: section "2.42 Cryogenic suspensions".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.42",
  name = "gw-cryogenic-suspensions",
  era = 2,
  strand = "B",
  priority = "optional",
  prerequisites = {"gw-quadruple-suspensions", "gw-milestone-asharp", "utility-science-pack"},
  count = 1000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {cold_suspension = true},
  rewards = {{type = "worker-robot-speed", modifier = 0.2}},
}
