--[[
2.25 Resonant sideband extraction
techtree.md, era 2, kilometre scale: section "2.25 Resonant sideband extraction".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.25",
  name = "gw-resonant-sideband-extraction",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "effect-transmission",  -- TODO(art): an icon of its own
  prerequisites = {"gw-signal-recycling", "gw-output-mode-cleaner"},
  count = 200,
  packs = 3,
  data = "intermediate",
  detector = {rse = true},
  rewards = {{type = "laboratory-speed", modifier = 0.2}, {type = "worker-robot-speed", modifier = 0.1}},
}
