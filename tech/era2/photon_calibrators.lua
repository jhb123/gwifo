--[[
2.7 Photon calibrators
techtree.md, era 2, kilometre scale: section "2.7 Photon calibrators".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.7",
  name = "gw-photon-calibrators",
  era = 2,
  strand = "Spine",
  priority = "cut first",
  status = "todo",
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  count = 150,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  todo = {
    "Raise the strain data yield from each detection.",
  },

  -- Runtime hooks (control stage).
  on_detection = function(force, detection)
    -- TODO(game): Raise the strain data each detection writes.
  end,
}
