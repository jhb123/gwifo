--[[
2.27 Frequency-dependent squeezing
techtree.md, era 2, kilometre scale: section "2.27 Frequency-dependent squeezing".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.27",
  name = "gw-frequency-dependent-squeezing",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "kovarex-enrichment-process",  -- TODO(art): an icon of its own
  prerequisites = {"gw-squeezed-light-injection", "gw-kilometre-beam-tube"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {squeeze_db = 6, squeeze_fd = true},
  rewards = {{type = "laboratory-speed", modifier = 0.25}},
  todo = {
    "Build the filter cavity as a second, shorter beam tube of 15 tiles beside the vertex, and require it.",
  },
}
