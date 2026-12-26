--[[
1.11 Phase modulation and the fringe lock
techtree.md, era 1, prototypes: section "1.11 Phase modulation and the fringe lock".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.11",
  name = "gw-fringe-lock",
  era = 1,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-argon-laser"},
  count = 50,
  packs = 2,
  data = false,
  detector = {readout = "rf"},
  recipes = {"gw-photodetector", "gw-pockels-cell"},
  rewards = {},
}
