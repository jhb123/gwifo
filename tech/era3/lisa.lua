--[[
3.7 LISA
techtree.md, era 3, third generation: section "3.7 LISA".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.7",
  name = "gw-lisa",
  era = 3,
  strand = "Spine",
  priority = "optional",
  status = "partial",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-lisa-pathfinder"},
  count = 3000,
  packs = 6,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-lisa-spacecraft"},
  rewards = {{type = "laboratory-productivity", modifier = 0.2}},
  todo = {
    "The Space Age capstone: three spacecraft built across space platforms. Space Age was not installed to build and test it.",
  },
  done = {
    "Without Space Age, three spacecraft go up from a rocket silo, all in one rocket (parts/lisa_spacecraft.lua), and hold the constellation once LISA Pathfinder has flown.",
  },
}
