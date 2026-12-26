--[[
gw-sputtering-target: unlocked by 1.28 Low-loss dielectric mirrors (tech/era1/low_loss_mirrors.lua).
A sputtering target: plates of tantala and silica on a steel backing, etched clean in acid, that
the coating chamber's ion beam wears away into a mirror's layers.
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-sputtering-target",
  kind = "item",  -- building, machine, tube, powered, tile, component or item (parts/README.md)
  stack_size = 50,
  status = "working",
  recipe = {ingredients = {{"steel-plate", 2}, {"gw-quartz-sand", 4}, {"sulfuric-acid", 20, "fluid"}}, time = 8, category = "chemistry"},
  -- Its icon is modelled in art/parts/sputtering_target.py: just render-parts sputtering_target.
  graphics = "graphics/parts/sputtering-target/",
  done = {
    "Made from steel, quartz sand and sulfuric acid in a chemical plant.",
  },
}
