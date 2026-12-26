--[[
1.19 Signal recycling
techtree.md, era 1, prototypes: section "1.19 Signal recycling".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.19",
  name = "gw-signal-recycling",
  era = 1,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-power-recycling"},
  count = 80,
  packs = 2,
  data = "basic",
  detector = {signal_recycling = 1.5},
  recipes = {"gw-signal-recycling-mirror"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
