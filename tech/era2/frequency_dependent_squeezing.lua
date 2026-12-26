--[[
2.27 Frequency-dependent squeezing
techtree.md, era 2, kilometre scale: section "2.27 Frequency-dependent squeezing".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.27",
  name = "gw-frequency-dependent-squeezing",
  era = 2,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-squeezed-light-injection", "gw-kilometre-beam-tube"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {squeeze_db = 6, squeeze_fd = true},
  recipes = {"gw-filter-cavity"},
  rewards = {{type = "laboratory-speed", modifier = 0.25}},
}
