--[[
3.10 Kilometre-scale filter cavity
techtree.md, era 3, third generation: section "3.10 Kilometre-scale filter cavity".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.10",
  name = "gw-km-filter-cavity",
  era = 3,
  strand = "C",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-frequency-dependent-squeezing", "gw-cosmic-explorer-vacuum"},
  count = 2000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {squeeze_db = 12},
  recipes = {"gw-km-filter-cavity"},
  rewards = {{type = "laboratory-speed", modifier = 0.5}},
  done = {
    "Require a second long beam tube for the filter cavity.",
    "Make the kilometre filter cavity a component in the vertex chamber (parts/km_filter_cavity.lua), in place of the run of tube.",
  },
}
