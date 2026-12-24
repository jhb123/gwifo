--[[
1.1 Interferometric detection
techtree.md, era 1, prototypes: section "1.1 Interferometric detection".
Researching it reveals the rest of era 1.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.1",
  name = "gw-interferometric-detection",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  hidden_until = "gw-general-relativity",
  prerequisites = {"gw-weber-bar"},
  research_trigger = {type = "craft-item", item = "gw-basic-strain-data"},
  rewards = {},
}
