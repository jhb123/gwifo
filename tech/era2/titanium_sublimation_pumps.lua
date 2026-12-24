--[[
2.9a Titanium sublimation pumps
techtree.md, era 2, kilometre scale: section "2.9a Titanium sublimation pumps".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.9a",
  name = "gw-titanium-sublimation-pumps",
  era = 2,
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "battery",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryopumps", "gw-initial-ligo"},
  count = 300,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-pump-tsp"},
  rewards = {{type = "worker-robot-battery", modifier = 0.2}},
}
