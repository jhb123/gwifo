--[[
1.23 Passive isolation stacks
techtree.md, era 1, prototypes: section "1.23 Passive isolation stacks".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.23",
  name = "gw-seismic-isolation",  -- the levels share this locale key
  era = 1,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "mining-productivity",  -- TODO(art): an icon of its own
  packs = 2,
  data = "basic",
  levels = {
    {name = "gw-seismic-isolation-1", prerequisites = {"gw-pendulum-suspension"}, count = 40, detector = {max_stages = 2}, recipes = {"gw-seismic-isolation-stack"}, rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}}},
    {name = "gw-seismic-isolation-2", prerequisites = {"gw-seismic-isolation-1"}, count = 100, detector = {max_stages = 3}, rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}}},
  },
}
