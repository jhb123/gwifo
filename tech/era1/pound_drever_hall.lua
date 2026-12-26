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
  prerequisites = {"gw-fabry-perot-cavities"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {freq = 0.01},
  recipes = {"gw-frequency-reference", "gw-laser-servo"},
  rewards = {{type = "character-crafting-speed", modifier = 0.1}},
}
