--[[
2.38 1.5 MW arm power
techtree.md, era 2, kilometre scale: section "2.38 1.5 MW arm power".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.38",
  name = "gw-megawatt-arms",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "solar-energy",  -- TODO(art): an icon of its own
  prerequisites = {"gw-parametric-instability-dampers", "gw-thermal-compensation", "gw-milestone-aplus", "production-science-pack"},
  count = 600,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  detector = {laser_watts = 250},
  rewards = {{type = "character-crafting-speed", modifier = 0.5}},
}
