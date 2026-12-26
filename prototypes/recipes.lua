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
  -- The cryogenic stations are the plain ones with a cryostat's shell and cold plumbing (a game choice).
  recipe("gw-cryogenic-vertex-chamber",
         {item("gw-vertex-chamber", 1), item("steel-plate", 40), item("pipe", 20), item("advanced-circuit", 10)}, 10),
  recipe("gw-cryogenic-end-station",
         {item("gw-end-station", 1), item("steel-plate", 30), item("pipe", 15), item("advanced-circuit", 8)}, 10),
  -- Repairing a Type-A tower that an earthquake damaged, by hand.
  {
    type = "recipe", name = "gw-repair-type-a-tower", enabled = false, energy_required = 5,
    icons = {{icon = "__gwifo__/graphics/parts/type-a-tower-damaged/icon.png", icon_size = 64}},
    subgroup = "gw-interferometer", order = "z[type-a-tower-repair]",
    ingredients = {item("gw-type-a-tower-damaged", 1), item("steel-plate", 20), item("iron-gear-wheel", 10)},
    results = {item("gw-type-a-tower", 1)},
    allow_productivity = false,
  },
  recipe("gw-data-recorder", {item("iron-chest", 1), item("electronic-circuit", 5)}, 2),
  recipe("gw-seismic-isolation-stack", {item("steel-plate", 10), item("iron-gear-wheel", 10)}, 5),
  -- The prototype's optics, from polished glass (parts/polished_glass.lua).
  recipe("gw-beam-splitter", {item("gw-polished-glass", 1), item("copper-plate", 2), item("electronic-circuit", 1)}, 4),
  recipe("gw-test-mass", {item("gw-polished-glass", 1), item("steel-plate", 5)}, 4),
  -- The prototype detector, from red and green science materials (a game choice).
  recipe("gw-prototype-beam-tube", {item("pipe", 1), item("iron-plate", 1)}, 0.5),
  recipe("gw-prototype-turbo-pump", {item("engine-unit", 1), item("electronic-circuit", 3), item("pipe", 2)}, 3),
  recipe("gw-prototype-ion-pump", {item("steel-plate", 2), item("copper-cable", 10), item("electronic-circuit", 3)}, 3),
  recipe("gw-prototype-laser", {item("electronic-circuit", 5), item("copper-cable", 10), item("iron-plate", 5)}, 5),
  recipe("gw-prototype-vertex-chamber", {item("steel-plate", 4), item("pipe", 4)}, 3),
  recipe("gw-prototype-end-chamber", {item("steel-plate", 3), item("pipe", 2)}, 3),
  recipe("gw-prototype-data-box", {item("iron-chest", 1), item("electronic-circuit", 5)}, 2),
  recipe("gw-photodetector", {item("electronic-circuit", 10), item("copper-cable", 10)}, 4),
})
