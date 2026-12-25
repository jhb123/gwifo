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
  icon = "low-density-structure",  -- TODO(art): an icon of its own
  prerequisites = {"gw-pendulum-suspension", "gw-thermal-noise-theory"},
  count = 40,
  packs = 2,
  data = "basic",
  detector = {susp = 0.5},
  recipes = {"gw-fused-silica-test-mass"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "Unlock a fused silica test mass (parts/fused_silica_test_mass.lua), which the end stations need before `susp` falls.",
  },
}
