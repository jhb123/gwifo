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
  status = "done",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  detector = {snr_threshold = 6},
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},
  done = {
    "Lower the detection threshold SNR from 8 to 6 (snr_threshold, which shared/network.lua reads), so more signals count.",
  },
}
