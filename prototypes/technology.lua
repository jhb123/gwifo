-- Technology prototypes, built from the tech tree (shared/techtree.lua, which loads tech/).
--
-- A technology is paid in science packs and, from the Weber bar on, strain data, which only
-- detectors produce. It unlocks parts, sets detector parameters (shown as "nothing" effects,
-- read by the control stage), or gives a factory-wide reward. A technology with a `trigger`
-- is scripted: scripts/tech_runtime.lua completes it when its condition is met. Technologies
-- start hidden until the one named by their `hidden_until` is researched.

local T = require("shared.techtree")

-- A technology's own icon, rendered by art/icons/icons.py (just render-icons), or the
-- base-game icon that its file borrows until it has one. Every level of a technology in
-- levels shares the icon of its file's name.
local function icon(t)
  if t.icon then return "__base__/graphics/technology/" .. t.icon .. ".png" end
  return "__gwifo__/graphics/technology/" .. (t.locale_key or t.name):gsub("^gw%-", "") .. ".png"
end

local function fmt(v)
  if type(v) == "boolean" then return "" end
  if type(v) == "string" then return {"gw-readout." .. v} end
  if v >= 1 or v > 0.99 then return string.format("%g", v) end
  if v < 1e-5 then return string.format("%.3e", v) end
  return string.format("%.2g", v)
end

local function sorted_keys(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

local function detector_effects(detector, effects, class)
  for _, k in ipairs(sorted_keys(detector)) do
    local text = {"gw-effect." .. k, fmt(detector[k])}
    if class then text = {"gw-effect.for-class", {"gw-class." .. class}, text} end
    effects[#effects + 1] = {type = "nothing", effect_description = text}
  end
end

-- The condition of a scripted technology, as a localised string.
local function trigger_text(t)
  local c = t.trigger
  if c.range then return {"gw-trigger.range", tostring(c.range)} end
  if c.prototype_lock then return {"gw-trigger.prototype-lock", tostring(c.prototype_lock / 60)} end
  if c.basic_data then return {"gw-trigger.basic-data", tostring(c.basic_data)} end
  if c.first_detection then return {"gw-trigger.first-detection", {"gw-source." .. c.first_detection}} end
  if c.crab then return {"gw-trigger.crab"} end
  if c.heard_by then return {"gw-trigger.heard-by", tostring(c.heard_by)} end
  if c.bns_with_grb then return {"gw-trigger.bns-with-grb"} end
  if c.detections then
    local source, n = next(c.detections)
    return {"gw-trigger.detections", tostring(n), {"gw-source." .. source}}
  end
  if c.snr then
    local source, n = next(c.snr)
    return {"gw-trigger.snr", {"gw-source." .. source}, tostring(n)}
  end
  return {"gw-trigger." .. t.name}
end

-- How many technologies each one reveals.
local reveals = {}
for _, t in ipairs(T.all) do
  if t.hidden_until then reveals[t.hidden_until] = (reveals[t.hidden_until] or 0) + 1 end
end

local prototypes = {}
for i, t in ipairs(T.all) do
  local effects = {}
  if t.scripted then
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.milestone", trigger_text(t)}}
  end
  detector_effects(t.detector or {}, effects)
  for _, class in ipairs(sorted_keys(t.class_detector or {})) do
    detector_effects(t.class_detector[class], effects, class)
  end
  for _, r in ipairs(t.recipes or {}) do effects[#effects + 1] = {type = "unlock-recipe", recipe = r} end
  for _, term in ipairs(t.reveals or {}) do
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.reveals", {"gw.term-" .. term}}}
  end
  if reveals[t.name] then
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.reveal-techs", tostring(reveals[t.name])}}
  end
  for _, name in ipairs(t.completes or {}) do
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.completes", {"technology-name." .. name}}}
  end
  for _, e in ipairs(t.effects or {}) do effects[#effects + 1] = e end
  for _, r in ipairs(t.rewards) do effects[#effects + 1] = r end
  -- Until everything a technology does is in the game, it says so (tech/README.md, status).
  if t.status ~= "done" then
    effects[#effects + 1] = {type = "nothing", effect_description = {"gw-effect.unfinished"}}
  end

  local proto = {
    type = "technology",
    name = t.name,
    icon = icon(t),
    icon_size = 256,
    prerequisites = t.prerequisites,
    effects = effects,
    upgrade = t.name:match("%-%d+$") ~= nil,
    enabled = not T.is_gated(t),
    visible_when_disabled = false,
    order = string.format("g-gw-%d-%03d", T.era[t.era].order, i),
  }
  -- A technology with `factoriopedia` has its own page text (tech/README.md).
  if t.factoriopedia then
    proto.factoriopedia_description = {"gw-factoriopedia." .. (t.locale_key or t.name)}
  end
  if t.scripted then
    proto.research_trigger = {type = "scripted", trigger_description = trigger_text(t)}
  elseif t.research_trigger then
    proto.research_trigger = t.research_trigger
  else
    proto.unit = {count = t.count, ingredients = T.ingredients(t), time = t.time}
  end
  prototypes[#prototypes + 1] = proto
end

data:extend(prototypes)
