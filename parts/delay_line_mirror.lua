--[[
gw-delay-line-mirror: unlocked by 1.12 Herriott delay lines (tech/era1/delay_lines.lua).
The near mirror of an arm's delay line, in the prototype's main chamber. The beam enters through a hole in it, and
folds between it and the test mass at the far end, on a ring of separate spots.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-delay-line-mirror",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  recipe = {ingredients = {{"gw-polished-glass", 1}, {"steel-plate", 2}}, time = 4},
  -- Its icon is modelled in art/parts/delay_line_mirror.py: just render-parts delay_line_mirror.
  graphics = "graphics/parts/delay-line-mirror/",
}
