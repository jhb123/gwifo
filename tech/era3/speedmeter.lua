--[[
3.11 The speedmeter
techtree.md, era 3, third generation: section "3.11 The speedmeter".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.11",
  name = "gw-speedmeter",
  era = 3,
  strand = "C",
  priority = "cut first",
  status = "done",
  icon = "speed-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-balanced-homodyne-readout", "gw-quantum-nondemolition", "utility-science-pack"},
  count = 1500,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
