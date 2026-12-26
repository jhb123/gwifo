--[[
2.2 The initial LIGO configuration
techtree.md, era 2, kilometre scale: section "2.2 The initial LIGO configuration".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.2",
  name = "gw-initial-ligo",
  era = 2,
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-kilometre-beam-tube", "gw-prestabilised-laser", "gw-schnupp-asymmetry"},
  count = 200,
  packs = 3,
  data = "basic",
  detector = {pulsar = true},
  recipes = {"gw-vertex-chamber", "gw-end-station", "gw-data-recorder"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
