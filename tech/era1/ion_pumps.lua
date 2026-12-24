--[[
1.24 Sputter ion pumps
techtree.md, era 1, prototypes: section "1.24 Sputter ion pumps".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.24",
  name = "gw-ion-pumps",
  era = 1,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "electric-energy-distribution-1",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry"},
  count = 50,
  packs = 2,
  data = "basic",
  recipes = {"gw-prototype-ion-pump"},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
}
