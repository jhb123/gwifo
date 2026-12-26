--[[
gw-filter-cavity: unlocked by 2.27 Frequency-dependent squeezing
(tech/era2/frequency_dependent_squeezing.lua).
A 300 m filter cavity, as at the LIGO sites in O4: the optics that rotate the squeezed light's
angle with frequency, put in the vertex chamber.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-filter-cavity",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-fused-silica", 2}, {"gw-sputtering-target", 4}, {"steel-plate", 50}, {"pipe", 20}, {"advanced-circuit", 10}}, time = 20},
  -- Its icon is modelled in art/parts/filter_cavity.py: just render-parts filter_cavity.
  graphics = "graphics/parts/filter-cavity/",
  done = {
    "Require one in the vertex chamber for frequency-dependent squeezing, in place of a run of beam tube.",
    "Make its two mirrors from polished fused silica and sputtering targets.",
  },
}
