--[[
2.23 Pre-stabilised laser
techtree.md, era 2, kilometre scale: section "2.23 Pre-stabilised laser".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.23",
  name = "gw-prestabilised-laser",  -- the levels share this locale key, and level 1 keeps the name saves know
  era = 2,
  strand = "C",
  priority = "keep",
  status = "done",
  icon = "laser",  -- TODO(art): an icon of its own
  packs = 3,
  data = "basic",
  rewards = {{type = "character-crafting-speed", modifier = 0.25}},
  -- Initial LIGO's 10 W laser, Enhanced LIGO's 35 W amplifier, and Advanced LIGO's
  -- pre-stabilised laser, which delivers 125 W. Each lowers the frequency noise too.
  levels = {
    {name = "gw-prestabilised-laser", prerequisites = {"gw-nd-yag-laser", "gw-observatory-proposals", "chemical-science-pack"},
     count = 200, detector = {laser_watts = 10, freq = 0.01, wavelength = 1.064e-6}},
    {name = "gw-prestabilised-laser-2", prerequisites = {"gw-prestabilised-laser", "gw-milestone-initial-ligo"},
     count = 300, data = "intermediate", detector = {laser_watts = 35, freq = 0.003}},
    {name = "gw-prestabilised-laser-3", prerequisites = {"gw-prestabilised-laser-2", "gw-thermal-compensation"},
     count = 500, data = "intermediate", detector = {laser_watts = 125, freq = 0.001}},
  },
  done = {
    "Split into three levels, 10, 35 and 125 W, for initial, Enhanced and Advanced LIGO.",
  },
}
