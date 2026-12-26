--[[
0.7 Coincidence between distant bars
techtree.md, era 0, the prologue: section "0.7 Coincidence between distant bars".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.7",
  name = "gw-bar-coincidence",
  era = 0,
  strand = "Spine",
  priority = "optional",
  prerequisites = {"gw-weber-bar"},
  count = 20,
  packs = 1,
  data = "basic",
  time = 15,
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  -- Its effect is in scripts/weber_bars.lua, which runs every bar once a second.
}
