--[[
3.1 Third-generation design studies
techtree.md, era 3, third generation: section "3.1 Third-generation design studies".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.1",
  name = "gw-third-generation-studies",
  era = 3,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "space-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-milestone-first-detection", "utility-science-pack"},
  count = 1000,
  packs = 5,
  data = "intermediate",
  data_per_unit = 2,
  rewards = {{type = "laboratory-productivity", modifier = 0.1}},
}
