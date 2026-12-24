--[[
0.4 Do gravitational waves exist?
techtree.md, era 0, the prologue: section "0.4 Do gravitational waves exist?".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era0.cfg.
]]

return {
  id = "0.4",
  name = "gw-do-waves-exist",
  era = 0,
  strand = "Spine",
  priority = "cut first",
  status = "done",
  icon = "automation-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-quadrupole-formula"},
  count = 10,
  packs = 1,
  data = false,
  time = 15,
  rewards = {{type = "character-mining-speed", modifier = 0.1}},
}
