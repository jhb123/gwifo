--[[
2.35 Heavier suspensions
techtree.md, era 2, kilometre scale: section "2.35 Heavier suspensions".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.35",
  name = "gw-heavier-suspensions",
  era = 2,
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "robotics",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quadruple-suspensions", "gw-heavy-test-masses"},
  count = 500,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  detector = {susp = 0.07},
  rewards = {{type = "worker-robot-storage", modifier = 1}},
}
