--[[
2.2 The initial LIGO configuration
techtree.md, era 2, kilometre scale: section "2.2 The initial LIGO configuration".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era2.cfg.
]]

return {
  id = "2.2",
  name = "gw-initial-ligo",
  era = 2,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "laser",  -- TODO(art): an icon of its own
  prerequisites = {"gw-kilometre-beam-tube", "gw-prestabilised-laser", "gw-schnupp-asymmetry"},
  count = 200,
  packs = 3,
  data = "basic",
  detector = {pulsar = true},
  recipes = {"gw-vertex-chamber", "gw-end-station", "gw-laser", "gw-data-recorder"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
  done = {
    "Check that a detector has every part of this configuration before it can lock at kilometre scale.",
    "Checked with just check-tree: a detector paid for in basic data reaches 10 Mpc with 50-tile arms and 44 Mpc with 200, so 2.2 needs no finesse or recycling of its own.",
  },
}
