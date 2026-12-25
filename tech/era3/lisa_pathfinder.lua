--[[
3.6 LISA Pathfinder
techtree.md, era 3, third generation: section "3.6 LISA Pathfinder".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.6",
  name = "gw-lisa-pathfinder",
  era = 3,
  strand = "Spine",
  priority = "optional",
  status = "partial",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-third-generation-studies", "space-science-pack"},
  count = 1000,
  packs = 6,
  data = "cosmological",
  data_per_unit = 2,
  recipes = {"gw-lisa-pathfinder"},
  rewards = {{type = "worker-robot-speed", modifier = 0.2}},
  todo = {
    "With Space Age, fly LISA Pathfinder from a space platform rather than a rocket silo. Space Age was not installed to build and test it.",
  },
  done = {
    "Requires a space platform, so only with Space Age. Decide how the mod behaves without it: without Space Age it goes up from a rocket silo (parts/lisa_pathfinder.lua).",
  },
}
