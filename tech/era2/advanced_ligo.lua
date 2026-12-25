--[[
2.29 The Advanced LIGO configuration
techtree.md, era 2, kilometre scale: section "2.29 The Advanced LIGO configuration".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.29",
  name = "gw-advanced-ligo",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quadruple-suspensions", "gw-heavy-fused-silica", "gw-doped-tantala-coatings", "gw-thermal-compensation", "gw-prestabilised-laser-3", "gw-output-mode-cleaner", "gw-resonant-sideband-extraction"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {finesse = 446, recycling = 43},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}, {type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
