--[[
1.14 Pound-Drever-Hall locking
techtree.md, era 1, prototypes: section "1.14 Pound-Drever-Hall locking".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.14",
  name = "gw-pound-drever-hall",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "advanced-combinators",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fabry-perot-cavities"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {freq = 0.01},
  recipes = {"gw-frequency-reference"},
  rewards = {{type = "character-crafting-speed", modifier = 0.1}},
  todo = {
    "Make the frequency reference (parts/frequency_reference.lua) beside the laser what lowers `freq`, instead of the research alone.",
  },
}
