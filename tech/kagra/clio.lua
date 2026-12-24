--[[
K.5 CLIO
techtree.md, the KAGRA track: section "K.5 CLIO".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.5",
  name = "gw-clio",
  era = "K",
  strand = "Spine",
  priority = "keep",
  status = "todo",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kamioka", "gw-cryogenic-sapphire", "gw-cryocoolers"},
  count = 200,
  packs = 3,
  data = "basic",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  todo = {
    "A 5-tile cryogenic prototype that writes tier 1 strain data and shows the suspension thermal term falling as its mirrors cool.",
    "Needs a KAGRA-type detector class in shared/detectors.lua (underground, cryostats, Type-A towers).",
  },
}
