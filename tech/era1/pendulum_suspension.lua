--[[
1.22 Pendulum suspension
techtree.md, era 1, prototypes: section "1.22 Pendulum suspension".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.22",
  name = "gw-pendulum-suspension",
  era = 1,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "steel-axe",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry"},
  count = 40,
  packs = 2,
  data = false,
  detector = {mass = 10},
  recipes = {"gw-test-mass"},
  rewards = {},
}
