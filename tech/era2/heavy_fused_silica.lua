--[[
2.16 Heavy fused silica test masses
techtree.md, era 2, kilometre scale: section "2.16 Heavy fused silica test masses".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.16",
  name = "gw-heavy-fused-silica",
  era = 2,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "steel-processing",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fused-silica", "gw-initial-ligo"},
  count = 200,
  packs = 3,
  data = "intermediate",
  detector = {mass = 40},
  rewards = {{type = "character-crafting-speed", modifier = 0.1}},
}
