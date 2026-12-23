-- Items. Placeholder art, tinted base-game icons, except where own_icon is used.

local function icon(path, tint)
  return {{icon = "__base__/graphics/icons/" .. path, icon_size = 64, tint = tint}}
end

-- Rendered in Blender (art/ham-chamber).
local function own_icon(name)
  return {{icon = "__gwifo__/graphics/icons/" .. name .. ".png", icon_size = 64}}
end

data:extend({
  {
    type = "item-subgroup",
    name = "gw-interferometer",
    group = "production",
    order = "z[gw]"
  },

  {
    type = "item-subgroup",
    name = "gw-prototype",
    group = "production",
    order = "y[gw-prototype]"
  },

  -- Placeable parts
  {
    type = "item", name = "gw-beam-tube",
    icons = own_icon("beam-tube"),
    subgroup = "gw-interferometer", order = "a[beam-tube]",
    place_result = "gw-beam-tube", stack_size = 100
  },
  {
    type = "item", name = "gw-laser",
    icons = icon("accumulator.png", {1.0, 0.35, 0.3}),
    subgroup = "gw-interferometer", order = "c[laser]",
    place_result = "gw-laser", stack_size = 10
  },
  {
    type = "item", name = "gw-vertex-chamber",
    icons = own_icon("vertex-chamber"),
    subgroup = "gw-interferometer", order = "d[vertex-chamber]",
    place_result = "gw-vertex-chamber", stack_size = 10
  },
  {
    type = "item", name = "gw-end-station",
    icons = own_icon("end-station"),
    subgroup = "gw-interferometer", order = "e[end-station]",
    place_result = "gw-end-station", stack_size = 10
  },
  {
    type = "item", name = "gw-data-recorder",
    icons = icon("steel-chest.png", {0.8, 0.6, 1.0}),
    subgroup = "gw-interferometer", order = "f[data-recorder]",
    place_result = "gw-data-recorder", stack_size = 10
  },

  -- Components that go inside the chambers
  {
    type = "item", name = "gw-seismic-isolation-stack",
    icons = icon("iron-gear-wheel.png", {0.7, 0.8, 1.0}),
    subgroup = "gw-interferometer", order = "g[seismic-isolation-stack]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-beam-splitter",
    icons = icon("electronic-circuit.png", {0.6, 1.0, 1.0}),
    subgroup = "gw-interferometer", order = "h[beam-splitter]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-test-mass",
    icons = icon("steel-plate.png", {1.0, 1.0, 0.8}),
    subgroup = "gw-interferometer", order = "i[test-mass]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-photodetector",
    icons = icon("advanced-circuit.png", {1.0, 0.7, 0.4}),
    subgroup = "gw-interferometer", order = "j[photodetector]",
    stack_size = 10
  },
})

-- Prototype detector: hand-built, 1x1 parts (shared/detectors.lua).
do
  local parts = {
    {"beam-tube", "pipe.png", {0.85, 0.9, 1.0}, 100},
    {"turbo-pump", "pump.png", {0.45, 0.6, 1.0}, 20},
    {"ion-pump", "accumulator.png", {0.95, 0.5, 0.25}, 20},
    {"laser", "small-lamp.png", {0.4, 1.0, 0.5}, 10},
    {"vertex-chamber", "steel-chest.png", {0.6, 0.75, 1.0}, 10},
    {"end-chamber", "steel-chest.png", {1.0, 0.85, 0.5}, 10},
    {"data-box", "iron-chest.png", {0.6, 1.0, 0.8}, 10},
  }
  local items = {}
  for i, part in ipairs(parts) do
    local name = "gw-prototype-" .. part[1]
    items[i] = {
      type = "item", name = name, icons = icon(part[2], part[3]),
      subgroup = "gw-prototype", order = "a[" .. i .. "]",
      place_result = name, stack_size = part[4],
    }
  end
  data:extend(items)
end

-- Pump chambers, one per type (scripts/vacuum.lua), with icons rendered in Blender
-- (just render-pumps), or tinted placeholders until they are.
do
  local rendered = next(require("prototypes.pump_sprite_data")) ~= nil
  local tints = {
    ["gw-pump-turbo"] = {0.45, 0.6, 1.0}, ["gw-pump-ion"] = {0.95, 0.5, 0.25},
    ["gw-pump-cryo"] = {0.6, 0.95, 1.0}, ["gw-pump-tsp"] = {0.75, 0.75, 0.8},
    ["gw-pump-neg"] = {0.55, 1.0, 0.55},
  }
  local order = {"gw-pump-turbo", "gw-pump-ion", "gw-pump-cryo", "gw-pump-tsp", "gw-pump-neg"}
  local items = {}
  for i, name in ipairs(order) do
    items[i] = {
      type = "item", name = name,
      icons = rendered and own_icon(name:gsub("^gw%-", "")) or icon("accumulator.png", tints[name]),
      subgroup = "gw-interferometer", order = "b[pump-" .. i .. "]",
      place_result = name, stack_size = 20,
    }
  end
  data:extend(items)
end

-- Strain data: the science packs that detectors produce (shared/strain_data.lua). Copy
-- red science so they pick up the right prototype type (tool or item) for this game version.
local red = data.raw.tool and data.raw.tool["automation-science-pack"]
  or data.raw.item["automation-science-pack"]
local Strain = require("shared.strain_data")
for _, d in ipairs({{Strain.BASIC, "z[gw-strain-data]-a", {0.55, 0.8, 1.0}, "B"},
                    {Strain.INTERMEDIATE, "z[gw-strain-data]-b", {0.3, 1.0, 0.6}, "G"}}) do
  local strain = table.deepcopy(red)
  strain.name = d[1]
  strain.localised_name = nil
  strain.localised_description = nil
  strain.icon = nil
  strain.icons = {{icon = "__base__/graphics/icons/automation-science-pack.png", icon_size = 64, tint = d[3]}}
  strain.subgroup = "science-pack"
  strain.order = d[2]
  strain.color_hint = {text = d[4]}
  strain.random_tint_color = nil
  data:extend({strain})
end
