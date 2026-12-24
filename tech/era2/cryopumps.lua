--[[
2.9 80 K cryopumps
techtree.md, era 2, kilometre scale: section "2.9 80 K cryopumps".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.9",
  name = "gw-cryopumps",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "fluid-wagon",  -- TODO(art): an icon of its own
  prerequisites = {"gw-ion-pumps", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-pump-cryo"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
