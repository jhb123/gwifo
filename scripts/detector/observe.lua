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
local Stats = require("scripts.stats")
local Catalogue = require("scripts.catalogue")

local O = {}

local DT = S.DT
O.VIRGO_TECH = "gw-advanced-virgo"
O.TRIANGLE_TECH = "gw-triangle-null-stream"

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
    local inserted = ev.recorder.insert{name = name, count = amount}
    Stats.add(ev.recorder.force.index, "strain", name, inserted)
    return inserted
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

-- One detector's part in a detection: its strain data, and a label above it. counted: the SNR that
-- counts towards strain data (shared/network.lua).
local function record_detection(v, source, snr, counted)
  local vertex = v.entity
  -- The network's bonus comes in fractions of a unit, which carry over to the next.
  local exact = (1 + math.floor(counted / 16)) * (1 + v.network.bonus) + (v.carry or 0)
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

-- Solar masses at the edges of the two mass gaps: between the heaviest neutron star and the
-- lightest black hole of X-ray binaries, and where pair-instability supernovae should leave
-- no black hole at all (Abbott et al., ApJL 896, L44, 2020; Abbott et al., PRL 125, 101102,
-- 2020; Abac et al., ApJL 970, L34, 2024).
O.LOWER_GAP = {2.5, 5}
O.UPPER_GAP = {65, 130}
-- How often a detection of each kind has a component in a gap (game choices, which make the
-- mass-gap milestone M2.8 come within a few dozen detections): GW190814's 2.6 solar-mass
-- partner, GW230529's 2.5 to 4.5, and GW190521's 85 and 66.
O.GAP_CHANCE = {bbh_upper = 0.04, bbh_lower = 0.02, nsbh_lower = 0.08}

local function uniform(a, b) return a + (b - a) * math.random() end

-- The component masses of a detection, heaviest first, in solar masses, or nil for a burst.
function O.draw_masses(source)
  if source == "bns" then
    local a, b = uniform(1.1, 2.0), uniform(1.1, 2.0)
    return {math.max(a, b), math.min(a, b)}
  elseif source == "nsbh" then
    local bh = math.random() < O.GAP_CHANCE.nsbh_lower and uniform(O.LOWER_GAP[1], O.LOWER_GAP[2]) or uniform(5, 30)
    return {bh, uniform(1.2, 2.0)}
  elseif source == "bbh" then
    local r = math.random()
    if r < O.GAP_CHANCE.bbh_upper then
      local m1 = uniform(O.UPPER_GAP[1] + 5, 100)
      return {m1, uniform(O.UPPER_GAP[1], m1)}
    elseif r < O.GAP_CHANCE.bbh_upper + O.GAP_CHANCE.bbh_lower then
      return {uniform(18, 30), uniform(O.LOWER_GAP[1], 3)}
    end
    -- A falling power law in the primary, from 5 to 50 solar masses.
    local m1 = 5 * (50 / 5) ^ (math.random() ^ 1.6)
    return {m1, uniform(5, m1)}
  end
end

-- Which gap a detection's masses fall in, "lower", "upper" or nil.
function O.mass_gap(masses)
  for _, m in ipairs(masses or {}) do
    if m >= O.LOWER_GAP[1] and m < O.LOWER_GAP[2] then return "lower" end
    if m >= O.UPPER_GAP[1] and m < O.UPPER_GAP[2] then return "upper" end
  end
end

-- Tell the technology runtime about a detection. best: the detector that heard it
-- loudest, or nil for one made up by /gw-event. masses: the components' masses, or nil to
-- draw them. counted: the SNR that counts towards strain data, or nil for snr itself. Returns what
-- it told.
function O.report(force, source, snr, heard_by, best, masses, counted)
  masses = masses or O.draw_masses(source)
  local detection = {
    source = source,
    snr = snr,
    counted_snr = counted or snr,
    heard_by = heard_by,
    detector = best,
    masses = masses,
    mass_gap = O.mass_gap(masses),
    -- Extra strain data for this detection, at the detector that heard it loudest.
    record = function(amount)
      if best and best.entity.valid and best.last then return record_data(best, amount) end
      return 0
    end,
  }
  TechRuntime.on_detection(force, detection)
  return detection
end

-- One signal reaches every detector: each of a force's observing detectors hears it if its
-- own range allows, and together they make one detection.
function O.detect(force, observing, signal, source)
  local snrs, counts, heard, best, best_snr = {}, {}, {}, nil, 0
  for _, v in ipairs(observing) do
    local snr, counted = Network.snr(signal, v.last.range, v.last.p.snr_threshold)
    if snr then
      snrs[#snrs + 1], counts[#counts + 1] = snr, counted
      heard[#heard + 1] = {name = v.name or "?", snr = snr}
      if snr > best_snr then best, best_snr = v, snr end
      record_detection(v, source, snr, counted)
    end
  end
  if not best then return false end
  local index = force.index
  storage.detections_by_force[index] = (storage.detections_by_force[index] or 0) + 1
  Stats.add(index, "detections", source, 1)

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
  elseif math.max(table.unpack(counts)) >= 30 then   -- loud among those it detects, not just near
    force.print({"gw.loud-detection", source_name(source), text, S.gps(best.entity)})
  end
  local detection = O.report(force, source, combined, #snrs, best, nil, Network.combined_snr(counts))
  Catalogue.add(force, detection, heard, storage.detections_by_force[index] == 1)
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
  for index, observing in pairs(by_force) do
    local list = {}
    for i, v in ipairs(observing) do
      local p = v.entity.position
      list[i] = {x = p.x, y = p.y, surface = v.entity.surface.index, range = v.last.range,
                 can_triangle = S.class_of(v) == S.KM}
    end
    -- The triangle (3.3): three kilometre detectors round one site count as two.
    local triangle = game.forces[index].technologies[O.TRIANGLE_TECH]
    if triangle and triangle.researched then Network.find_triangles(list) end
    -- Advanced Virgo (2.30) joins a lone player's network from far away.
    local virgo = game.forces[index].technologies[O.VIRGO_TECH]
    if virgo and virgo.researched and not game.is_multiplayer() then
      list[#list + 1] = {surface = -1, range = Network.VIRGO_RANGE}
    end
    for i, v in ipairs(observing) do
      v.network = Network.gain(list, i)
      v.network.triangle = list[i].triangle ~= nil
      for _, partner in ipairs(v.network.partners) do
        local other = observing[partner.index]
        if other then partner.entity = other.entity else partner.virgo = true end
      end
    end
  end
  return by_force
end

return O
