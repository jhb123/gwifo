--[[
K.1 TAMA300
techtree.md, the KAGRA track: section "K.1 TAMA300".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.1",
  name = "gw-tama300",
  era = "K",
  strand = "Spine",
  priority = "optional",
  status = "done",
  icon = "radar",  -- TODO(art): an icon of its own
  prerequisites = {"gw-fabry-perot-cavities", "gw-power-recycling", "gw-observatory-proposals", "chemical-science-pack"},
  count = 150,
  packs = 3,
  data = "basic",
  -- The kilometre detector's parts, before initial LIGO: arms longer than TAMA_ARM need the
  -- kilometre beam tube (2.1), scripts/detector/underground.lua.
  recipes = {"gw-vertex-chamber", "gw-end-station", "gw-laser", "gw-data-recorder", "gw-beam-tube", "gw-pump-turbo"},
  rewards = {{type = "laboratory-speed", modifier = 0.05}},
  done = {
    "Unlock a 15-tile detector that runs at room temperature and writes tier 1 strain data: the kilometre detector's parts, whose arms may be 15 tiles long until the kilometre beam tube (2.1).",
  },
}
