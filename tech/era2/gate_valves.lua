--[[
2.10 Gate valves and vacuum sections
techtree.md, era 2, kilometre scale: section "2.10 Gate valves and vacuum sections".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.10",
  name = "gw-gate-valves",
  era = 2,
  strand = "B",
  priority = "optional",
  prerequisites = {"gw-kilometre-beam-tube"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-gate-valve"},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
}
