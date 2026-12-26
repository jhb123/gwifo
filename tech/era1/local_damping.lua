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
  prerequisites = {"gw-pendulum-suspension"},
  count = 30,
  packs = 2,
  data = "basic",
  detector = {relock = 4, stage_q = 3},  -- shadow sensors and coil drivers damp the swing
  rewards = {{type = "character-running-speed", modifier = 0.1}},
}
