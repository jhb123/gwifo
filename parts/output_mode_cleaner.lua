--[[
gw-output-mode-cleaner: unlocked by 2.24 DC readout and the output mode cleaner
(tech/era2/output_mode_cleaner.lua).
A small bow-tie cavity on a glass breadboard at the dark port, in the vertex chamber, that passes
only the signal's mode to the readout photodetectors. DC readout needs it.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-output-mode-cleaner",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-fused-silica", 2}, {"gw-sputtering-target", 2}, {"steel-plate", 5}, {"advanced-circuit", 5}}, time = 10},
  -- Its icon is modelled in art/parts/output_mode_cleaner.py: just render-parts output_mode_cleaner.
  graphics = "graphics/parts/output-mode-cleaner/",
  done = {
    "Without one in the vertex chamber, junk light (higher-order modes from mismatched arms and from scattering off the mirrors, and RF sidebands) reaches a DC or homodyne photodetector and adds shot noise that squeezing does not lower.",
    "Make its mirrors from polished fused silica and sputtering targets.",
  },
}
