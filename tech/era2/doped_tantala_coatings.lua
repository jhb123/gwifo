--[[
2.18 Titania-doped tantala coatings
techtree.md, era 2, kilometre scale: section "2.18 Titania-doped tantala coatings".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.18",
  name = "gw-doped-tantala-coatings",
  era = 2,
  strand = "A",
  priority = "keep",
  prerequisites = {"gw-coating-thermal-noise"},
  count = 200,
  packs = 3,
  data = "intermediate",
  detector = {coating = 1},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
}
