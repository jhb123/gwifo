--[[
2.37 10 dB squeezing
techtree.md, era 2, kilometre scale: section "2.37 10 dB squeezing".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.37",
  name = "gw-10db-squeezing",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "kovarex-enrichment-process",  -- TODO(art): an icon of its own
  prerequisites = {"gw-frequency-dependent-squeezing", "gw-milestone-aplus", "production-science-pack"},
  count = 700,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  detector = {squeeze_db = 10},
  rewards = {{type = "laboratory-speed", modifier = 0.3}},
}
