-- Technology prototypes, built from shared/techtree.lua.
--
-- The first technology is paid in ordinary science and unlocks the parts. Every
-- later one also needs strain data, which only detectors produce. Each one sets
-- detector parameters (shown as "nothing" effects, read by control.lua) and gives
-- a factory-wide reward. Milestones are scripted: control.lua completes them when
-- the detector reaches the milestone's sensitivity.

local T = require("shared.techtree")
local Strain = require("shared.strain_data")

local function icon(name)
  return "__base__/graphics/technology/" .. name .. ".png"
end

local function fmt(v)
  if type(v) == "boolean" then return "" end
  if v >= 1 then return string.format("%g", v) end
  return string.format("%.2g", v)
end

local function detector_effects(detector)
  local keys = {}
  for k in pairs(detector) do keys[#keys + 1] = k end
  table.sort(keys)
  local effects = {}
  for _, k in ipairs(keys) do
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect." .. k, fmt(detector[k])}}
  end
  return effects
end

local function ingredients(epoch, data)
  local list = {}
  for _, name in ipairs(T.epochs[epoch].ingredients) do list[#list + 1] = {name, 1} end
  list[#list + 1] = {epoch <= 2 and Strain.BASIC or Strain.INTERMEDIATE, data}
  return list
end

-- Base technology: unlocks every part.
local unlocks = {{type = "nothing", effect_description = {"gw-effect.design"}}}
for _, r in ipairs({"gw-beam-tube", "gw-pump-turbo", "gw-laser", "gw-vertex-chamber",
                    "gw-end-station", "gw-data-recorder", "gw-seismic-isolation-stack",
                    "gw-beam-splitter", "gw-test-mass", "gw-photodetector",
                    "gw-prototype-beam-tube", "gw-prototype-turbo-pump", "gw-prototype-laser",
                    "gw-prototype-vertex-chamber", "gw-prototype-end-chamber",
                    "gw-prototype-data-box"}) do
  unlocks[#unlocks + 1] = {type = "unlock-recipe", recipe = r}
end

local prototypes = {
  {
    type = "technology",
    name = "gw-interferometry",
    icon = icon("laser"),
    icon_size = 256,
    prerequisites = {"logistic-science-pack", "steel-processing", "engine"},
    effects = unlocks,
    unit = {count = 75, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 15},
    order = "g-gw-a",
  },
}

for i, t in ipairs(T.techs) do
  local effects = detector_effects(t.detector)
  for _, r in ipairs(t.recipes or {}) do effects[#effects + 1] = {type = "unlock-recipe", recipe = r} end
  for _, r in ipairs(t.rewards) do effects[#effects + 1] = r end
  prototypes[#prototypes + 1] = {
    type = "technology",
    name = t.name,
    icon = icon(t.icon),
    icon_size = 256,
    prerequisites = t.prerequisites,
    effects = effects,
    unit = {count = t.count, ingredients = ingredients(t.epoch, t.epoch >= 4 and 2 or 1), time = 30},
    upgrade = t.name:match("%-%d+$") ~= nil,
    order = string.format("g-gw-%d-%03d", t.epoch, i),
  }
end

for i, m in ipairs(T.milestones) do
  local effects = {}
  local trigger
  if m.first_detection then
    trigger = {"gw-trigger.first-detection"}
    effects[1] = {type = "nothing", effect_description = {"gw-effect.milestone-first-detection"}}
  else
    trigger = {"gw-trigger.range", tostring(m.range)}
    effects[1] = {type = "nothing", effect_description = {"gw-effect.milestone-range", tostring(m.range)}}
  end
  for _, r in ipairs(m.rewards) do effects[#effects + 1] = r end
  prototypes[#prototypes + 1] = {
    type = "technology",
    name = m.name,
    icon = icon(m.icon),
    icon_size = 256,
    prerequisites = m.prerequisites,
    effects = effects,
    research_trigger = {type = "scripted", trigger_description = trigger},
    order = string.format("g-gw-%d-999-%d", m.epoch, i),
  }
end

data:extend(prototypes)
