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
  status = "done",
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-initial-ligo"},
  count = 150,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "laboratory-productivity", modifier = 0.02}},
  done = {
    "Raise the strain data yield from each detection.",
  },

  -- Runtime hooks (control stage).
  -- A calibrated detector knows its strain to a few per cent, so each detection is worth
  -- more: one more unit of strain data, and another for each 32 of its SNR.
  on_detection = function(force, detection)
    detection.record(1 + math.floor((detection.snr or 0) / 32))
  end,
}
