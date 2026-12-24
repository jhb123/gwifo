--[[
2.33 Newtonian noise subtraction
techtree.md, era 2, kilometre scale: section "2.33 Newtonian noise subtraction".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.33",
  name = "gw-newtonian-noise-subtraction",  -- the levels share this locale key
  era = 2,
  strand = "B",
  priority = "keep",
  status = "partial",
  icon = "uranium-mining",  -- TODO(art): an icon of its own
  levels = {
    {name = "gw-newtonian-noise-subtraction", prerequisites = {"gw-newtonian-noise", "gw-milestone-aplus", "production-science-pack"}, count = 600, packs = 4, data = "cosmological", data_per_unit = 2, detector = {nn = 0.33}, recipes = {"gw-seismometer"}, rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.15}}},
    {name = "gw-newtonian-noise-subtraction-2", prerequisites = {"gw-newtonian-noise-subtraction", "gw-milestone-asharp", "utility-science-pack"}, count = 1000, packs = 5, data = "cosmological", data_per_unit = 2, detector = {nn = 0.1}, rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.2}}},
  },
  todo = {
    "Make seismometers (parts/seismometer.lua) placed round the end stations what lowers `nn`.",
  },
}
