--[[
2.13 Monolithic suspensions
techtree.md, era 2, kilometre scale: section "2.13 Monolithic suspensions".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.13",
  name = "gw-monolithic-suspensions",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "low-density-structure",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fused-silica", "gw-initial-ligo"},
  count = 200,
  packs = 3,
  data = "intermediate",
  detector = {susp = 0.2},
  rewards = {{type = "worker-robot-speed", modifier = 0.1}},
}
