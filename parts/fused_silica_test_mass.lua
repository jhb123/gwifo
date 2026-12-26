--[[
gw-fused-silica-test-mass: unlocked by 1.27 Fused silica test masses (tech/era1/fused_silica.lua).
A test mass of fused silica for an end station. Its low mechanical loss is what lets the
suspension research lower `susp`: with a steel test mass the thermal noise stays at its
default (scripts/detector/fittings.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-fused-silica-test-mass",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-fused-silica", 1}, {"steel-plate", 2}}, time = 4},
  -- Its icon is modelled in art/parts/fused_silica_test_mass.py: just render-parts fused_silica_test_mass.
  graphics = "graphics/parts/fused-silica-test-mass/",
  done = {
    "Hold one in each end station in place of the steel test mass, so that suspension research lowers `susp`.",
    "Make it from a polished fused silica substrate.",
  },
}
