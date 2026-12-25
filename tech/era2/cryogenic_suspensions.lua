--[[
2.42 Cryogenic suspensions
techtree.md, era 2, kilometre scale: section "2.42 Cryogenic suspensions".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.42",
  name = "gw-cryogenic-suspensions",
  era = 2,
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "robotics",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quadruple-suspensions", "gw-milestone-asharp", "utility-science-pack"},
  count = 1000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {cold_suspension = true},
  rewards = {{type = "worker-robot-speed", modifier = 0.2}},
  done = {
    "Make cold test masses (2.40, 2.43) need it to reach their design temperature: a cold mass sheds its absorbed laser power through its suspension.",
  },
}
