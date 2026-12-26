--[[
1.18 The Schnupp asymmetry
techtree.md, era 1, prototypes: section "1.18 The Schnupp asymmetry".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.18",
  name = "gw-schnupp-asymmetry",
  era = 1,
  strand = "C",
  priority = "optional",
  prerequisites = {"gw-fringe-lock", "gw-power-recycling"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {readout_eff = 0.6},
  rewards = {{type = "inserter-stack-size-bonus", modifier = 1}},
}
