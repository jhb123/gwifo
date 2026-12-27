--[[
One detector's state, worked out once an update: its arms, vacuum, laser, chamber contents and
data recorder, the problems that stop it locking, and its noise curve and range.
]]

local T = require("shared.techtree")
local N = require("scripts.noise")
local Env = require("scripts.environment")
local Vac = require("scripts.vacuum")
local Detectors = require("shared.detectors")
local Strain = require("shared.strain_data")
local G = require("scripts.detector.geometry")
local Envelope = require("scripts.detector.envelope")
local Fittings = require("scripts.detector.fittings")
local LaserBay = require("scripts.detector.laser_bay")

-- What is built into a detector, as a string that changes when a part goes in or comes out:
-- the contents of its chambers and of its lasers' bays, and which lasers they are. The plot
-- keeps the curve from before each change (scripts/detector/update.lua).
local function contents_key(entity, out)
  if not (entity and entity.valid) then return end
  local inv = entity.get_inventory(defines.inventory.chest)
  if not inv then return end
  local items = {}
  for _, it in pairs(inv.get_contents()) do items[#items + 1] = it.name .. "=" .. it.count end
  table.sort(items)
  out[#out + 1] = table.concat(items, ",")
end
local function hardware_key(vertex, arms, lasers)
  local out = {}
  contents_key(vertex, out)
  for _, arm in ipairs(arms) do contents_key(arm.end_station, out) end
  for _, l in ipairs(lasers) do
    out[#out + 1] = l.laser.name
    local bay = storage.laser_bays and storage.laser_bays[l.laser.unit_number]
    contents_key(bay, out)
  end
  return table.concat(out, "|")
end
local Underground = require("scripts.detector.underground")
local Cryo = require("scripts.detector.cryogenics")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local params_for, is_researched_by = S.params_for, S.is_researched_by
local scan_arm, arm_tile_position = G.scan_arm, G.arm_tile_position
local update_vacuum, gas_of = Envelope.update_vacuum, Envelope.gas_of

local function evaluate(v)
  local vertex = v.entity
  local class = class_of(v)
  local surface = vertex.surface
  local p = params_for(vertex.force, class)
  local ev = {problems = {}, p = p, hidden = T.hidden_terms(is_researched_by(vertex.force))}

  -- Arms. `sealed` arms end in an end station and hold vacuum; the interferometer
  -- needs two of them at least the class's min_arm long.
  local arms, short, valved = {}, {}, {}
  for i, d in ipairs(DIRS) do
    local arm = scan_arm(vertex, class, d)
    if arm then
      arm.dir = i
      local part = G.valved_part(arm)
      if part then table.insert(valved, part) end
      if arm.blocked then
        table.insert(ev.problems, {"gw.problem-pump-turned", gps_of(arm.blocked)})
      end
      if arm.end_station and arm.tubes >= class.min_arm then
        table.insert(arms, arm)
      elseif arm.end_station and arm.tubes >= 1 then
        table.insert(short, arm)
      end
    end
  end
  local sealed = {}
  for _, list in ipairs({arms, short, valved}) do
    for _, arm in ipairs(list) do if #sealed < 2 then table.insert(sealed, arm) end end
  end

  if #arms < 2 then
    table.insert(ev.problems, {"gw.problem-arms", class.min_arm})
  elseif #arms > 2 then
    table.insert(ev.problems, {"gw.problem-too-many-arms"})
  elseif (arms[1].dir - arms[2].dir) % 2 == 0 then
    table.insert(ev.problems, {"gw.problem-not-perpendicular"})
  end
  ev.arms = arms

  -- The site: tunnel under the detector, and whether it is KAGRA-type, which brings its
  -- force's KAGRA research to bear on it.
  local site = Underground.survey(vertex, class, arms)
  if site.kagra then
    p = params_for(vertex.force, class, {"kagra"})
    ev.p = p
  end

  -- Vacuum. The interferometer cannot hold lock while the gas column along an arm,
  -- or the gas in a test-mass chamber, is above the requirement (LIGO-M890001
  -- tables II-2 and section II.E).
  update_vacuum(v, ev, sealed, p)
  local worst_column = 0
  for _, arm in ipairs(arms) do
    local a = ev.vacuum.arms[arm.dir]
    arm.vac = a
    local total = Vac.sum(a.column)
    worst_column = math.max(worst_column, total)
    if total > Vac.LOCK_COLUMN then
      local where = arm_tile_position(vertex, class, arm.dir, a.worst_k or 1)
      table.insert(ev.problems, {"gw.problem-vacuum" .. class.text, DIR_NAMES[arm.dir], string.format("%.1e", total),
        {"gw.gas-" .. Vac.dominant(a.column)}, gps_pos(surface, where)})
    end
  end
  ev.pressure = worst_column
  if #arms > 0 and ev.vacuum.chamber_worst > Vac.LOCK_CHAMBER then
    local where = ev.vacuum.chamber_where
    local station = where == v.unit and vertex or nil
    for _, arm in ipairs(arms) do
      if arm.end_station.unit_number == where then station = arm.end_station end
    end
    table.insert(ev.problems, {"gw.problem-chamber-vacuum" .. class.text, string.format("%.1e", ev.vacuum.chamber_worst),
      station and gps_of(station) or "", S.chamber_name(vertex, arms, station)})
  end

  -- Laser: it must touch the chamber opposite an arm, because it shines through the beam
  -- splitter and straight on down that arm. With no arm yet, any side will do. An argon-ion laser also needs cooling water (1.10).
  local beside = class.reach + 2.5
  local near = {
    {vertex.position.x - beside, vertex.position.y - beside},
    {vertex.position.x + beside, vertex.position.y + beside},
  }
  local laser_dirs = {}
  for _, arm in ipairs(arms) do laser_dirs[#laser_dirs + 1] = DIRS[arm.dir] end
  if #arms == 0 then laser_dirs = DIRS end
  local lasers = Fittings.find_lasers(vertex, class, laser_dirs)
  local laser_power, warm = 0, false
  for _, l in ipairs(lasers) do
    local fraction = power_fraction(l.laser)
    if fraction > 0.5 and not Fittings.cool(l.laser, DT) then
      fraction, warm = 0, true
    end
    laser_power = math.max(laser_power, fraction)
  end
  ev.laser_fraction = laser_power
  ev.lasers = lasers
  if laser_power <= 0.5 then
    local key = #lasers == 0 and "gw.problem-laser" or (warm and "gw.problem-laser-cooling" or "gw.problem-laser-power")
    table.insert(ev.problems, {key})
  end

  -- Chamber contents. Effective isolation is set by the worst-isolated chamber.
  local stages, bare = p.max_stages, {}
  local function isolate(chamber)
    local n = class.free_stages + count_item(chamber, "gw-seismic-isolation-stack")
    if n < 1 then bare[#bare + 1] = S.chamber_name(vertex, arms, chamber) end
    stages = math.min(stages, n)
  end
  isolate(vertex)
  if count_item(vertex, "gw-beam-splitter") < 1 then
    table.insert(ev.problems, {"gw.problem-beam-splitter"})
  end
  if Fittings.count_any(vertex, Fittings.PHOTODETECTORS) < 1 then
    table.insert(ev.problems, {"gw.problem-photodetector"})
  end
  -- The fringe lock reads the sidebands a Pockels cell in the laser puts on its light (1.11).
  local modulated = false
  for _, l in ipairs(lasers) do
    if LaserBay.count(l.laser, Fittings.POCKELS_CELL) > 0 then modulated = true end
  end
  if #lasers > 0 and not modulated then
    table.insert(ev.problems, {"gw.problem-pockels-cell"})
  end
  for _, arm in pairs(arms) do
    local es = arm.end_station
    isolate(es)
    if Fittings.count_any(es, Fittings.TEST_MASSES) < 1 then
      table.insert(ev.problems, {"gw.problem-test-mass", DIR_NAMES[arm.dir]})
    end
  end
  ev.stages = stages
  if #bare > 0 then
    table.insert(ev.problems, {"gw.problem-isolation", S.name_list(bare)})
  end

  -- The parts that let the detector use its force's research.
  Fittings.apply(p, ev, {vertex = vertex, class = class, arms = arms, lasers = lasers, scan_arm = scan_arm})
  ev.hardware = hardware_key(vertex, arms, lasers)
  Underground.apply(p, ev, site, {vertex = vertex, class = class, arms = arms})
  if class.key == "km" then
    local stations = {vertex}
    for _, arm in ipairs(arms) do stations[#stations + 1] = arm.end_station end
    Fittings.track_cleanliness(v, ev, stations)
  end
  local function missing(key, ...) table.insert(ev.notices, {"gw.notice-" .. key, ...}) end

  -- Recorder
  ev.recorder = surface.find_entities_filtered{name = class.recorder, area = near}[1]
  if not ev.recorder then
    table.insert(ev.problems, {"gw.problem-recorder"})
  end

  -- Noise curve: computed whenever the arms exist, so the plot shows what the
  -- detector would do even while it is still pumping down.
  if #arms == 2 and (arms[1].dir - arms[2].dir) % 2 == 1 then
    local l1, l2 = arms[1].length, arms[2].length
    local length = (l1 + l2) / 2
    -- The factory's noise at the three test-mass stations: the vertex holds both
    -- input masses, each end station one end mass.
    local d1, d2 = DIRS[arms[1].dir], DIRS[arms[2].dir]
    local stations = {
      {x = vertex.position.x, y = vertex.position.y, arms = {d1, d2}},
      {x = arms[1].end_station.position.x, y = arms[1].end_station.position.y, arms = {d1}},
      {x = arms[2].end_station.position.x, y = arms[2].end_station.position.y, arms = {d2}},
    }
    Env.set_vertex(v.unit, surface.index, stations)
    ev.env, ev.env_info = Env.spectrum(v.unit, DT)
    ev.config = {
      length = length * (class.metres_per_tile / N.LENGTH_UNIT_M),
      mismatch = math.abs(l1 - l2) / length,
      stages = math.max(stages, 0),
      laser_fraction = math.max(laser_power, 0.01),
      gas = gas_of(ev.vacuum.arms[arms[1].dir].column, ev.vacuum.arms[arms[2].dir].column),
      chamber_gas = ev.vacuum.chamber,
      env = ev.env,
    }
    -- The dials of the status panel (scripts/gui/tuning.lua).
    for k, value in pairs(v.tuning or {}) do ev.config[k] = value end
    -- Optics with point absorbers take less power (2.21).
    Fittings.point_absorbers(p, ev, ev.config, missing)
    -- Cold test masses settle their temperature, within the heat budget.
    Cryo.apply(v, p, ev, {vertex = vertex, arms = arms, config = ev.config, kagra = site.kagra}, missing)
    ev.curve = N.curve(p, ev.config)
    ev.range = N.range(ev.curve)
    ev.limit, ev.limit_freq = N.limiting_term(ev.curve)
    ev.rate = Strain.detection_rate(ev.range)
    ev.basic_rate = Strain.basic_rate(ev.range)
  else
    Env.remove_vertex(v.unit)
  end

  if #ev.problems == 0 and game.tick < v.relock_until then
    table.insert(ev.problems, {"gw.problem-relocking", math.ceil((v.relock_until - game.tick) / 60)})
  end
  return ev
end


return evaluate
