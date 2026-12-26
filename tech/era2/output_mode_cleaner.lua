--[[
2.24 Output mode cleaner
techtree.md, era 2, kilometre scale: section "2.24 Output mode cleaner".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.24",
  name = "gw-output-mode-cleaner",
  era = 2,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-initial-ligo", "gw-mode-cleaner"},
  count = 150,
  packs = 3,
  data = "intermediate",
  detector = {readout_eff = 0.9, readout = "dc"},
  recipes = {"gw-output-mode-cleaner", "gw-ingaas-photodetector"},
  rewards = {{type = "inserter-stack-size-bonus", modifier = 1}},
}
