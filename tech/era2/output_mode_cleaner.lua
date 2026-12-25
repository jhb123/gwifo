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
  status = "done",
  prerequisites = {"gw-initial-ligo", "gw-mode-cleaner"},
  count = 150,
  packs = 3,
  data = "intermediate",
  detector = {readout_eff = 0.9, readout = "dc"},
  recipes = {"gw-output-mode-cleaner", "gw-ingaas-photodetector"},
  rewards = {{type = "inserter-stack-size-bonus", modifier = 1}},
  done = {
    "DC readout removes the sqrt(3/2) shot-noise penalty of heterodyne readout (1.11) in scripts/noise.lua.",
    "Make the output mode cleaner (parts/output_mode_cleaner.lua) in the vertex chamber strip the junk light that otherwise adds shot noise to DC readout.",
    "Unlock the high quantum efficiency InGaAs photodetector (parts/ingaas_photodetector.lua), which `readout_eff` above 0.9 needs.",
  },
}
