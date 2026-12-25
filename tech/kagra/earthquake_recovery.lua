--[[
K.15 Earthquake recovery
techtree.md, the KAGRA track: section "K.15 Earthquake recovery".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.15",
  name = "gw-earthquake-recovery",
  era = "K",
  strand = "Spine",
  priority = "cut first",
  status = "done",
  icon = "gate",  -- TODO(art): an icon of its own
  prerequisites = {"gw-bkagra"},
  count = 200,
  packs = 3,
  data = "intermediate",
  rewards = {{type = "character-running-speed", modifier = 0.1}},
  done = {
    "A rare scripted event that knocks KAGRA-type detectors out of lock and damages their suspensions: an earthquake damages their Type-A towers, which must be repaired, and this technology halves the damage and the time to relock.",
    "Find a primary source for the damage from the 2024 Noto earthquake: ICRR's news item of 15 January 2024 reports KAGRA's vibration isolation systems severely affected.",
  },
}
