--[[
Environmental noise, data stage. Runs last, so it also sees other mods' machines.

1. Sprite cycles. For every machine that makes noise, the period of its working
   animation is measured and stored, so a source's mechanism frequency comes from
   the motion the player sees (scripts/sources.lua). A cycle of F frames, each shown
   for R ticks, played at animation_speed s, lasts F*R/s ticks, so f = 60*s/(F*R) Hz.
2. Explosions. Every explosion that stands for a real blast gets a script trigger,
   so control.lua hears it through on_script_trigger_effect, and a TNT-equivalent
   yield is recorded for it.

Both tables go into one mod-data prototype that the runtime reads through
prototypes.mod_data["gw-environment"].
]]

local NOISY_TYPES = {
  "assembling-machine", "furnace", "rocket-silo", "mining-drill", "generator", "boiler",
  "lab", "reactor", "pump", "offshore-pump", "unit-spawner",
}

-- Where each prototype type keeps its working animation, best first.
local ANIMATION_KEYS = {
  "animation", "horizontal_animation", "on_animation", "animations", "working_visualisations",
  "graphics_set", "pictures", "north", "layers", "structure",
}

-- First animation with more than one frame, searched breadth-first through the known keys.
local function find_cycle(node, depth)
  if type(node) ~= "table" or depth > 6 then return nil end
  if type(node.frame_count) == "number" and node.frame_count > 1 then
    local frames = node.frame_count * (node.repeat_count or 1)
    return 60 * (node.animation_speed or 1) / frames
  end
  for _, key in ipairs(ANIMATION_KEYS) do
    local f = find_cycle(node[key], depth + 1)
    if f then return f end
  end
  for _, child in ipairs(node) do
    local f = find_cycle(child, depth + 1)
    if f then return f end
  end
  return nil
end

local sprite_hz = {}
for _, t in ipairs(NOISY_TYPES) do
  for name, proto in pairs(data.raw[t] or {}) do
    local graphics = proto.graphics_set or proto
    local f = find_cycle(graphics, 0) or find_cycle(proto, 0)
    if f then sprite_hz[name] = f end
  end
end

--[[
TNT-equivalent yield in kg for each explosion. Where a real munition stands
behind the game's, its filling is the anchor; the rest are game choices.
  grenade: an M67 hand grenade holds 180 g of Composition B.
  rocket: an RPG-7 HEAT warhead holds about 0.7 kg.
  artillery: a 155 mm M107 shell holds about 7 kg of TNT.
  atomic bomb: the smallest fielded warhead, the W54, yielded 10 to 20 t of TNT.
Dying-entity explosions get a small default: they stand for fuel, steam, and
stored energy going up, not for a weapon.
]]
local YIELD_KG = {
  ["grenade-explosion"] = 0.18,
  ["explosion"] = 0.7,
  ["medium-explosion"] = 2,
  ["big-explosion"] = 5,
  ["massive-explosion"] = 20,
  ["ground-explosion"] = 10,                   -- cliff explosives (game choice)
  ["big-artillery-explosion"] = 7,
  ["uranium-cannon-explosion"] = 2,            -- game choice
  ["uranium-cannon-shell-explosion"] = 3,      -- game choice
  ["nuke-explosion"] = 2e4,
}
local DYING_YIELD_KG = 0.3

-- Cosmetic explosions that must not shake the ground: hits, sparks, blood, splashes,
-- damage puffs, and the many small visuals an atomic bomb spawns besides its blast.
local COSMETIC = {"gunshot", "hit", "spark", "blood", "splash", "damaged", "%-base$", "slowdown",
                  "robot", "cluster", "nuke-effects", "smoke", "flash", "decal"}

local function is_cosmetic(name)
  for _, pattern in ipairs(COSMETIC) do
    if name:find(pattern) then return true end
  end
  return false
end

local function add_script_trigger(proto)
  local effect = {
    type = "direct",
    action_delivery = {type = "instant", source_effects = {{type = "script", effect_id = "gw-boom"}}},
  }
  local existing = proto.created_effect
  if existing == nil then
    proto.created_effect = effect
  elseif existing.type then           -- a single trigger: make it a list
    proto.created_effect = {existing, effect}
  else
    table.insert(existing, effect)
  end
end

local explosion_kg = {}
for name, proto in pairs(data.raw.explosion or {}) do
  local kg = YIELD_KG[name]
  if not kg and name:find("%-explosion$") and not is_cosmetic(name) then kg = DYING_YIELD_KG end
  if kg then
    explosion_kg[name] = kg
    add_script_trigger(proto)
  end
end

data:extend{{
  type = "mod-data",
  name = "gw-environment",
  data = {sprite_hz = sprite_hz, explosion_kg = explosion_kg},
}}

-- The log lets `just sprites` list the measured cycles.
local names = {}
for name in pairs(sprite_hz) do names[#names + 1] = name end
table.sort(names)
for _, name in ipairs(names) do log(string.format("gw-sprite %s %.4f Hz", name, sprite_hz[name])) end
