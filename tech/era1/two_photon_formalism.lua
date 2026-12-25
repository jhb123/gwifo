--[[
1.30 The two-photon formalism
techtree.md, era 1, prototypes: section "1.30 The two-photon formalism".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.30",
  name = "gw-two-photon-formalism",
  era = 1,
  strand = "C",
  priority = "optional",
  status = "done",
  icon = "discharge-defense-equipment",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quantum-noise"},
  count = 40,
  packs = 2,
  data = "basic",
  detector = {squeeze_angle = true},
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  done = {
    "Add the squeezing angle to the squeezer's interface (parts/squeezer.lua): without a filter cavity (2.27) the player must choose between cutting shot noise and cutting radiation-pressure noise.",
  },
}
