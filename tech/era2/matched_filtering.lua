--[[
2.3 Matched filtering
techtree.md, era 2, kilometre scale: section "2.3 Matched filtering".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.3",
  name = "gw-matched-filtering",
  era = 2,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  detector = {snr_threshold = 6},
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},
}
