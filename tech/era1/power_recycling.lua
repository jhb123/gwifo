--[[
1.16 Power recycling
techtree.md, era 1, prototypes: section "1.16 Power recycling".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.16",
  name = "gw-power-recycling",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "electric-energy-distribution-2",  -- TODO(art): an icon of its own
  prerequisites = {"gw-pound-drever-hall"},
  count = 80,
  packs = 2,
  data = "basic",
  detector = {recycling = 10},
  recipes = {"gw-power-recycling-mirror"},
  rewards = {{type = "worker-robot-speed", modifier = 0.1}},
  done = {
    "Require the power-recycling mirror (parts/power_recycling_mirror.lua) in the vertex chamber for `recycling` to apply.",
    "techtree.md asks for 1.13 or 1.12; Factorio cannot say 'or', so this needs 1.14, which needs 1.13, and techtree.md lists it where the game departs from the document.",
  },
}
