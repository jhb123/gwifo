--[[
2.39 2 µm laser
techtree.md, era 2, kilometre scale: section "2.39 2 µm laser".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.39",
  name = "gw-2-micron-laser",
  era = 2,
  strand = "C",
  priority = "optional",
  status = "done",
  icon = "laser-weapons-damage",  -- TODO(art): an icon of its own
  prerequisites = {"gw-prestabilised-laser-3", "gw-milestone-asharp", "utility-science-pack"},
  count = 1000,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  detector = {laser_watts = 300, scatter = 0.04, wavelength = 2e-6},
  rewards = {{type = "laboratory-productivity", modifier = 0.1}},
}
