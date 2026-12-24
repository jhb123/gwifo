--[[
2.12 Active seismic isolation
techtree.md, era 2, kilometre scale: section "2.12 Active seismic isolation".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.12",
  name = "gw-active-seismic-isolation",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "advanced-material-processing-2",  -- TODO(art): an icon of its own
  prerequisites = {"gw-seismic-isolation-2", "gw-initial-ligo"},
  count = 200,
  packs = 3,
  data = "basic",
  detector = {ground = 0.01},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.1}},
}
