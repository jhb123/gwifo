--[[
K.7 Underground arms
techtree.md, the KAGRA track: section "K.7 Underground arms".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.7",
  name = "gw-underground-arms",
  era = "K",
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "uranium-mining",  -- TODO(art): an icon of its own
  prerequisites = {"gw-lcgt", "gw-kilometre-beam-tube"},
  count = 250,
  packs = 3,
  data = "intermediate",
  completes = {"gw-underground-siting"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
  done = {
    "Let beam tubes run through tunnel tiles. Every tile must be dug first, and the arm needs drainage along its length.",
  },
}
