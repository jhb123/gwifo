--[[
2.5 Gamma-ray burst monitor
techtree.md, era 2, kilometre scale: section "2.5 Gamma-ray burst monitor".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.5",
  name = "gw-gamma-ray-burst-monitor",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "todo",
  icon = "rocket-silo",  -- TODO(art): an icon of its own
  prerequisites = {"gw-detector-network"},
  count = 300,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-grb-monitor"},
  rewards = {{type = "worker-robot-speed", modifier = 0.1}},
  todo = {
    "Launch the gamma-ray burst monitor (parts/grb_monitor.lua) from a rocket silo and record it as in orbit (storage.grb_in_orbit), which GW170817 (M2.5) needs.",
  },
}
