--[[
1.27 Fused silica test masses
techtree.md, era 1, prototypes: section "1.27 Fused silica test masses".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.27",
  name = "gw-fused-silica",
  era = 1,
  strand = "A",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-pendulum-suspension", "gw-thermal-noise-theory", "oil-processing"},
  count = 40,
  packs = 2,
  data = "basic",
  detector = {susp = 0.5},
  recipes = {"gw-fused-silica-test-mass", "gw-fused-silica-blank", "gw-annealed-fused-silica",
             "gw-lapped-fused-silica", "gw-polished-fused-silica"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "Unlock a fused silica test mass (parts/fused_silica_test_mass.lua), which the end stations need before `susp` falls.",
    "Make fused silica in a chemical plant from quartz sand and petroleum gas, so that it needs oil processing, and polish it into the substrates of later mirrors.",
    "Make a polished substrate in four stages, fused, annealed, lapped and polished, with one in five scratched in the polishing.",
  },
}
