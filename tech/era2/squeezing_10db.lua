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
  prerequisites = {"gw-frequency-dependent-squeezing", "gw-milestone-aplus", "production-science-pack"},
  count = 700,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  -- Readout loss undoes squeezing (scripts/noise.lua), so 10 dB at the output needs a
  -- low-loss readout, which the InGaAs photodetector makes possible.
  detector = {squeeze_db = 10, readout_eff = 0.98},
  done = {
    "Count readout loss against squeezing, and raise `readout_eff` to 0.98, which needs the high quantum efficiency InGaAs photodetector.",
  },
  rewards = {{type = "laboratory-speed", modifier = 0.3}},
}
