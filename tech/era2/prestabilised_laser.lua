--[[
2.23 Pre-stabilised laser
techtree.md, era 2, kilometre scale: section "2.23 Pre-stabilised laser".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.23",
  name = "gw-prestabilised-laser",
  era = 2,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-nd-yag-laser", "gw-observatory-proposals", "chemical-science-pack"},
  count = 200,
  packs = 3,
  data = "basic",
  detector = {laser_watts = 125, freq = 0.001, wavelength = 1.064e-6},
  rewards = {{type = "character-crafting-speed", modifier = 0.25}},
  todo = {
    "Split into three levels, 10, 35 and 125 W, for initial, Enhanced and Advanced LIGO.",
  },
}
