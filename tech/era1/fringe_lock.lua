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
  status = "done",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-argon-laser"},
  count = 50,
  packs = 2,
  data = false,
  detector = {readout = "rf"},
  recipes = {"gw-photodetector"},
  rewards = {},
  done = {
    "scripts/noise.lua multiplies the shot noise by sqrt(3/2) under heterodyne readout, until DC readout (2.24). Buonanno, Chen & Mavalvala 2003 give the factor for balanced sinusoidal modulation, and Hild et al. 2009 measured between sqrt(1.5) and sqrt(2) on GEO600.",
  },
}
