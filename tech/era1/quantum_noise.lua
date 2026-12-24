--[[
1.7 Quantum noise of an interferometer
techtree.md, era 1, prototypes: section "1.7 Quantum noise of an interferometer".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.7",
  name = "gw-quantum-noise",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "discharge-defense-equipment",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fringe-lock"},
  count = 40,
  packs = 2,
  data = "basic",
  reveals = {"radiation"},
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
}
