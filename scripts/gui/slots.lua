--[[
The slots of a chamber or a laser: which components each takes, how many of each, which it cannot do without, and what sits in each slot.

A chamber is still a container with one plain inventory, which inserters and saves use as
before, and a laser has the inventory of its bay (scripts/detector/laser_bay.lua). A slot is a view of it: the nth unit of a group of items that serve the same purpose,
such as the two photodetectors. Whatever the chamber holds beyond its slots is listed apart, so
that it can be taken out.
]]

local Detectors = require("shared.detectors")
local F = require("scripts.detector.fittings")
local Cryo = require("scripts.detector.cryogenics")
local LaserBay = require("scripts.detector.laser_bay")
local Underground = require("scripts.detector.underground")
local S = require("scripts.detector.state")

local M = {}

-- The most isolation stages any research allows: quadruple suspensions (2.14).
M.MAX_STAGES = 4

M.ISOLATION = "gw-seismic-isolation-stack"
M.BEAM_SPLITTER = "gw-beam-splitter"

-- The class of detector a chamber belongs to, and whether it is the vertex; nil for anything
-- that is no chamber.
function M.class_of(entity)
  if not (entity and entity.valid) then return nil end
  local vertex = Detectors.by_vertex[entity.name]
  local key = vertex or Detectors.by_end_station[entity.name]
  return key and Detectors.classes[key], vertex ~= nil
end

--[[
A chamber's groups of slots, in the order they are filled:
  key        names the group's texts, gw.slot-<key> and gw.slot-<key>-why
  items      what goes in it, the best first
  count      how many slots it has
  required   how many of them must be filled for the detector to lock
  notices    the notices (scripts/detector/fittings.lua) that ask for it, each with the items
             that answer it
  bad        an item that must be swapped for a sound one
]]
function M.groups(entity)
  local list = {}
  local function add(g)
    g.count, g.required, g.notices = g.count or 1, g.required or 0, g.notices or {}
    list[#list + 1] = g
  end
  if LaserBay.is_laser(entity) then
    add{key = "pockels-cell", items = {F.POCKELS_CELL}, required = 1}
    add{key = "laser-servo", items = {F.LASER_SERVO}, notices = {["laser-servo"] = {F.LASER_SERVO}}}
    add{key = "frequency-reference", items = {F.FREQUENCY_REFERENCE},
        notices = {["frequency-reference"] = {F.FREQUENCY_REFERENCE}}}
    add{key = "squeezer", items = {F.SQUEEZER}, notices = {["squeezer"] = {F.SQUEEZER}}}
    return list
  end
  local class, is_vertex = M.class_of(entity)
  if not class then return list end
  local whole = class.needs_configuration   -- the parts of initial LIGO (2.2)
  if is_vertex then
    add{key = "beam-splitter", items = {M.BEAM_SPLITTER}, required = 1}
    add{key = "photodetector", items = {F.INGAAS_PHOTODETECTOR, F.PHOTODETECTOR}, required = 1,
        notices = {["ingaas-photodetector"] = {F.INGAAS_PHOTODETECTOR}}}
    add{key = "input-test-mass", items = {F.INPUT_TEST_MASS}, count = 2, required = whole and 2 or 0,
        notices = {["input-test-mass"] = {F.INPUT_TEST_MASS}}}
    add{key = "power-recycling-mirror", items = {F.POWER_RECYCLING_MIRROR}, required = whole and 1 or 0,
        notices = {["power-recycling-mirror"] = {F.POWER_RECYCLING_MIRROR}}}
    add{key = "signal-recycling-mirror", items = {F.SIGNAL_RECYCLING_MIRROR},
        notices = {["signal-recycling-mirror"] = {F.SIGNAL_RECYCLING_MIRROR}}}
    add{key = "mode-cleaner", items = {F.MODE_CLEANER}, notices = {["mode-cleaner"] = {F.MODE_CLEANER}}}
    add{key = "output-mode-cleaner", items = {F.OUTPUT_MODE_CLEANER},
        notices = {["output-mode-cleaner"] = {F.OUTPUT_MODE_CLEANER}}}
    add{key = "filter-cavity", items = {F.KM_FILTER_CAVITY, F.FILTER_CAVITY},
        notices = {["filter-cavity"] = {F.KM_FILTER_CAVITY, F.FILTER_CAVITY},
                   ["km-filter-cavity"] = {F.KM_FILTER_CAVITY}}}
  else
    local cold = {F.SAPPHIRE_TEST_MASS, Cryo.SILICON}
    add{key = "test-mass", items = {F.SAPPHIRE_TEST_MASS, Cryo.SILICON, F.FUSED_SILICA_TEST_MASS, F.TEST_MASS},
        required = 1, notices = {["fused-silica-test-mass"] = F.LOW_LOSS_TEST_MASSES, ["cold-test-mass"] = cold}}
  end
  add{key = "isolation", items = {M.ISOLATION}, stages = true,
      count = (class.limits and class.limits.max_stages or M.MAX_STAGES) - class.free_stages,
      required = class.free_stages < 1 and 1 or 0}
  if class.key == "km" then
    add{key = "type-a-tower", items = {Underground.TYPE_A_TOWER, Underground.DAMAGED_TOWER},
        bad = Underground.DAMAGED_TOWER}
  end
  if Cryo.is_cryogenic(entity) then
    add{key = "cryostat", items = {Cryo.CRYOSTAT}, notices = {["cryostat"] = {Cryo.CRYOSTAT}}}
    add{key = "cryocooler", items = {Cryo.CRYOCOOLER}, count = Cryo.MAX_COOLERS,
        notices = {["cryocooler"] = {Cryo.CRYOCOOLER}}}
  end
  return list
end

local function index_of(list, x)
  for i, y in ipairs(list) do if x == y then return i end end
end
M.index_of = index_of

function M.inventory(entity)
  local holder = LaserBay.is_laser(entity) and LaserBay.bay(entity) or entity
  return holder.get_inventory(defines.inventory.chest)
end

local function level(quality)
  local q = quality and prototypes.quality[quality]
  return q and q.level or 0
end

-- The units of a group that a chamber holds, the best first: {{name, quality}, ...}. It may
-- hold more than the group has slots.
function M.units(entity, group)
  local out = {}
  for _, item in pairs(M.inventory(entity).get_contents()) do
    local rank = index_of(group.items, item.name)
    if rank then
      for _ = 1, item.count do
        out[#out + 1] = {name = item.name, quality = item.quality or "normal", rank = rank, level = level(item.quality)}
      end
    end
  end
  table.sort(out, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.level > b.level
  end)
  return out
end

-- What a chamber holds that no slot shows: {{name, quality, count}, ...}.
function M.others(entity, groups)
  local shown = {}
  for _, g in ipairs(groups) do
    for i, u in ipairs(M.units(entity, g)) do
      if i > g.count then break end
      local k = u.name .. "/" .. u.quality
      shown[k] = (shown[k] or 0) + 1
    end
  end
  local out = {}
  for _, item in pairs(M.inventory(entity).get_contents()) do
    local quality = item.quality or "normal"
    local left = item.count - (shown[item.name .. "/" .. quality] or 0)
    if left > 0 then out[#out + 1] = {name = item.name, quality = quality, count = left} end
  end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.quality < b.quality
  end)
  return out
end

-- The group that takes an item, or nil.
function M.group_for(groups, item)
  for _, g in ipairs(groups) do if index_of(g.items, item) then return g end end
end

-- The detector a chamber or a laser belongs to and, for an end station, the direction of its arm.
function M.detector_of(entity)
  local v = storage.vertices[entity.unit_number]
  if v then return v end
  if LaserBay.is_laser(entity) then
    for _, cand in pairs(storage.vertices) do
      for _, l in ipairs(cand.last and cand.last.lasers or {}) do
        if l.laser == entity then return cand end
      end
    end
    return nil
  end
  for _, cand in pairs(storage.vertices) do
    for _, arm in ipairs(cand.last and cand.last.arms or {}) do
      if arm.end_station == entity then return cand, S.DIR_NAMES[arm.dir] end
    end
  end
end

-- What the slots' colours depend on: the detector's parameters and the notices it has now.
function M.context(entity)
  local class = M.class_of(entity)
  local v = M.detector_of(entity)
  local ev = v and v.last
  local notices = {}
  for _, n in ipairs(ev and ev.notices or {}) do notices[n[1]:gsub("^gw%.notice%-", "")] = n end
  -- These notices name the stations they are about: another's slots do not ask for the part.
  for key, stations in pairs(ev and ev.lacking or {}) do
    if not stations[entity.unit_number] then notices[key] = nil end
  end
  if not class then return {notices = notices, usable_stages = 0} end   -- a laser
  local p = ev and ev.p or S.params_for(entity.force, class)
  return {notices = notices, usable_stages = p.max_stages - class.free_stages}
end

--[[
A slot's state, and the notice behind it if there is one:
  "missing"   required and empty, or holding a damaged part: the detector cannot lock
  "wanted"    research would make use of a part, or of a better one, here
  "fitted"    required and filled
  "optional"  the rest
]]
function M.state(group, nth, unit, ctx)
  local required = nth <= group.required
  if unit and unit.name == group.bad then return "missing" end
  if required and not unit then return "missing" end
  if group.stages and not unit and nth <= ctx.usable_stages then return "wanted" end
  for key, answers in pairs(group.notices) do
    if ctx.notices[key] and not (unit and index_of(answers, unit.name)) then return "wanted", ctx.notices[key] end
  end
  return required and "fitted" or "optional"
end

return M
