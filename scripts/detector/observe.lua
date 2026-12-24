--[[
Observing: what locked detectors record. An insensitive detector writes basic strain data
steadily; a sensitive one hears signals, which every detector of a force shares, and writes
strain data of its tier for each (shared/strain_data.lua, shared/network.lua). Each detection
is reported to the technology runtime, which keeps the statistics that milestones read and
runs the technologies' on_detection hooks.
]]

local N = require("scripts.noise")
local Strain = require("shared.strain_data")
local Network = require("shared.network")
local TechRuntime = require("scripts.tech_runtime")
local S = require("scripts.detector.state")

local O = {}

local DT = S.DT

-- Source types and how often each turns up among detections (game choice).
O.SOURCES = {
  {key = "bbh", weight = 55},
  {key = "bns", weight = 25},
  {key = "nsbh", weight = 12},
  {key = "burst", weight = 8},
}

function O.pick_source()
  local total = 0
  for _, s in pairs(O.SOURCES) do total = total + s.weight end
  local r = math.random() * total
  for _, s in pairs(O.SOURCES) do
    r = r - s.weight
    if r <= 0 then return s.key end
  end
  return O.SOURCES[1].key
end

local function source_name(key) return {"gw.source-" .. key} end

local function record(ev, name, amount)
  if ev.recorder and ev.recorder.valid then
    return ev.recorder.insert{name = name, count = amount}
  end
  return 0
end

-- The steady output of a detector too insensitive to detect anything.
function O.record_basic(v, ev)
  v.basic = (v.basic or 0) + ev.basic_rate * (1 + v.network.bonus) * DT
  local whole = math.floor(v.basic)
  if whole < 1 then return end
  v.basic = v.basic - whole
  local room = Strain.BASIC_CAP - (ev.recorder.valid and ev.recorder.get_item_count(Strain.BASIC) or 0)
  if room < 1 then return end
  local index = v.entity.force.index
  storage.basic_by_force[index] = (storage.basic_by_force[index] or 0)
    + record(ev, Strain.BASIC, math.min(whole, room))
end

-- Strain data of a detector's own tier, into its recorder. Returns how much fitted.
local function record_data(v, amount)
  local got = record(v.last, Strain.kind(v.last.range), amount)
  if got < amount then v.entity.force.print({"gw.data-lost", S.gps(v.entity)}) end
  return got
end

-- One detector's part in a detection: its strain data, and a label above it.
local function record_detection(v, source, snr)
  local vertex = v.entity
  -- The network's bonus comes in fractions of a unit, which carry over to the next.
  local exact = (1 + math.floor(snr / 16)) * (1 + v.network.bonus) + (v.carry or 0)
  local data = math.floor(exact + 1e-9)
  v.carry = math.max(0, exact - data)
  record_data(v, data)
  v.detections = (v.detections or 0) + 1

  -- One label at a time: at high rates new detections arrive before old labels fade.
  if v.label and v.label.valid then v.label.destroy() end
  v.label = rendering.draw_text{
    text = {"gw.flash", source_name(source), string.format("%.0f", snr)},
    surface = vertex.surface,
    target = {entity = vertex, offset = {0, -2.5}},
    color = {0.4, 1, 0.6},
    scale = 1.4,
    alignment = "center",
    time_to_live = 180,
  }
end

-- Tell the technology runtime about a detection. best: the detector that heard it
-- loudest, or nil for one made up by /gw-event.
function O.report(force, source, snr, heard_by, best)
  TechRuntime.on_detection(force, {
    source = source,
    snr = snr,
    heard_by = heard_by,
    detector = best,
    -- Extra strain data for this detection, at the detector that heard it loudest.
    record = function(amount)
      if best and best.entity.valid and best.last then return record_data(best, amount) end
      return 0
    end,
  })
end

-- One signal reaches every detector: each of a force's observing detectors hears it if its
-- own range allows, and together they make one detection.
function O.detect(force, observing, signal, source)
  local snrs, best, best_snr = {}, nil, 0
  for _, v in ipairs(observing) do
    local snr = Network.snr(signal, v.last.range)
    if snr then
      snrs[#snrs + 1] = snr
      if snr > best_snr then best, best_snr = v, snr end
      record_detection(v, source, snr)
    end
  end
  if not best then return false end
  local index = force.index
  storage.detections_by_force[index] = (storage.detections_by_force[index] or 0) + 1

  local combined = Network.combined_snr(snrs)
  local text = {"gw.heard-by-one", string.format("%.1f", best_snr)}
  if #snrs > 1 then
    storage.coincidences_by_force = storage.coincidences_by_force or {}
    storage.coincidences_by_force[index] = (storage.coincidences_by_force[index] or 0) + 1
    text = {"gw.heard-by-several", string.format("%.1f", combined), #snrs}
  end
  if not storage.first_detection_done then
    storage.first_detection_done = true
    force.print({"gw.first-detection", source_name(source), text, S.gps(best.entity)})
  elseif best_snr >= 30 then
    force.print({"gw.loud-detection", source_name(source), text, S.gps(best.entity)})
  end
  O.report(force, source, combined, #snrs, best)
  return true
end

-- The Crab pulsar search, from initial LIGO (tech/era2/initial_ligo.lua), which the
-- milestone M2.2 waits for.
function O.integrate_pulsar(v, ev)
  if v.crab_detected or not ev.p.pulsar or ev.rate == 0 then return end
  -- A narrow-band search: the noise at exactly the pulsar's frequency, so a spectral
  -- line from the factory counts only as far as its tail reaches 60.4 Hz.
  local h = N.total_at(N.CRAB_FREQ, ev.p, ev.config, ev.curve.optics)
  v.cw_integration = v.cw_integration + DT / (h * h)
  if v.cw_integration >= N.CRAB_THRESHOLD then
    v.crab_detected = true
    record(ev, Strain.INTERMEDIATE, 50)
    v.entity.force.print({"gw.crab-detected", S.gps(v.entity)})
    TechRuntime.stats(v.entity.force).crab = true
  end
end

-- The detectors that hold lock, by force index, each with its network worked out.
function O.link_detectors()
  local by_force = {}
  for _, v in pairs(storage.vertices) do
    v.network = nil
    if v.locked and v.entity.valid then
      local index = v.entity.force.index
      by_force[index] = by_force[index] or {}
      table.insert(by_force[index], v)
    end
  end
  for _, observing in pairs(by_force) do
    local list = {}
    for i, v in ipairs(observing) do
      local p = v.entity.position
      list[i] = {x = p.x, y = p.y, surface = v.entity.surface.index, range = v.last.range}
    end
    for i, v in ipairs(observing) do
      v.network = Network.gain(list, i)
      for _, partner in ipairs(v.network.partners) do partner.entity = observing[partner.index].entity end
    end
  end
  return by_force
end

return O
