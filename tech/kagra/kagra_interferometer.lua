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
  prerequisites = {"gw-bkagra", "gw-resonant-sideband-extraction"},
  count = 300,
  packs = 3,
  data = "intermediate",
  class_detector = {kagra = {finesse = 1530, heat_cap = true}},  -- applies only to that detector class
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
