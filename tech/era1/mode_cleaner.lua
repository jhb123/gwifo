--[[
1.15 The mode cleaner
techtree.md, era 1, prototypes: section "1.15 The mode cleaner".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.15",
  name = "gw-mode-cleaner",
  era = 1,
  strand = "C",
  priority = "keep",
  prerequisites = {"gw-fringe-lock"},
  count = 30,
  packs = 2,
  data = "basic",
  detector = {mode_cleaner = 0.3},
  recipes = {"gw-mode-cleaner"},
  rewards = {{type = "character-mining-speed", modifier = 0.2}},
}
