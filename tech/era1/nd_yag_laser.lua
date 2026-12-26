--[[
1.17 Nd:YAG ring laser
techtree.md, era 1, prototypes: section "1.17 Nd:YAG ring laser".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.17",
  name = "gw-nd-yag-laser",
  era = 1,
  strand = "C",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-argon-laser", "gw-pound-drever-hall"},
  count = 60,
  packs = 2,
  data = "basic",
  detector = {laser_watts = 5, wavelength = 1.064e-6},
  recipes = {"gw-laser"},
  rewards = {{type = "character-mining-speed", modifier = 0.5}},
  done = {
    "Remove the argon laser's power and water demand once 1.10 adds it.",
    "Unlock the Nd:YAG laser, the Mephisto model, which the prototype takes in place of its argon-ion laser.",
  },
}
