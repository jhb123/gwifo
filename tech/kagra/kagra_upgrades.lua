--[[
K.16 KAGRA upgrades
techtree.md, the KAGRA track: section "K.16 KAGRA upgrades".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.16",
  name = "gw-kagra-upgrades",
  era = "K",
  strand = "Spine",
  priority = "optional",
  status = "todo",
  icon = "productivity-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kagra-interferometer", "gw-frequency-dependent-squeezing"},
  count = 400,
  packs = 3,
  data = "intermediate",
  completes = {"gw-cryogenic-sapphire-test-masses"},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
  todo = {
    "Unlock heavier sapphire test masses.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
