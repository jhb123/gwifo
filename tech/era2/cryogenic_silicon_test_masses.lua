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
  status = "done",
  prerequisites = {"gw-2-micron-laser", "gw-heavy-test-masses"},
  count = 1200,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {mass = 200, temperature = 123, susp = 0.04},
  recipes = {"gw-silicon-test-mass", "gw-silicon-blank", "gw-polished-silicon", "gw-cryocooler", "gw-cryogenic-vertex-chamber", "gw-cryogenic-end-station"},
  rewards = {{type = "worker-robot-speed", modifier = 0.4}},
  done = {
    "Need cryocoolers (parts/cryocooler.lua) that consume power and coolant, and cryogenic suspensions (2.42) to run at 123 K, with silicon test masses (parts/silicon_test_mass.lua).",
    "Grow silicon blanks in a chemical plant and polish them, for the coated silicon test masses.",
  },
}
