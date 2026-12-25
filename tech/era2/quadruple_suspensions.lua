--[[
2.14 Quadruple suspensions
techtree.md, era 2, kilometre scale: section "2.14 Quadruple suspensions".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.14",
  name = "gw-quadruple-suspensions",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-monolithic-suspensions", "gw-active-seismic-isolation"},
  count = 250,
  packs = 3,
  data = "intermediate",
  detector = {max_stages = 4, mass = 40, susp = 0.1},
  rewards = {{type = "worker-robot-storage", modifier = 1}},
}
