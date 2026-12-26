--[[
gw-silicon-blank: unlocked by 2.40 Cryogenic silicon test masses (tech/era2/cryogenic_silicon_test_masses.lua).
A silicon blank: quartz sand reduced with coal and pulled as a single crystal, for a cold test mass.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-silicon-blank",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"gw-quartz-sand", 20}, {"coal", 10}}, time = 30, category = "chemistry"},
  -- Its icon is modelled in art/parts/silicon_blank.py: just render-parts silicon_blank.
  graphics = "graphics/parts/silicon-blank/",
  done = {
    "Reduced from quartz sand and coal in a chemical plant.",
  },
}
