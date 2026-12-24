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
  status = "todo",
  icon = "effect-transmission",  -- TODO(art): an icon of its own
  prerequisites = {"gw-bkagra", "gw-resonant-sideband-extraction"},
  count = 300,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {finesse = 1530}},  -- applies only to that detector class
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "Cap a KAGRA-type detector's laser power by the heat budget of K.9.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
