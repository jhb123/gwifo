--[[
1.12 Herriott delay lines
techtree.md, era 1, prototypes: section "1.12 Herriott delay lines".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.12",
  name = "gw-delay-lines",  -- the levels share this locale key
  era = 1,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "lamp",  -- TODO(art): an icon of its own
  packs = 2,
  data = "basic",
  levels = {
    {name = "gw-delay-lines-1", prerequisites = {"gw-fringe-lock"}, count = 30, detector = {passes = 4}, rewards = {{type = "laboratory-speed", modifier = 0.1}}},
    {name = "gw-delay-lines-2", prerequisites = {"gw-delay-lines-1"}, count = 80, detector = {passes = 16}, rewards = {{type = "laboratory-speed", modifier = 0.15}}},
    {name = "gw-delay-lines-3", prerequisites = {"gw-delay-lines-2"}, count = 150, detector = {passes = 64}, rewards = {{type = "laboratory-speed", modifier = 0.2}}},
  },
  todo = {
    "Add a scattered-light penalty that grows with `passes` (light scattered between the spots).",
  },
}
