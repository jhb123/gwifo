--[[
gw-mode-cleaner: unlocked by 1.15 The mode cleaner (tech/era1/mode_cleaner.lua).
The input mode cleaner: a short triangular cavity in the vertex chamber, between the laser and
the beamsplitter, that lets only a steady, round beam through.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-mode-cleaner",
  kind = "component",  -- building, machine, component or item (parts/README.md)
  status = "working",
  recipe = {ingredients = {{"gw-polished-glass", 3}, {"steel-plate", 10}, {"pipe", 4}, {"electronic-circuit", 10}}, time = 10},
  -- Its icon is modelled in art/parts/mode_cleaner.py: just render-parts mode_cleaner.
  graphics = "graphics/parts/mode-cleaner/",
  done = {
    "A chamber between the laser and the vertex chamber that lowers the laser noise terms, in place of the research alone.",
    "Make it a component in the vertex chamber, so that the laser touches the chamber itself.",
    "Make its three mirrors from polished glass.",
  },
}
