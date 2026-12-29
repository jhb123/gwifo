--[[
1.2 The Weiss report
techtree.md, era 1, prototypes: section "1.2 The Weiss report".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.2",
  name = "gw-interferometry",
  era = 1,
  strand = "Spine",
  priority = "keep",
  prerequisites = {"gw-interferometric-detection", "logistic-science-pack", "steel-processing", "engine"},
  count = 50,
  packs = 2,
  data = false,
  recipes = {"gw-prototype-vertex-chamber", "gw-prototype-end-chamber", "gw-prototype-beam-tube", "gw-prototype-turbo-pump", "gw-prototype-data-box", "gw-beam-splitter",
             "gw-grinding-mill", "gw-polishing-machine", "gw-quartz-sand", "gw-polishing-compound", "gw-glass-blank",
             "gw-polished-glass", "gw-seismometer"},
  rewards = {},
}
