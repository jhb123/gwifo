--[[
1.20 The Mizuno limit
techtree.md, era 1, prototypes: section "1.20 The Mizuno limit".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.20",
  name = "gw-mizuno-limit",
  era = 1,
  strand = "C",
  priority = "optional",
  status = "done",
  icon = "advanced-combinators",  -- TODO(art): an icon of its own
  prerequisites = {"gw-signal-recycling", "gw-quantum-noise"},
  count = 80,
  packs = 2,
  data = "basic",
  detector = {sr_detuning = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},
  done = {
    "Add an `sr_detuning` dial to the status panel. Narrowing the band raises the peak, so a player can tune for the Crab pulsar near 59 Hz or for a broad inspiral, but not both.",
  },
}
