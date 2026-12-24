--[[
0.3 Gravitational waves and the quadrupole formula
techtree.md, era 0, the prologue: section "0.3 Gravitational waves and the quadrupole formula".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.3",
  name = "gw-quadrupole-formula",
  era = 0,
  strand = "Spine",
  priority = "keep",
  status = "partial",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-general-relativity"},
  count = 20,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "laboratory-speed", modifier = 0.02}},
  todo = {
    "Unlock the strain explainer: a passing wave changes an arm's length L by Delta L, and the detector measures h = Delta L / L.",
  },
}
