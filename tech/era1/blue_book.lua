--[[
1.8 The Blue Book
techtree.md, era 1, prototypes: section "1.8 The Blue Book".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.8",
  name = "gw-blue-book",
  era = 1,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-orbital-decay", "gw-delay-lines-1"},
  count = 50,
  packs = 2,
  data = "basic",
  factoriopedia = true,  -- [gw-factoriopedia] in locale/en/tech-era1.cfg
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
}
