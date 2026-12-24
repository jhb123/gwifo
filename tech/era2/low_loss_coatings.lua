--[[
2.31 Low-loss mirror coatings
techtree.md, era 2, kilometre scale: section "2.31 Low-loss mirror coatings".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.31",
  name = "gw-low-loss-coatings",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "low-density-structure",  -- TODO(art): an icon of its own
  prerequisites = {"gw-doped-tantala-coatings", "gw-advanced-ligo"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {coating = 0.71},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
