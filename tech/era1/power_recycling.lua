--[[
1.16 Power recycling
techtree.md, era 1, prototypes: section "1.16 Power recycling".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.16",
  name = "gw-power-recycling",
  era = 1,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-pound-drever-hall"},
  count = 80,
  packs = 2,
  data = "basic",
  detector = {recycling = 10},
  recipes = {"gw-power-recycling-mirror"},
  rewards = {{type = "worker-robot-speed", modifier = 0.1}},
}
