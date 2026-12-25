--[[
2.19 Thermal compensation
techtree.md, era 2, kilometre scale: section "2.19 Thermal compensation".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.19",
  name = "gw-thermal-compensation",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "nuclear-power",  -- TODO(art): an icon of its own
  prerequisites = {"gw-heavy-fused-silica", "gw-prestabilised-laser-2"},
  count = 250,
  packs = 3,
  data = "intermediate",
  detector = {tcs = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
}
