--[[
3.9 Non-evaporable getter pumps
techtree.md, era 3, third generation: section "3.9 Non-evaporable getter pumps".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.9",
  name = "gw-neg-pumps",
  era = 3,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "battery-equipment",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryopumps", "gw-third-generation-studies"},
  count = 500,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-pump-neg"},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}},
}
