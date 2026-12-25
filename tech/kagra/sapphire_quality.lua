--[[
K.14 Sapphire quality
techtree.md, the KAGRA track: section "K.14 Sapphire quality".
Fields and hooks: tech/README.md. Name and description: locale/en/tech-kagra.cfg.
]]

return {
  id = "K.14",
  name = "gw-sapphire-quality",
  era = "K",
  strand = "A",
  priority = "optional",
  status = "done",
  icon = "productivity-module-3",  -- TODO(art): an icon of its own
  prerequisites = {"gw-cryogenic-sapphire"},
  count = 200,
  packs = 3,
  data = "intermediate",
  detector = {absorption = 0.5},
  rewards = {{type = "laboratory-productivity", modifier = 0.03}},
  done = {
    "Give each sapphire test mass an absorption value; a better one leaves more of the heat budget for laser power. Each quality level of the item lowers it, and so does this technology.",
  },
}
