--[[
1.25 Bakeout
techtree.md, era 1, prototypes: section "1.25 Bakeout".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.25",
  name = "gw-ultra-high-vacuum",
  era = 1,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "fluid-handling",  -- TODO(art): an icon of its own
  prerequisites = {"gw-ion-pumps"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {uhv = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
}
