--[[
1.4 The binary pulsar
techtree.md, era 1, prototypes: section "1.4 The binary pulsar".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.4",
  name = "gw-binary-pulsar",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "partial",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry"},
  count = 30,
  packs = 2,
  data = "basic",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  todo = {
    "Unlock the compact binary inspiral as a source type in the Factoriopedia, with the chirp shape of its signal.",
  },
}
