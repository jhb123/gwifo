--[[
1.18 The Schnupp asymmetry
techtree.md, era 1, prototypes: section "1.18 The Schnupp asymmetry".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.18",
  name = "gw-schnupp-asymmetry",
  era = 1,
  strand = "C",
  priority = "optional",
  status = "partial",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fringe-lock", "gw-power-recycling"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {readout_eff = 0.6},
  rewards = {{type = "inserter-stack-size-bonus", modifier = 1}},
  todo = {
    "Find the proceedings of Schnupp's 1988 talk before quoting it in game (techtree.md, open questions).",
  },
  done = {
    "Remove the separate modulation optics that 1.11 needs: before it, heterodyne readout modulates a reference beam split off the main beam, and that light is lost to the readout, which readout_eff counts.",
    "Raise readout_eff from 0.5 to 0.6, the light the separate modulation optics took; just calibrate-prototype still stays below 10 Mpc.",
  },
}
