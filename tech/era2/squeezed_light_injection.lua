--[[
2.26 Squeezed-light injection
techtree.md, era 2, kilometre scale: section "2.26 Squeezed-light injection".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.26",
  name = "gw-squeezed-light-injection",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-squeezed-light", "gw-output-mode-cleaner"},
  count = 250,
  packs = 3,
  data = "intermediate",
  detector = {squeeze_db = 3},
  recipes = {"gw-squeezer"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "Make the squeezer (parts/squeezer.lua) beside the vertex what sets `squeeze_db`, instead of the research alone.",
    "Put the squeezer in the laser, whose light pumps it, in place of beside the vertex chamber.",
  },
}
