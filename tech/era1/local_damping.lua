--[[
1.26 Local damping
techtree.md, era 1, prototypes: section "1.26 Local damping".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.26",
  name = "gw-local-damping",
  era = 1,
  strand = "B",
  priority = "cut first",
  status = "todo",
  icon = "gate",  -- TODO(art): an icon of its own
  prerequisites = {"gw-pendulum-suspension"},
  count = 30,
  packs = 2,
  data = "basic",
  rewards = {{type = "character-running-speed", modifier = 0.1}},
  todo = {
    "Shorten the time a prototype takes to relock after a disturbance.",
  },

  -- Runtime hooks (control stage).
  on_researched = function(force)
    -- TODO(game): Shorten the time a prototype takes to relock after a disturbance (RELOCK_TICKS in scripts/detector/observe.lua).
  end,
}
