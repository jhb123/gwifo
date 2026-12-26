-- Items, each with an icon rendered in Blender (art/).

local function own_icon(name)
  return {{icon = "__gwifo__/graphics/icons/" .. name .. ".png", icon_size = 64}}
end

data:extend({
  -- The mod's own tab in the crafting menu and Factoriopedia, its rows in the order the
  -- player meets them: strain data and the parts (the Weber bar first), the prototype,
  -- then the kilometre detector. Its icon is the Weber bar (art/icons/icons.py).
  {
    type = "item-group",
    name = "gwifo",
    order = "z[gwifo]",
    icon = "__gwifo__/graphics/item-group/gwifo.png",
    icon_size = 128,
  },
  {type = "item-subgroup", name = "gw-strain-data", group = "gwifo", order = "a"},
  {type = "item-subgroup", name = "gw-prototype", group = "gwifo", order = "c"},
  {type = "item-subgroup", name = "gw-interferometer", group = "gwifo", order = "d"},

  -- Placeable parts
  {
    type = "item", name = "gw-beam-tube",
    icons = own_icon("beam-tube"),
    subgroup = "gw-interferometer", order = "a[beam-tube]",
    place_result = "gw-beam-tube", stack_size = 100
  },
  {
    type = "item", name = "gw-laser",
    icons = own_icon("laser-mephisto"),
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
  -- The cryogenic stations (scripts/detector/cryogenics.lua), drawn by just render-cryo.
  {
    type = "item", name = "gw-cryogenic-vertex-chamber",
    icons = own_icon("cryogenic-vertex-chamber"),
    subgroup = "gw-interferometer", order = "d[vertex-chamber]-b[cryogenic]",
    place_result = "gw-cryogenic-vertex-chamber", stack_size = 10
  },
  {
    type = "item", name = "gw-cryogenic-end-station",
    icons = own_icon("cryogenic-end-station"),
    subgroup = "gw-interferometer", order = "e[end-station]-b[cryogenic]",
    place_result = "gw-cryogenic-end-station", stack_size = 10
  },
  -- What an earthquake leaves of a Type-A tower (scripts/detector/underground.lua), repaired by
  -- hand. Its icon is modelled in art/parts/type_a_tower_damaged.py.
  {
    type = "item", name = "gw-type-a-tower-damaged",
    icons = {{icon = "__gwifo__/graphics/parts/type-a-tower-damaged/icon.png", icon_size = 64}},
    subgroup = "gw-interferometer", order = "z[type-a-tower-damaged]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-data-recorder",
    icons = {{icon = "__gwifo__/graphics/parts/data-recorder/icon.png", icon_size = 64}},
    subgroup = "gw-interferometer", order = "f[data-recorder]",
    place_result = "gw-data-recorder", stack_size = 10
  },

  -- Components that go inside the chambers, their icons modelled in art/icons/icons.py
  {
    type = "item", name = "gw-seismic-isolation-stack",
    icons = own_icon("seismic-isolation-stack"),
    subgroup = "gw-interferometer", order = "g[seismic-isolation-stack]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-beam-splitter",
    icons = own_icon("beam-splitter"),
    subgroup = "gw-interferometer", order = "h[beam-splitter]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-test-mass",
    icons = own_icon("test-mass"),
    subgroup = "gw-interferometer", order = "i[test-mass]",
    stack_size = 10
  },
  {
    type = "item", name = "gw-photodetector",
    icons = own_icon("photodetector"),
    subgroup = "gw-interferometer", order = "j[photodetector]",
    stack_size = 10
  },
})

-- Prototype detector: hand-built, 1x1 parts (shared/detectors.lua), with icons rendered
-- in Blender (just render-bench).
do
  local parts = {
    {"beam-tube", 100},
    {"turbo-pump", 20},
    {"ion-pump", 20},
    {"laser", 10},
    {"vertex-chamber", 10},
    {"end-chamber", 10},
    {"data-box", 10},
  }
  local items = {}
  for i, part in ipairs(parts) do
    local name = "gw-prototype-" .. part[1]
    items[i] = {
      type = "item", name = name, icons = own_icon("prototype-" .. part[1]),
      subgroup = "gw-prototype", order = "a[" .. i .. "]",
      place_result = name, stack_size = part[2],
    }
  end
  data:extend(items)
end

-- Pump chambers, one per type (scripts/vacuum.lua), with icons rendered in Blender
-- (just render-pumps).
do
  local order = {"gw-pump-turbo", "gw-pump-ion", "gw-pump-cryo", "gw-pump-tsp", "gw-pump-neg"}
  local items = {}
  for i, name in ipairs(order) do
    items[i] = {
      type = "item", name = name,
      icons = own_icon((name:gsub("^gw%-", ""))),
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
                    {Strain.INTERMEDIATE, "z[gw-strain-data]-b", {0.3, 1.0, 0.6}, "G"},
                    {Strain.COSMOLOGICAL, "z[gw-strain-data]-c", {0.85, 0.45, 1.0}, "C"}}) do
  local strain = table.deepcopy(red)
  strain.name = d[1]
  strain.localised_name = nil
  strain.localised_description = nil
  strain.icon = nil
  -- A chart roll, a tape reel and a tape cartridge (art/icons/icons.py).
  strain.icons = {{icon = "__gwifo__/graphics/icons/" .. d[1]:gsub("^gw%-", "") .. ".png", icon_size = 64}}
  strain.subgroup = "gw-strain-data"
  strain.order = d[2]
  strain.color_hint = {text = d[4]}
  strain.random_tint_color = nil
  data:extend({strain})
end
