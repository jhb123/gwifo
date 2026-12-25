--[[
gw-cleanroom: unlocked by 2.21 Point absorbers (tech/era2/point_absorbers.lua).
A soft-walled cleanroom that stands against a test-mass chamber while its optics go in.
Optics put into a kilometre detector's chamber with no cleanroom against it carry point
absorbers: micron-sized specks that heat under the beam, so the chamber's optics take no
more than POINT_ABSORBER_ARM_W of arm power and a cold one absorbs more of the beam
(scripts/detector/fittings.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-cleanroom",
  kind = "building",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  size = 3,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 10}, {"plastic-bar", 20}, {"electronic-circuit", 5}}, time = 10},
  -- Base-game art until it has its own. TODO(art): render it, put it in graphics/, and set `graphics`.
  placeholder = {icon = "plastic-bar", tint = {0.95, 0.95, 1.0}},
  graphics = nil,
  done = {
    "Keep point absorbers off the optics put into the test-mass chamber it stands against.",
  },
}
