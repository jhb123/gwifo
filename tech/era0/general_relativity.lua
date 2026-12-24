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
  status = "done",
  hidden_until = false,  -- visible from the start
  prerequisites = {"automation-science-pack"},
  count = 10,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "laboratory-speed", modifier = 0.02}},
  factoriopedia = true,  -- [gw-factoriopedia] in locale/en/tech-era0.cfg
  tip = true,  -- heads the mod's Tips and Tricks (prototypes/tips.lua)
  done = {
    "Write its Factoriopedia entry, which introduces strain as stretched space.",
  },
}
