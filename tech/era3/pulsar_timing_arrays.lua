--[[
3.8 Pulsar timing arrays
techtree.md, era 3, third generation: section "3.8 Pulsar timing arrays".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.8",
  name = "gw-pulsar-timing-arrays",
  era = 3,
  strand = "Spine",
  priority = "cut first",
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-third-generation-studies"},
  count = 1000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "A radar-based side branch: working radars spread across the map time pulsars, and find the background once they have timed enough (scripts/pulsar_timing.lua).",
  },
}
