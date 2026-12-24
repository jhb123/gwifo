--[[
3.4 The xylophone
techtree.md, era 3, third generation: section "3.4 The xylophone".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era3.cfg.
]]

return {
  id = "3.4",
  name = "gw-xylophone",
  era = 3,
  strand = "C",
  priority = "optional",
  status = "todo",
  icon = "lamp",  -- TODO(art): an icon of its own
  prerequisites = {"gw-third-generation-studies"},
  count = 1500,
  packs = 5,
  data = "cosmological",
  data_per_unit = 2,
  rewards = {{type = "laboratory-speed", modifier = 0.2}},
  todo = {
    "Let two detectors share one site and combine their noise curves; the low-frequency one needs cold test masses (2.40 or 2.43).",
  },
}
