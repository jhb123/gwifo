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
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kamioka", "gw-cryogenic-sapphire", "gw-cryocoolers"},
  count = 200,
  packs = 3,
  data = "basic",
  class_detector = {prototype = {temperature = 20}},  -- applies only to that detector class
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "A cooled prototype that writes tier 1 strain data and shows the suspension thermal term falling as its mirrors cool: prototype detectors may run at 20 K.",
  },
}
