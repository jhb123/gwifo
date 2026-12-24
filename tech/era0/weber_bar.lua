--[[
0.6 The Weber bar
techtree.md, era 0, the prologue: section "0.6 The Weber bar".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.6",
  name = "gw-weber-bar",
  era = 0,
  strand = "B",
  priority = "keep",
  status = "partial",
  icon = "battery",  -- TODO(art): an icon of its own
  prerequisites = {"gw-chapel-hill"},
  count = 40,
  packs = 1,
  data = false,
  time = 15,
  recipes = {"gw-weber-bar", "gw-weber-bar-observation"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
  todo = {
    "Make the Weber bar need vibration isolation, and let the factory's noise (scripts/environment.lua) spoil its data.",
  },
}
