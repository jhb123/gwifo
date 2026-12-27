--[[
What every part of the detector runtime shares: the update rate, the four directions, the
detector classes (shared/detectors.lua), the registry of vertex chambers in storage, and the
detector parameters a force has researched.
]]

local T = require("shared.techtree")
local Detectors = require("shared.detectors")
local Gallery = require("scripts.gallery")
local Env = require("scripts.environment")

local S = {}

S.UPDATE_TICKS = 60
S.DT = S.UPDATE_TICKS / 60

S.DIRS = {{x = 0, y = -1}, {x = 1, y = 0}, {x = 0, y = 1}, {x = -1, y = 0}}
S.DIR_NAMES = {"north", "east", "south", "west"}

-- What a detector's problems call one of its chambers: "vertex chamber" or "east end station".
function S.chamber_name(vertex, arms, chamber)
  if chamber == vertex then return {"gw.chamber-vertex"} end
  for _, arm in ipairs(arms) do
    if arm.end_station == chamber then return {"gw.chamber-end", S.DIR_NAMES[arm.dir]} end
  end
  return {"gw.chamber-other"}
end

-- Several localised names as one list. A detector has three chambers at most.
function S.name_list(names)
  local out = {""}
  for i, name in ipairs(names) do
    if i > 1 then out[#out + 1] = ", " end
    out[#out + 1] = name
  end
  return out
end

-- Detector classes. `reach` is from a chamber's centre to the centre of the first tile
-- outside it: 3 for a 5x5 chamber.
S.VERTEX_NAMES, S.TUBE_NAMES = {}, {}
for _, class in pairs(Detectors.classes) do
  class.reach = (prototypes.entity[class.vertex].tile_width + 1) / 2
  for _, name in ipairs(class.vertices) do S.VERTEX_NAMES[#S.VERTEX_NAMES + 1] = name end
  for _, name in ipairs(class.tubes) do S.TUBE_NAMES[#S.TUBE_NAMES + 1] = name end
end
S.KM = Detectors.classes.km
S.BENCH = Detectors.classes.prototype

-- The class of a registered vertex. Saves from before there were classes hold only
-- kilometre detectors.
function S.class_of(v)
  return Detectors.classes[v.class or "km"]
end

function S.is_vertex(entity)
  return entity and entity.valid and Detectors.by_vertex[entity.name] ~= nil
end

function S.init_storage()
  storage.vertices = storage.vertices or {}
  storage.detections = storage.detections or 0
  storage.detections_by_force = storage.detections_by_force or {}
  storage.coincidences_by_force = storage.coincidences_by_force or {}   -- heard by two or more
  storage.basic_by_force = storage.basic_by_force or {}   -- basic strain data recorded
  storage.first_detection_done = storage.first_detection_done or false
  Env.init()
end

-- Names for detectors, from the facilities that built them (2.6), in the order they were
-- built. A force that runs out starts the list again with a number.
S.NAMES = {
  km = {"Hanford", "Livingston", "Cascina", "GEO600", "KAGRA", "LIGO-India", "TAMA300",
        "AIGO", "Einstein Telescope", "Cosmic Explorer"},
  prototype = {"MIT 1.5 m", "Garching 3 m", "Glasgow 10 m", "Caltech 40 m", "Garching 30 m",
               "ISAS 100 m", "Glasgow 30 m", "Gingin", "Hannover 30 m", "AEI 10 m"},
}

function S.next_name(class_key, force)
  storage.detector_names = storage.detector_names or {}
  local key = class_key .. "/" .. force.index
  local n = (storage.detector_names[key] or 0) + 1
  storage.detector_names[key] = n
  local pool = S.NAMES[class_key] or S.NAMES.km
  local name = pool[(n - 1) % #pool + 1]
  local round = math.floor((n - 1) / #pool)
  return round > 0 and (name .. " " .. (round + 1)) or name
end

function S.register_vertex(entity)
  if not S.is_vertex(entity) then return end
  -- The /gw-gallery chamber is only there to be looked at.
  if Gallery.is_gallery(entity) then return end
  storage.vertices[entity.unit_number] = storage.vertices[entity.unit_number] or {
    entity = entity,
    unit = entity.unit_number,
    class = Detectors.by_vertex[entity.name],
    vac = nil,             -- the vacuum envelope's cells (scripts/vacuum.lua)
    locked = false,
    relock_until = 0,
    cw_integration = 0,
    crab_detected = false,
    last = nil,            -- last evaluation, for the GUI
  }
  local v = storage.vertices[entity.unit_number]
  v.name = v.name or S.next_name(v.class or "km", entity.force)
end

function S.scan_all_vertices()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = S.VERTEX_NAMES}) do
      S.register_vertex(e)
    end
  end
end

function S.is_researched_by(force)
  local techs = force.technologies
  return function(name)
    local t = techs[name]
    return t and t.researched
  end
end

-- A detector's parameters from its force's research. `kinds` adds the keys of the kinds
-- it also is, such as "kagra" (scripts/detector/underground.lua).
function S.params_for(force, class, kinds)
  local keys = {class.key}
  for _, k in ipairs(kinds or {}) do keys[#keys + 1] = k end
  return T.limit_params(T.detector_params(S.is_researched_by(force), keys), class.limits)
end

-- A detector has lost lock: keep its noise budget at that moment and why, for the status panel's
-- "last lock loss" graph. ev: the evaluation to show; reasons: localised strings.
function S.record_lock_loss(v, ev, reasons)
  v.alert = {tick = game.tick, reason = reasons[1]}   -- scripts/lock_alerts.lua
  if not (ev and ev.curve) then return end
  v.loss = {tick = game.tick, curve = ev.curve, hidden = ev.hidden, range = ev.range, reasons = reasons}
end

-- Map tags for messages.
function S.gps(entity)
  return string.format("[gps=%d,%d,%s]", entity.position.x, entity.position.y, entity.surface.name)
end

function S.gps_pos(surface, p)
  return string.format("[gps=%d,%d,%s]", p.x, p.y, surface.name)
end

function S.power_fraction(entity)
  local cap = entity.electric_buffer_size
  if not cap or cap <= 0 then return 0 end
  return math.min(1, entity.energy / cap)
end

function S.count_item(entity, name)
  local inv = entity.get_inventory(defines.inventory.chest)
  return inv and inv.get_item_count(name) or 0
end

return S
