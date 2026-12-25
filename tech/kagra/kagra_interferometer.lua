--[[
K.13 KAGRA's interferometer
techtree.md, the KAGRA track: section "K.13 KAGRA's interferometer".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.13",
  name = "gw-kagra-interferometer",
  era = "K",
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "effect-transmission",  -- TODO(art): an icon of its own
  prerequisites = {"gw-bkagra", "gw-resonant-sideband-extraction"},
  count = 300,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {finesse = 1530, heat_cap = true}},  -- applies only to that detector class
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "Cap a KAGRA-type detector's laser power by the heat budget of K.9.",
    "A kilometre detector is KAGRA-type when each station stands on tunnel with a cryostat and a Type-A tower against it, once K.6 is researched (scripts/detector/underground.lua).",
  },
}
