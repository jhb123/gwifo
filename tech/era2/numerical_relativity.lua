--[[
2.4 Numerical relativity
techtree.md, era 2, kilometre scale: section "2.4 Numerical relativity".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.4",
  name = "gw-numerical-relativity",
  era = 2,
  strand = "Spine",
  priority = "optional",
  status = "done",
  icon = "processing-unit",  -- TODO(art): an icon of its own
  prerequisites = {"gw-matched-filtering"},
  count = 200,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},

  -- Runtime hooks (control stage).
  -- Each binary black hole detection writes one more unit of strain data, standing for
  -- parameter estimation, at the detector that heard it loudest.
  on_detection = function(force, detection)
    if detection.source == "bbh" then detection.record(1) end
  end,
}
