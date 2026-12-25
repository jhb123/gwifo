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
  status = "done",
  icon = "concrete",  -- TODO(art): an icon of its own
  prerequisites = {"gw-orbital-decay", "gw-delay-lines-1"},
  count = 50,
  packs = 2,
  data = "basic",
  factoriopedia = true,  -- [gw-factoriopedia] in locale/en/tech-era1.cfg
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  done = {
    "Reveal the costs of the era 2 beam tube in the Factoriopedia before the player can build it.",
    "techtree.md asks for 1.12 or 1.13 as a prerequisite; Factorio cannot say 'or', so this uses 1.12, and techtree.md lists it where the game departs from the document.",
  },
}
