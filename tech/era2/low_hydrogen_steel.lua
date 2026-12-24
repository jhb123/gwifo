--[[
2.8 Low-hydrogen stainless steel
techtree.md, era 2, kilometre scale: section "2.8 Low-hydrogen stainless steel".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.8",
  name = "gw-low-hydrogen-steel",
  era = 2,
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "steel-processing",  -- TODO(art): an icon of its own
  prerequisites = {"gw-ultra-high-vacuum", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  detector = {h2_outgassing = 1e-12},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
}
