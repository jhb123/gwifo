--[[
0.5 The Chapel Hill conference
techtree.md, era 0, the prologue: section "0.5 The Chapel Hill conference".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.5",
  name = "gw-chapel-hill",
  era = 0,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "toolbelt",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quadrupole-formula"},
  count = 30,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "laboratory-speed", modifier = 0.03}},
}
