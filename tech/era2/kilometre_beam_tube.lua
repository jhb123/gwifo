--[[
2.1 Kilometre beam tube
techtree.md, era 2, kilometre scale: section "2.1 Kilometre beam tube".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.1",
  name = "gw-kilometre-beam-tube",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "fluid-handling",  -- TODO(art): an icon of its own
  prerequisites = {"gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-beam-tube", "gw-pump-turbo"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
}
