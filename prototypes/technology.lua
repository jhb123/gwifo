-- Technology prototypes, built from shared/techtree.lua.
--
-- The first technologies are paid in ordinary science and unlock a prototype's parts.
-- Every other one also needs strain data, which only detectors produce. Each one unlocks
-- parts, sets detector parameters (shown as "nothing" effects, read by control.lua), or
-- gives a factory-wide reward. Milestones are scripted: control.lua completes them when
-- a detector meets their condition.

local T = require("shared.techtree")

local function icon(name)
  return "__base__/graphics/technology/" .. name .. ".png"
end

local function fmt(v)
  if type(v) == "boolean" then return "" end
  if v >= 1 or v > 0.99 then return string.format("%g", v) end
  if v < 1e-5 then return string.format("%.3e", v) end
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

local function ingredients(t, amount)
  local list = {}
  for _, name in ipairs(T.epochs[t.epoch].ingredients) do list[#list + 1] = {name, 1} end
  if t.data ~= false then list[#list + 1] = {t.data or T.epochs[t.epoch].data, amount} end
  return list
end

local prototypes = {}

for i, t in ipairs(T.techs) do
  local effects = detector_effects(t.detector or {})
  for _, r in ipairs(t.recipes or {}) do effects[#effects + 1] = {type = "unlock-recipe", recipe = r} end
  for _, term in ipairs(t.reveals or {}) do
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.reveals", {"gw.term-" .. term}}}
  end
  if t.name == T.GATE then
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.reveal-tree"}}
  end
  for _, r in ipairs(t.rewards) do effects[#effects + 1] = r end
  prototypes[#prototypes + 1] = {
    type = "technology",
    name = t.name,
    icon = icon(t.icon),
    icon_size = 256,
    prerequisites = t.prerequisites,
    effects = effects,
    unit = {count = t.count, ingredients = ingredients(t, t.epoch >= 4 and 2 or 1), time = t.data == false and 15 or 30},
    upgrade = t.name:match("%-%d+$") ~= nil,
    enabled = not T.is_gated(t),
    visible_when_disabled = false,
    order = string.format("g-gw-%d-%03d", t.epoch, i),
  }
end

for i, m in ipairs(T.milestones) do
  local effects = {}
  local trigger
  local key, value = "range", m.range
  if m.first_detection then key, value = "first-detection", 1
  elseif m.prototype_lock then key, value = "prototype-lock", m.prototype_lock / 60
  elseif m.basic_data then key, value = "basic-data", m.basic_data end
  trigger = {"gw-trigger." .. key, tostring(value)}
  effects[1] = {type = "nothing", effect_description = {"gw-effect.milestone-" .. key, tostring(value)}}
  for _, r in ipairs(m.rewards) do effects[#effects + 1] = r end
  prototypes[#prototypes + 1] = {
    type = "technology",
    name = m.name,
    icon = icon(m.icon),
    icon_size = 256,
    prerequisites = m.prerequisites,
    effects = effects,
    research_trigger = {type = "scripted", trigger_description = trigger},
    enabled = not T.is_gated(m),
    visible_when_disabled = false,
    order = string.format("g-gw-%d-999-%d", m.epoch, i),
  }
end

data:extend(prototypes)
