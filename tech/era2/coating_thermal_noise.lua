--[[
2.17 Coating thermal noise
techtree.md, era 2, kilometre scale: section "2.17 Coating thermal noise".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.17",
  name = "gw-coating-thermal-noise",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "flammables",  -- TODO(art): an icon of its own
  prerequisites = {"gw-thermal-noise-theory", "gw-initial-ligo"},
  count = 150,
  packs = 3,
  data = "intermediate",
  reveals = {"coating"},
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},
  done = {
    "Show the coating thermal term here rather than with 1.6, and explain why the beam is made large.",
  },
}
