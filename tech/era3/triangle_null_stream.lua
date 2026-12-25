--[[
3.3 The triangle and the null stream
techtree.md, era 3, third generation: section "3.3 The triangle and the null stream".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.3",
  name = "gw-triangle-null-stream",
  era = 3,
  strand = "Spine",
  priority = "optional",
  status = "done",
  icon = "effect-transmission",  -- TODO(art): an icon of its own
  prerequisites = {"gw-third-generation-studies"},
  count = 1500,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  rewards = {{type = "laboratory-speed", modifier = 0.2}},
  done = {
    "Recognise a triangular layout of three interferometers, and count it as two detectors for the network bonus: three kilometre detectors whose main chambers are 10 to 600 tiles apart, in a triangle with no side more than a quarter longer than another (shared/network.lua).",
  },
}
