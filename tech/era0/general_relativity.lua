--[[
0.1 General relativity
techtree.md, era 0, the prologue: section "0.1 General relativity".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.1",
  name = "gw-general-relativity",
  era = 0,
  strand = "Spine",
  priority = "keep",
  status = "partial",
  icon = "research-speed",  -- TODO(art): an icon of its own
  hidden_until = false,  -- visible from the start
  prerequisites = {"automation-science-pack"},
  count = 10,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "laboratory-speed", modifier = 0.02}},
  todo = {
    "Write its Factoriopedia entry, which introduces strain as stretched space.",
  },
}
