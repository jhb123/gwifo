--[[
1.28 Low-loss dielectric mirrors
techtree.md, era 1, prototypes: section "1.28 Low-loss dielectric mirrors".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.28",
  name = "gw-low-loss-mirrors",
  era = 1,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "solar-energy",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fused-silica"},
  count = 50,
  packs = 2,
  data = "basic",
  detector = {mirror_r = 0.9999},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
}
