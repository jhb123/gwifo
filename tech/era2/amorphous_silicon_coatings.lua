--[[
2.41 Amorphous silicon coatings
techtree.md, era 2, kilometre scale: section "2.41 Amorphous silicon coatings".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.41",
  name = "gw-amorphous-silicon-coatings",
  era = 2,
  strand = "A",
  priority = "optional",
  status = "done",
  icon = "low-density-structure",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryogenic-silicon-test-masses", "gw-low-loss-coatings"},
  count = 1200,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {coating = 0.2},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.2}},
}
