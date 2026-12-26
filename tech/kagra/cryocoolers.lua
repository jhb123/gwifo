--[[
K.4 Low-vibration cryocoolers
techtree.md, the KAGRA track: section "K.4 Low-vibration cryocoolers".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.4",
  name = "gw-cryocoolers",
  era = "K",
  strand = "B",
  priority = "keep",
  status = "done",
  prerequisites = {"gw-cryogenic-sapphire"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-cryocooler", "gw-cryogenic-vertex-chamber", "gw-cryogenic-end-station"},
  detector = {cooler_damping = true},
  rewards = {{type = "character-running-speed", modifier = 0.1}},
  done = {
    "Unlock the cryocooler (parts/cryocooler.lua), which consumes power. Without this technology a cryocooler adds a vibration line to the test mass it cools.",
  },
}
