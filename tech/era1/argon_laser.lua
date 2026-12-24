--[[
1.10 Argon-ion laser
techtree.md, era 1, prototypes: section "1.10 Argon-ion laser".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.10",
  name = "gw-argon-laser",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "laser-shooting-speed",  -- TODO(art): an icon of its own
  prerequisites = {"gw-interferometry"},
  count = 40,
  packs = 2,
  data = false,
  detector = {laser_watts = 0.5},
  recipes = {"gw-prototype-laser"},
  rewards = {},
  todo = {
    "Make the argon-ion laser draw heavy power and a flow of cooling water, which the Nd:YAG laser (1.17) removes.",
  },
}
