--[[
K.2 Going underground at Kamioka
techtree.md, the KAGRA track: section "K.2 Going underground at Kamioka".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.2",
  name = "gw-kamioka",
  era = "K",
  strand = "B",
  priority = "keep",
  status = "done",
  icon = "uranium-mining",  -- TODO(art): an icon of its own
  prerequisites = {"gw-observatory-proposals", "gw-seismic-isolation-2", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  recipes = {"gw-tunnel", "gw-drainage-pump"},
  rewards = {{type = "mining-drill-productivity-bonus", modifier = 0.05}},
  done = {
    "Make the tunnel (parts/tunnel.lua) a tile the player digs, which yields stone. Parts inside see lower `ground` and factory vibration, and the tunnel needs drainage pumps (parts/drainage_pump.lua).",
  },
}
