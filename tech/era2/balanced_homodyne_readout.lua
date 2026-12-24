--[[
2.32 Balanced homodyne readout
techtree.md, era 2, kilometre scale: section "2.32 Balanced homodyne readout".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.32",
  name = "gw-balanced-homodyne-readout",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-output-mode-cleaner", "gw-advanced-ligo"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {readout_eff = 0.95, freq = 0.0003, readout = "bhd"},
  rewards = {{type = "bulk-inserter-capacity-bonus", modifier = 1}},
  todo = {
    "Let the readout angle be chosen, once `readout` reaches scripts/noise.lua.",
  },
}
