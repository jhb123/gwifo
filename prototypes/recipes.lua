local function recipe(name, ingredients, time, count)
  return {
    type = "recipe",
    name = name,
    enabled = false,
    energy_required = time or 2,
    ingredients = ingredients,
    results = {{type = "item", name = name, amount = count or 1}}
  }
end

local function item(name, n) return {type = "item", name = name, amount = n} end

data:extend({
  recipe("gw-beam-tube", {item("steel-plate", 2), item("pipe", 1)}, 1, 2),
  -- Pump chambers (ingredients are a game choice).
  recipe("gw-pump-turbo", {item("steel-plate", 10), item("engine-unit", 4), item("electronic-circuit", 10), item("pipe", 4)}, 5),
  recipe("gw-pump-ion", {item("steel-plate", 10), item("copper-cable", 40), item("electronic-circuit", 15)}, 5),
  recipe("gw-pump-cryo", {item("steel-plate", 15), item("pipe", 10), item("advanced-circuit", 5), item("storage-tank", 1)}, 8),
  recipe("gw-pump-tsp", {item("steel-plate", 10), item("advanced-circuit", 10), item("copper-plate", 20)}, 8),
  recipe("gw-pump-neg", {item("steel-plate", 10), item("processing-unit", 5), item("low-density-structure", 2)}, 10),
  recipe("gw-laser", {item("electronic-circuit", 15), item("copper-cable", 20), item("steel-plate", 5)}, 10),
  recipe("gw-vertex-chamber", {item("steel-plate", 25), item("pipe", 10)}, 5),
  recipe("gw-end-station", {item("steel-plate", 20), item("pipe", 6)}, 5),
  recipe("gw-data-recorder", {item("iron-chest", 1), item("electronic-circuit", 5)}, 2),
  recipe("gw-seismic-isolation-stack", {item("steel-plate", 10), item("iron-gear-wheel", 10)}, 5),
  recipe("gw-beam-splitter", {item("electronic-circuit", 2), item("copper-plate", 5)}, 4),
  recipe("gw-test-mass", {item("steel-plate", 10), item("copper-plate", 5)}, 4),
  recipe("gw-photodetector", {item("electronic-circuit", 10), item("copper-cable", 10)}, 4),
})
