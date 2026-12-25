--[[
1.29 Quantum nondemolition measurement
techtree.md, era 1, prototypes: section "1.29 Quantum nondemolition measurement".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.29",
  name = "gw-quantum-nondemolition",
  era = 1,
  strand = "C",
  priority = "optional",
  status = "done",
  icon = "discharge-defense-equipment",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quantum-noise", "gw-weber-bar"},
  count = 40,
  packs = 2,
  data = "basic",
  reveals = {"sql"},
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  done = {
    "Draw the standard quantum limit as a line on the noise plot (scripts/plot.lua), so the player can see a detector reach it and, with 2.27, pass below it.",
  },
}
