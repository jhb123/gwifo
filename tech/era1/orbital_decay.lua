--[[
1.5 Orbital decay of the binary pulsar
techtree.md, era 1, prototypes: section "1.5 Orbital decay of the binary pulsar".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.5",
  name = "gw-orbital-decay",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-binary-pulsar"},
  count = 50,
  packs = 2,
  data = "basic",
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
