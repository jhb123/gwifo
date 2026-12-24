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
  status = "partial",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-argon-laser"},
  count = 50,
  packs = 2,
  data = false,
  detector = {readout = "rf"},
  recipes = {"gw-photodetector"},
  rewards = {},
  todo = {
    "scripts/noise.lua ignores `readout`: heterodyne readout should multiply the shot noise by sqrt(3/2) until DC readout (2.24). Check the factor against Buonanno, Chen & Mavalvala 2003 first (techtree.md, open questions).",
  },
}
