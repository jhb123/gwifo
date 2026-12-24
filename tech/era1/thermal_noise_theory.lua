--[[
1.6 Thermal noise theory
techtree.md, era 1, prototypes: section "1.6 Thermal noise theory".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.6",
  name = "gw-thermal-noise-theory",
  era = 1,
  strand = "A",
  priority = "keep",
  status = "done",
  icon = "flammables",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry"},
  count = 30,
  packs = 2,
  data = "basic",
  reveals = {"suspension", "coating"},
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
}
