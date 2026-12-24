--[[
2.36 Crystalline coatings
techtree.md, era 2, kilometre scale: section "2.36 Crystalline coatings".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.36",
  name = "gw-crystalline-coatings",
  era = 2,
  strand = "A",
  priority = "optional",
  status = "done",
  icon = "productivity-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-low-loss-coatings", "gw-milestone-aplus", "production-science-pack"},
  count = 700,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  detector = {coating = 0.4},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.15}},
}
