--[[
2.21 Point absorbers
techtree.md, era 2, kilometre scale: section "2.21 Point absorbers".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.21",
  name = "gw-point-absorbers",
  era = 2,
  strand = "A",
  priority = "cut first",
  status = "done",
  icon = "speed-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-thermal-compensation"},
  count = 200,
  packs = 3,
  data = "intermediate",
  recipes = {"gw-cleanroom"},
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  done = {
    "Optics installed outside a cleanroom carry point absorbers, which raise their absorbed power and lower the laser power they can take: test masses put into a chamber with no cleanroom (parts/cleanroom.lua) against it hold the arms to 400 kW, and a cold one absorbs three times as much.",
  },
}
