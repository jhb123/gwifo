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
  status = "done",
  icon = "productivity-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kagra-interferometer", "gw-frequency-dependent-squeezing"},
  count = 400,
  packs = 3,
  data = "intermediate",
  detector = {sapphire_mass = 40},
  completes = {"gw-cryogenic-sapphire-test-masses"},
  rewards = {{type = "laboratory-productivity", modifier = 0.05}},
  done = {
    "Unlock heavier sapphire test masses: `sapphire_mass = 40`.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
