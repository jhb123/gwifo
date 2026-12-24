--[[
0.2 The Schwarzschild solution
techtree.md, era 0, the prologue: section "0.2 The Schwarzschild solution".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.2",
  name = "gw-schwarzschild-solution",
  era = 0,
  strand = "Spine",
  priority = "cut first",
  status = "todo",
  icon = "night-vision-equipment",  -- TODO(art): an icon of its own
  prerequisites = {"gw-general-relativity"},
  count = 10,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "character-running-speed", modifier = 0.05}},
  todo = {
    "Unlock a Factoriopedia entry on black holes, the sources of the first detection.",
  },
}
