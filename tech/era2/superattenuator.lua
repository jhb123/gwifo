--[[
2.11 The Virgo superattenuator
techtree.md, era 2, kilometre scale: section "2.11 The Virgo superattenuator".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.11",
  name = "gw-superattenuator",
  era = 2,
  strand = "B",
  priority = "optional",
  status = "done",
  icon = "mining-productivity",  -- TODO(art): an icon of its own
  prerequisites = {"gw-seismic-isolation-2", "gw-observatory-proposals", "chemical-science-pack"},
  count = 200,
  packs = 3,
  data = "basic",
  recipes = {"gw-superattenuator"},
  detector = {superattenuator = true},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
  done = {
    "Make the superattenuator (parts/superattenuator.lua) an alternative to active isolation (2.12): it lowers `ground` without power but takes a tall building over each chamber.",
  },
}
