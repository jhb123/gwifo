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
  status = "todo",
  icon = "circuit-network",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fringe-lock", "gw-power-recycling"},
  count = 60,
  packs = 2,
  data = "basic",
  rewards = {{type = "inserter-stack-size-bonus", modifier = 1}},
  todo = {
    "Remove the separate modulation optics that 1.11 needs.",
    "Raise `readout_eff`; techtree.md gives no figure, and the prototype's calibration (just calibrate-prototype) must still stay below 10 Mpc.",
    "Find the proceedings of Schnupp's 1988 talk before quoting it in game (techtree.md, open questions).",
  },
}
