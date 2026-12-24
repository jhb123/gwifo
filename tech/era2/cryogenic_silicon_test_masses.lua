--[[
2.40 Cryogenic silicon test masses
techtree.md, era 2, kilometre scale: section "2.40 Cryogenic silicon test masses".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.40",
  name = "gw-cryogenic-silicon-test-masses",
  era = 2,
  strand = "A",
  priority = "optional",
  status = "partial",
  icon = "rocket-silo",  -- TODO(art): an icon of its own
  prerequisites = {"gw-2-micron-laser", "gw-heavy-test-masses"},
  count = 1200,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {mass = 200, temperature = 123, susp = 0.04},
  rewards = {{type = "worker-robot-speed", modifier = 0.4}},
  todo = {
    "Need cryocoolers (parts/cryocooler.lua) that consume power and coolant, and cryogenic suspensions (2.42) to run at 123 K.",
  },
}
