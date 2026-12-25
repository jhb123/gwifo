--[[
1.21 Squeezed light
techtree.md, era 1, prototypes: section "1.21 Squeezed light".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.21",
  name = "gw-squeezed-light",
  era = 1,
  strand = "C",
  priority = "optional",
  status = "done",
  prerequisites = {"gw-two-photon-formalism"},
  count = 60,
  packs = 2,
  data = "basic",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
