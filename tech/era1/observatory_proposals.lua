--[[
1.9 The LIGO and Virgo proposals
techtree.md, era 1, prototypes: section "1.9 The LIGO and Virgo proposals".
Researching it reveals the rest of the tree: eras 2 and 3 and the KAGRA track.
Fields and hooks: tech/README.md. Name and description: locale/en/tech-era1.cfg.
]]

return {
  id = "1.9",
  name = "gw-observatory-proposals",
  era = 1,
  strand = "Spine",
  priority = "keep",
  status = "done",
  icon = "production-science-pack",  -- TODO(art): an icon of its own
  prerequisites = {"gw-orbital-decay", "gw-fabry-perot-cavities", "gw-power-recycling", "gw-seismic-isolation-2", "gw-ultra-high-vacuum", "gw-fused-silica"},
  count = 150,
  packs = 2,
  data = "basic",
  recipes = {"gw-pump-ion"},
  rewards = {{type = "laboratory-speed", modifier = 0.1}},
}
