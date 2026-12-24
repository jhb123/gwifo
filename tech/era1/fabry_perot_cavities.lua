--[[
1.13 Fabry-Perot arm cavities
techtree.md, era 1, prototypes: section "1.13 Fabry-Perot arm cavities".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.13",
  name = "gw-fabry-perot-cavities",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "partial",
  icon = "effect-transmission",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fringe-lock", "gw-low-loss-mirrors"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {finesse = 150},
  recipes = {"gw-input-test-mass"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  todo = {
    "Require an input test mass (parts/input_test_mass.lua) in the vertex chamber once finesse is above 0.",
  },
}
