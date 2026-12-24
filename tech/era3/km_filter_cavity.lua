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
  status = "partial",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-frequency-dependent-squeezing", "gw-cosmic-explorer-vacuum"},
  count = 2000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {squeeze_db = 12},
  rewards = {{type = "laboratory-speed", modifier = 0.5}},
  todo = {
    "Require a second long beam tube for the filter cavity.",
  },
}
