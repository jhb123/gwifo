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
  prerequisites = {"gw-pendulum-suspension", "gw-thermal-noise-theory", "oil-processing"},
  count = 40,
  packs = 2,
  data = "basic",
  detector = {susp = 0.5},
  recipes = {"gw-fused-silica-test-mass", "gw-fused-silica-blank", "gw-annealed-fused-silica",
             "gw-lapped-fused-silica", "gw-polished-fused-silica"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
