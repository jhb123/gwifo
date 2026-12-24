--[[
2.22 Scattered-light baffles
techtree.md, era 2, kilometre scale: section "2.22 Scattered-light baffles".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.22",
  name = "gw-scattered-light-baffles",
  era = 2,
  strand = "A",
  priority = "optional",
  status = "done",
  icon = "stone-wall",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kilometre-beam-tube"},
  count = 300,
  packs = 3,
  data = "intermediate",
  detector = {scatter = 0.1},
  rewards = {{type = "character-inventory-slots-bonus", modifier = 10}},
}
