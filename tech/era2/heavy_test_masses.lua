--[[
2.34 100 kg test masses
techtree.md, era 2, kilometre scale: section "2.34 100 kg test masses".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.34",
  name = "gw-heavy-test-masses",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "steel-processing",  -- TODO(art): an icon of its own
  prerequisites = {"gw-heavy-fused-silica", "gw-milestone-aplus", "production-science-pack"},
  count = 600,
  packs = 4,
  data = "cosmological",
  data_per_unit = 2,
  detector = {mass = 100},
  rewards = {{type = "worker-robot-speed", modifier = 0.3}},
}
