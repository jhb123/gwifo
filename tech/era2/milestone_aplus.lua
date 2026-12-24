--[[
M2.10 Milestone: A+ design sensitivity
techtree.md, era 2, kilometre scale: M2.10, in the list of the era's milestones.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "M2.10",
  name = "gw-milestone-aplus",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  milestone = true,
  icon = "kovarex-enrichment-process",  -- TODO(art): an icon of its own
  prerequisites = {"gw-advanced-ligo", "gw-frequency-dependent-squeezing", "gw-balanced-homodyne-readout", "gw-low-loss-coatings", "gw-scattered-light-baffles"},
  trigger = {range = 325},
  rewards = {{type = "laboratory-productivity", modifier = 0.15}, {type = "mining-drill-productivity-bonus", modifier = 0.15}},
}
