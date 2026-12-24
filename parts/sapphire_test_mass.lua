--[[
gw-sapphire-test-mass: unlocked by K.3 Cryogenic sapphire (tech/kagra/cryogenic_sapphire.lua).
A sapphire crystal mirror. Its mechanical loss falls when it is cooled, and it conducts heat well.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-sapphire-test-mass",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "placeholder",
  recipe = {ingredients = {{"steel-plate", 10}, {"advanced-circuit", 2}}, time = 4},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "steel-plate", tint = {0.55, 0.7, 1.0}},
  graphics = nil,
  todo = {
    "A test mass for a KAGRA-type detector, whose thermal noise falls with `temperature`.",
  },
}
