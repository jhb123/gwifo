--[[
Gravitational Wave Interferometer: runtime.

Once a second, each vertex chamber (the beam splitter) is evaluated as a
Michelson interferometer after Weiss (1972), Fig. 1:

  laser -> vertex chamber (beam splitter) -> two perpendicular arms of beam tube
        -> end stations (test masses)

The script:
  1. finds two straight, perpendicular arms of beam tube ending in end stations,
  2. pumps the arms down from atmosphere with the pump chambers in them, following
     the pressure of each gas along the tube (scripts/vacuum.lua),
  3. checks the laser, the chamber contents, and the data recorder,
  4. if all is well, locks the interferometer, computes its noise curve
     (scripts/noise.lua) and inspiral range, and writes strain data (a science pack)
     into the data recorder: steadily from an insensitive detector, and with each
     detection from one that can detect (shared/strain_data.lua),
  5. completes milestone technologies when the detector reaches their range.

Locked detectors of one force work together: they hear the same signals, and each records
more strain data for its partners (shared/network.lua).

The factory itself is a noise source: machines, trains, explosions, rocket launches,
and biter nests shake the ground under the test masses (scripts/environment.lua).

Detector parameters come from researched technologies (shared/techtree.lua).
]]

local T = require("shared.techtree")
local N = require("scripts.noise")
local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Factory = require("scripts.demo_factory")
local Vac = require("scripts.vacuum")
local Detectors = require("shared.detectors")
local Strain = require("shared.strain_data")
local Network = require("shared.network")
local Gallery = require("scripts.gallery")

local UPDATE_TICKS = 60
local DT = UPDATE_TICKS / 60

-- Detector classes (shared/detectors.lua). `reach` is from a chamber's centre to the
-- centre of the first tile outside it: 3 for a 5x5 chamber.
local VERTEX_NAMES, TUBE_NAMES = {}, {}
for _, class in pairs(Detectors.classes) do
  class.reach = (prototypes.entity[class.vertex].tile_width + 1) / 2
  VERTEX_NAMES[#VERTEX_NAMES + 1] = class.vertex
  TUBE_NAMES[#TUBE_NAMES + 1] = class.tube
end
local KM = Detectors.classes.km
local BENCH = Detectors.classes.prototype

-- The class of a registered vertex. Saves from before there were classes hold only
-- kilometre detectors.
local function class_of(v)
  return Detectors.classes[v.class or "km"]
end

local function is_vertex(entity)
  return entity and entity.valid and Detectors.by_vertex[entity.name] ~= nil
end

local RELOCK_TICKS = 600        -- time to reacquire lock after a parametric instability
local PI_LOCK_LOSS_RATE = 1 / 60

local DIRS = {{x = 0, y = -1}, {x = 1, y = 0}, {x = 0, y = 1}, {x = -1, y = 0}}
local DIR_NAMES = {"north", "east", "south", "west"}

local SOURCES = {
  {weight = 55, name = {"gw.source-bbh"}},
  {weight = 25, name = {"gw.source-bns"}},
  {weight = 12, name = {"gw.source-nsbh"}},
  {weight = 8,  name = {"gw.source-burst"}},
}

-- Crab pulsar (NP 0532) at 60.4 Hz: integrate 1/h^2 until the threshold.
local CRAB_FREQ = N.CRAB_FREQ
local CRAB_THRESHOLD = N.CRAB_THRESHOLD

-- Small transients from the enemy, in kg TNT-equivalent of ground shaking (game choice).
local SPAWN_KG = 0.05       -- a biter born from a nest
local NEST_DEATH_KG = 5     -- a nest's death throes

------------------------------------------------------------------------------
-- Storage
------------------------------------------------------------------------------

local function init_storage()
  storage.vertices = storage.vertices or {}
  storage.detections = storage.detections or 0
  storage.detections_by_force = storage.detections_by_force or {}
  storage.coincidences_by_force = storage.coincidences_by_force or {}   -- heard by two or more
  storage.basic_by_force = storage.basic_by_force or {}   -- basic strain data recorded
  storage.first_detection_done = storage.first_detection_done or false
  Env.init()
end

local function register_vertex(entity)
  if not is_vertex(entity) then return end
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
end

local function scan_all_vertices()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = VERTEX_NAMES}) do
      register_vertex(e)
    end
  end
end

local function is_researched_by(force)
  local techs = force.technologies
  return function(name)
    local t = techs[name]
    return t and t.researched
  end
end

local function params_for(force, class)
  return T.limit_params(T.detector_params(is_researched_by(force)), class.limits)
end

------------------------------------------------------------------------------
-- Geometry
------------------------------------------------------------------------------

local function tile_area(p, r)
  r = r or 0.3
  return {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
end

-- The pump chamber at a tile, if any.
local function pump_at(surface, p)
  for _, e in pairs(surface.find_entities_filtered{position = p, type = "electric-energy-interface", limit = 2}) do
    if Vac.PUMPS[e.name] and not Vac.PUMPS[e.name].bench then return e end
  end
end

-- Walk outward from the vertex along one direction over beam tubes and pump chambers,
-- and look for an end station centred on the axis just past the last tile. A pump
-- chamber counts if the beam runs through it: turned along the arm and centred on
-- it, entered at its near face. Returns the arm with its tiles, or nil.
local function scan_arm(vertex, class, d)
  local REACH = class.reach
  local surface = vertex.surface
  local p = {x = vertex.position.x + REACH * d.x, y = vertex.position.y + REACH * d.y}
  local tiles = {}
  local blocked
  while #tiles < class.max_arm do
    local tube = surface.find_entity(class.tube, p)
    if tube then
      tiles[#tiles + 1] = {kind = "tube", unit = tube.unit_number}
      p = {x = p.x + d.x, y = p.y + d.y}
    else
      local pump = pump_at(surface, p)
      if not pump then break end
      local dir = pump.direction
      local along_y = dir == defines.direction.north or dir == defines.direction.south
      local centre = {x = p.x + d.x / 2, y = p.y + d.y / 2}
      local aligned = (along_y == (d.y ~= 0)) and math.abs(pump.position.x - centre.x) < 0.1
        and math.abs(pump.position.y - centre.y) < 0.1
      if not aligned then
        blocked = pump
        break
      end
      for _ = 1, 2 do
        tiles[#tiles + 1] = {kind = "pump", unit = pump.unit_number, pump = pump.unit_number, entity = pump}
      end
      p = {x = p.x + 2 * d.x, y = p.y + 2 * d.y}
    end
  end
  if #tiles == 0 then return blocked and {tubes = 0, tiles = tiles, blocked = blocked} or nil end

  local n = #tiles
  local arm = {tubes = n, tiles = tiles, blocked = blocked}
  -- p is one past the last tile; the end station's centre is REACH past the last tile.
  local centre = {x = p.x + (REACH - 1) * d.x, y = p.y + (REACH - 1) * d.y}
  for _, es in pairs(surface.find_entities_filtered{name = class.end_station, area = tile_area(centre)}) do
    if math.abs(es.position.x - centre.x) < 0.1 and math.abs(es.position.y - centre.y) < 0.1 then
      arm.end_station = es
    end
  end
  arm.length = n + 2 * REACH - 1  -- centre of vertex to centre of end station, in tiles
  return arm
end

local function power_fraction(entity)
  local cap = entity.electric_buffer_size
  if not cap or cap <= 0 then return 0 end
  return math.min(1, entity.energy / cap)
end

local function count_item(entity, name)
  local inv = entity.get_inventory(defines.inventory.chest)
  return inv and inv.get_item_count(name) or 0
end

------------------------------------------------------------------------------
-- Vacuum (scripts/vacuum.lua)
------------------------------------------------------------------------------

local function gps_of(entity)
  return string.format("[gps=%d,%d,%s]", entity.position.x, entity.position.y, entity.surface.name)
end

local function gps_pos(surface, p)
  return string.format("[gps=%d,%d,%s]", p.x, p.y, surface.name)
end

-- The beam's mean gas over both arms.
local function gas_of(a, b)
  local g = {}
  for _, s in ipairs(Vac.SPECIES) do g[s] = math.max(0, (a[s] + b[s]) / 2) end
  return g
end

-- Hours of vacuum time per update.
local VACUUM_HOURS = DT * Vac.HOURS_PER_SECOND
-- A demo's vacuum is already established when it is built: its arms have been pumped
-- down and conditioned for a year (M890001 table IV-D-2 gives the unbaked water
-- pressure after a year), so it starts at the steady pressure its pumps hold.
local DEMO_AGE_HOURS = 8760

local function pump_state(unit, name)
  storage.pumps = storage.pumps or {}
  local ps = storage.pumps[unit]
  if not ps or ps.name ~= name then
    ps = Vac.new_pump(name)
    storage.pumps[unit] = ps
  end
  return ps
end

--[[
Build the vacuum envelope's chain of tiles: the first sealed arm's end station, its
tiles from the far end in, the vertex, the second sealed arm's tiles outward, its end
station. An arm is sealed when it ends in an end station; an open arm is vented and
not followed. Returns tiles, the pump entities by unit, and a cheap signature.
]]
local function vacuum_tiles(v, sealed)
  local REACH = class_of(v).reach
  local tiles, pumps = {}, {}
  local sig = 0
  local function add(t)
    tiles[#tiles + 1] = t
    sig = (sig * 31 + (t.unit or 0) + #tiles) % 2147483647
    if t.entity then pumps[t.unit] = t.entity; t.entity = nil end
  end
  local function arm_tiles(arm, reverse)
    local n = #arm.tiles
    for j = 1, n do
      local k = reverse and (n - j + 1) or j
      local t = arm.tiles[k]
      add({key = arm.dir * 100000 + k, unit = t.unit, kind = t.kind, pump = t.pump, entity = t.entity,
           dir = arm.dir, k = k})
    end
  end
  local a1, a2 = sealed[1], sealed[2]
  if a1 then
    add({key = a1.dir * 100000 + 99999, unit = a1.end_station.unit_number, kind = "chamber", dir = a1.dir,
         k = a1.length - REACH + 1, station = a1.end_station})
    arm_tiles(a1, true)
  end
  add({key = 0, unit = v.unit, kind = "chamber", k = 0, station = v.entity})
  if a2 then
    arm_tiles(a2, false)
    add({key = a2.dir * 100000 + 99999, unit = a2.end_station.unit_number, kind = "chamber", dir = a2.dir,
         k = a2.length - REACH + 1, station = a2.end_station})
  end
  return tiles, pumps, sig .. ":" .. #tiles
end

-- The pumps standing beside a chamber, corners included.
local function pumps_beside(station, class)
  local p, r = station.position, class.reach
  return station.surface.find_entities_filtered{name = class.chamber_pumps,
    area = {{p.x - r, p.y - r}, {p.x + r, p.y + r}}}
end

-- Pump the envelope for one update. Fills ev with per-arm columns, chamber pressures,
-- and pump states. sealed: arms ending in end stations, at most two.
local function update_vacuum(v, ev, sealed, p)
  local class = class_of(v)
  local geom = Vac.GEOMETRY[class.key]
  local tiles, pump_entities, sig = vacuum_tiles(v, sealed)
  local vac = v.vac
  if not (vac and vac.sig == sig) then
    local cells = Vac.segment(tiles, geom)
    for _, c in ipairs(cells) do
      local t = tiles[c.first]
      c.dir, c.k0, c.k1 = t.dir, t.k, tiles[c.last].k
      c.station_unit = t.kind == "chamber" and t.unit or nil
    end
    Vac.remap(vac and vac.snap, tiles, cells)
    -- Which cells each tube and pump chamber lies in, for their panels.
    local cell_of = {}
    for i, c in ipairs(cells) do
      for j = c.first, c.last do
        local u = tiles[j].unit
        if u and tiles[j].kind ~= "chamber" then
          local w = cell_of[u]
          if w then w[2] = i else cell_of[u] = {i, i} end
        end
      end
    end
    vac = {sig = sig, cells = cells, snap = Vac.snapshot(tiles, cells), cell_of = cell_of}
    v.vac = vac
  end
  local cells = vac.cells
  -- A demo is conditioned once, when both its arms are first sealed.
  local conditioning = v.conditioned_hours and #sealed == 2

  -- Pumps: a pump chamber in line spans two cells, half its speed in each. A
  -- prototype's pumps stand beside its chambers.
  local pump_list = {}
  local function add_pump(c, e, share)
    local unit = e.unit_number
    local ps = pump_state(unit, e.name)
    local powered = conditioning or power_fraction(e) > 0.5
    c.pumps = c.pumps or {}
    table.insert(c.pumps, {ps = ps, share = share, powered = powered, unit = unit})
    pump_list[unit] = pump_list[unit] or {e = e, ps = ps, powered = powered, cells = {}, dir = c.dir}
    table.insert(pump_list[unit].cells, c)
  end
  for i, c in ipairs(cells) do
    c.pumps = nil
    if c.pump then
      local e = pump_entities[c.pump]
      if e and e.valid then add_pump(c, e, 0.5) end
    elseif class.chamber_pumps and c.kind == "chamber" then
      for _, e in ipairs(pumps_beside(tiles[c.first].station, class)) do
        -- A pump between two chambers of one detector serves the first.
        if not pump_list[e.unit_number] then
          add_pump(c, e, 1)
          vac.cell_of[e.unit_number] = {i, i}
        end
      end
    end
    c.coated = p.neg_coating and c.kind == "tube" or nil
  end

  local opts = {q_h2 = p.h2_outgassing, bakeout = p.uhv}
  if conditioning then
    -- The pumps count as running for this update too: on the tick a demo is built,
    -- its pumps' buffers have not yet filled.
    Vac.condition(cells, v.conditioned_hours, geom, opts)
    v.conditioned_hours = nil
  end
  local took = Vac.step(cells, VACUUM_HOURS, geom, opts)
  for unit, pm in pairs(pump_list) do
    local kw, released = Vac.pump_after(pm.ps, took[pm.ps] or {}, VACUUM_HOURS, pm.powered)
    local usage = kw * 1000 / 60
    if math.abs((pm.e.power_usage or 0) - usage) > 1e-6 then pm.e.power_usage = usage end
    if released then
      -- A warming cryopanel gives its frost back to the tube it sits in.
      for _, c in ipairs(pm.cells) do
        for s, q in pairs(released) do c.state[s] = c.state[s] + q / #pm.cells / c.volume end
      end
    end
  end
  -- Each chamber's speed for each gas, summed over its two cells.
  for _, c in ipairs(cells) do
    for _, entry in ipairs(c.pumps or {}) do
      local pm = pump_list[entry.unit]
      pm.sp = pm.sp or {h2 = 0, h2o = 0, n2 = 0}
      for _, g in ipairs(Vac.SPECIES) do
        pm.sp[g] = pm.sp[g] + ((entry.sp and entry.sp[g]) or 0) * entry.share
      end
    end
    c.pumps = nil
  end

  -- Columns along each sealed arm, chamber pressures, and the worst tile.
  ev.vacuum = {arms = {}, pumps = pump_list}
  local chamber_sum = {h2 = 0, h2o = 0, n2 = 0}
  local chamber_w, chamber_worst, chamber_where = 0, 0, nil
  for _, arm in ipairs(sealed) do
    local i0, i1
    local worst, worst_k = 0, nil
    for i, c in ipairs(cells) do
      if c.dir == arm.dir and c.kind ~= "chamber" then
        i0 = i0 or i
        i1 = i
        local pt = Vac.total(c.state)
        if pt > worst then worst, worst_k = pt, math.floor((c.k0 + c.k1) / 2) end
      end
    end
    local column = i0 and Vac.column(cells, i0, i1) or {h2 = 0, h2o = 0, n2 = 0}
    local pumps = 0
    for _, t in ipairs(arm.tiles) do if t.kind == "pump" then pumps = pumps + 0.5 end end
    ev.vacuum.arms[arm.dir] = {column = column, worst = worst, worst_k = worst_k, pumps = pumps,
                               length = arm.length}
  end
  for _, c in ipairs(cells) do
    if c.kind == "chamber" then
      local w = c.station_unit == v.unit and 2 or 1   -- the vertex holds both input masses
      for s in pairs(chamber_sum) do chamber_sum[s] = chamber_sum[s] + c.state[s] * w end
      chamber_w = chamber_w + w
      local pt = Vac.total(c.state)
      if pt > chamber_worst then chamber_worst, chamber_where = pt, c.station_unit end
    end
  end
  for s in pairs(chamber_sum) do chamber_sum[s] = chamber_sum[s] / math.max(chamber_w, 1) end
  ev.vacuum.chamber = chamber_sum
  ev.vacuum.chamber_worst = chamber_worst
  ev.vacuum.chamber_where = chamber_where
end

-- Position of the k-th tile of arm `dir` from the vertex.
local function arm_tile_position(vertex, class, dir, k)
  local d = DIRS[dir]
  local r = class.reach + k - 1
  return {x = vertex.position.x + r * d.x, y = vertex.position.y + r * d.y}
end

-- The pressure profile for the plot: distance from the vertex in the class's unit, the
-- first arm negative.
local function vacuum_profile(v)
  local class = class_of(v)
  local per_tile = class.metres_per_tile / (class.unit == "km" and 1000 or 1)
  local vac = v.vac
  if not vac then return nil end
  local prof = {x = {}, h2 = {}, h2o = {}, n2 = {}, total = {}, pumps = {}, limit = Vac.LOCK_COLUMN,
                unit = class.unit}
  local first_dir
  for _, c in ipairs(vac.cells) do
    if c.dir and not first_dir then first_dir = c.dir end
    local k = (c.k0 + c.k1) / 2
    if c.kind == "chamber" and c.dir then k = c.k0 end
    local km = (k > 0 and (k + class.reach - 1) or 0) * per_tile
    if c.dir and c.dir == first_dir then km = -km end
    prof.x[#prof.x + 1] = km
    for _, s in ipairs({"h2", "h2o", "n2"}) do prof[s][#prof[s] + 1] = c.state[s] end
    prof.total[#prof.total + 1] = Vac.total(c.state)
    if c.pump and (#prof.pumps == 0 or prof.pumps[#prof.pumps] ~= km) then prof.pumps[#prof.pumps + 1] = km end
  end
  -- Pump chambers span two cells: keep one tick per chamber.
  local ticks, last = {}, nil
  for _, x in ipairs(prof.pumps) do
    if not last or math.abs(x - last) > 1.5 * per_tile then ticks[#ticks + 1] = x end
    last = x
  end
  prof.pumps = ticks
  return prof
end

------------------------------------------------------------------------------
-- Evaluation
------------------------------------------------------------------------------

local function evaluate(v)
  local vertex = v.entity
  local class = class_of(v)
  local surface = vertex.surface
  local p = params_for(vertex.force, class)
  local ev = {problems = {}, p = p, hidden = T.hidden_terms(is_researched_by(vertex.force))}

  -- Arms. `sealed` arms end in an end station and hold vacuum; the interferometer
  -- needs two of them at least the class's min_arm long.
  local arms, short = {}, {}
  for i, d in ipairs(DIRS) do
    local arm = scan_arm(vertex, class, d)
    if arm then
      arm.dir = i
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
  for _, list in ipairs({arms, short}) do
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
      station and gps_of(station) or ""})
  end

  -- Laser: it must touch the chamber opposite an arm, because it shines through the beam
  -- splitter and straight on down that arm. With no arm yet, any side will do.
  local beside = class.reach + 2.5
  local near = {
    {vertex.position.x - beside, vertex.position.y - beside},
    {vertex.position.x + beside, vertex.position.y + beside},
  }
  local laser_dirs = {}
  for _, arm in ipairs(arms) do laser_dirs[#laser_dirs + 1] = DIRS[arm.dir] end
  if #arms == 0 then laser_dirs = DIRS end
  local function in_line(l)
    for _, d in ipairs(laser_dirs) do
      if Detectors.shines_down(vertex.position, class.reach - 0.5, l.position, l.tile_width / 2, d) then return true end
    end
    return false
  end
  local laser_power, laser_found = 0, false
  for _, l in pairs(surface.find_entities_filtered{name = class.laser, area = near}) do
    if in_line(l) then
      laser_found = true
      laser_power = math.max(laser_power, power_fraction(l))
    end
  end
  ev.laser_fraction = laser_power
  if laser_power <= 0.5 then
    table.insert(ev.problems, {laser_found and "gw.problem-laser-power" or "gw.problem-laser"})
  end

  -- Chamber contents. Effective isolation is set by the worst-isolated chamber.
  local stages = math.min(class.free_stages + count_item(vertex, "gw-seismic-isolation-stack"), p.max_stages)
  if count_item(vertex, "gw-beam-splitter") < 1 then
    table.insert(ev.problems, {"gw.problem-beam-splitter"})
  end
  if count_item(vertex, "gw-photodetector") < 1 then
    table.insert(ev.problems, {"gw.problem-photodetector"})
  end
  for _, arm in pairs(arms) do
    local es = arm.end_station
    stages = math.min(stages, class.free_stages + count_item(es, "gw-seismic-isolation-stack"))
    if count_item(es, "gw-test-mass") < 1 then
      table.insert(ev.problems, {"gw.problem-test-mass", DIR_NAMES[arm.dir]})
    end
  end
  ev.stages = stages
  if stages < 1 then
    table.insert(ev.problems, {"gw.problem-isolation"})
  end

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

------------------------------------------------------------------------------
-- Detections and milestones
------------------------------------------------------------------------------

local function pick_source()
  local total = 0
  for _, s in pairs(SOURCES) do total = total + s.weight end
  local r = math.random() * total
  for _, s in pairs(SOURCES) do
    r = r - s.weight
    if r <= 0 then return s.name end
  end
  return SOURCES[1].name
end

local function gps(entity)
  return string.format("[gps=%d,%d,%s]", entity.position.x, entity.position.y, entity.surface.name)
end

local function record(ev, name, amount)
  if ev.recorder and ev.recorder.valid then
    return ev.recorder.insert{name = name, count = amount}
  end
  return 0
end

-- The steady output of a detector too insensitive to detect anything.
local function record_basic(v, ev)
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

-- One detector's part in a detection: its strain data, and a label above it.
local function record_detection(v, source, snr)
  local vertex = v.entity
  -- The network's bonus comes in fractions of a unit, which carry over to the next.
  local exact = (1 + math.floor(snr / 16)) * (1 + v.network.bonus) + (v.carry or 0)
  local data = math.floor(exact + 1e-9)
  v.carry = math.max(0, exact - data)
  local got = record(v.last, Strain.INTERMEDIATE, data)
  v.detections = (v.detections or 0) + 1

  -- One label at a time: at high rates new detections arrive before old labels fade.
  if v.label and v.label.valid then v.label.destroy() end
  v.label = rendering.draw_text{
    text = {"gw.flash", source, string.format("%.0f", snr)},
    surface = vertex.surface,
    target = {entity = vertex, offset = {0, -2.5}},
    color = {0.4, 1, 0.6},
    scale = 1.4,
    alignment = "center",
    time_to_live = 180,
  }
  if got < data then
    vertex.force.print({"gw.data-lost", gps(vertex)})
  end
end

-- One signal reaches every detector: each of a force's observing detectors hears it if its
-- own range allows, and together they make one detection.
local function detect(force, observing, signal, source)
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

  local text = {"gw.heard-by-one", string.format("%.1f", best_snr)}
  if #snrs > 1 then
    storage.coincidences_by_force = storage.coincidences_by_force or {}
    storage.coincidences_by_force[index] = (storage.coincidences_by_force[index] or 0) + 1
    text = {"gw.heard-by-several", string.format("%.1f", Network.combined_snr(snrs)), #snrs}
  end
  if not storage.first_detection_done then
    storage.first_detection_done = true
    force.print({"gw.first-detection", source, text, gps(best.entity)})
  elseif best_snr >= 30 then
    force.print({"gw.loud-detection", source, text, gps(best.entity)})
  end
  return true
end

local function integrate_pulsar(v, ev)
  if v.crab_detected or not ev.p.pulsar or ev.rate == 0 then return end
  -- A narrow-band search: the noise at exactly the pulsar's frequency, so a spectral
  -- line from the factory counts only as far as its tail reaches 60.4 Hz.
  local h = N.total_at(CRAB_FREQ, ev.p, ev.config, ev.curve.optics)
  v.cw_integration = v.cw_integration + DT / (h * h)
  if v.cw_integration >= CRAB_THRESHOLD then
    v.crab_detected = true
    record(ev, Strain.INTERMEDIATE, 50)
    v.entity.force.print({"gw.crab-detected", gps(v.entity)})
  end
end

local function prerequisites_done(tech)
  for _, pre in pairs(tech.prerequisites) do
    if not pre.researched then return false end
  end
  return true
end

-- Complete any milestone whose condition the force now meets. best_lock: the longest time
-- in seconds that one of its prototypes has held lock.
local function check_milestones(force, best_range, best_lock)
  for _, m in ipairs(T.milestones) do
    local tech = force.technologies[m.name]
    if tech and not tech.researched and prerequisites_done(tech) then
      local met
      if m.first_detection then
        met = (storage.detections_by_force[force.index] or 0) > 0
      elseif m.prototype_lock then
        met = (best_lock or 0) >= m.prototype_lock
      elseif m.basic_data then
        met = (storage.basic_by_force[force.index] or 0) >= m.basic_data
      else
        met = best_range and best_range >= m.range
      end
      if met then
        tech.researched = true
        force.print({"gw.milestone-reached", {"technology-name." .. m.name}})
      end
    end
  end
end

------------------------------------------------------------------------------
-- Visuals
------------------------------------------------------------------------------

-- Status lamps on top of the beam tubes: steady green while the detector is locked,
-- flashing red while it is not. One every LAMP_SPACING tubes, and on the first and
-- last tube of each arm.
local LAMP_SPACING = 10
local LAMP_OFFSETS = prototypes.mod_data["gw-lamp-offsets"].data
local LAMP_COLOURS = {green = {0.2, 1, 0.3}, red = {1, 0.15, 0.1}}

-- Each entry of v.lamps.objects is a {lamp, light} pair. Saves from before the off
-- lamp hold the render objects themselves. Test with object_name: indexing a render
-- object with a key it lacks, such as lamp, is an error.
local function is_render_object(obj)
  return obj.object_name == "LuaRenderObject"
end

local function clear_lamps(v)
  for _, obj in pairs(v.lamps and v.lamps.objects or {}) do
    for _, o in pairs(is_render_object(obj) and {obj} or {obj.lamp, obj.light}) do
      if o.valid then o.destroy() end
    end
  end
  v.lamps = nil
end

local function update_lamps(v, ev)
  local vertex = v.entity
  local class = class_of(v)
  if not class.lamps then return end
  local colour = v.locked and "green" or "red"
  local key = colour
  for _, arm in pairs(ev.arms) do key = key .. ";" .. arm.dir .. ":" .. arm.tubes end
  local stale = v.lamps and v.lamps.objects[1] and is_render_object(v.lamps.objects[1])
  if stale or not (v.lamps and v.lamps.key == key) then
    clear_lamps(v)
    local objects = {}
    for _, arm in pairs(ev.arms) do
      for k = 0, arm.tubes - 1 do
        if k == 0 or k == arm.tubes - 1 or k % LAMP_SPACING == math.floor(LAMP_SPACING / 2) then
          local tube = vertex.surface.find_entity(class.tube, arm_tile_position(vertex, class, arm.dir, k + 1))
          if tube then
            table.insert(objects, {
              lamp = rendering.draw_sprite{
                sprite = "gw-arm-lamp-" .. colour, target = tube, surface = vertex.surface,
                render_layer = "higher-object-under"},
              light = rendering.draw_light{
                sprite = "utility/light_small", target = {entity = tube, offset = LAMP_OFFSETS[colour]},
                surface = vertex.surface, color = LAMP_COLOURS[colour], intensity = 0.9, scale = 0.7,
                minimum_darkness = 0.2}})
          end
        end
      end
    end
    v.lamps = {key = key, objects = objects}
  end
  -- Red lamps flash, a second on and a second off. Between flashes the lamp shows
  -- unlit rather than vanishing.
  local on = colour == "green" or math.floor(game.tick / UPDATE_TICKS) % 2 == 0
  local sprite = on and "gw-arm-lamp-" .. colour or "gw-arm-lamp-off"
  for _, obj in pairs(v.lamps.objects) do
    if obj.lamp.valid then obj.lamp.sprite = sprite end
    if obj.light.valid then obj.light.visible = on end
  end
end

------------------------------------------------------------------------------
-- GUI: a panel beside the vertex chamber's inventory
------------------------------------------------------------------------------

local PANEL = "gw_status_panel"

local function fmt_range(mpc)
  if mpc >= 1000 then return string.format("%.2f Gpc", mpc / 1000) end
  if mpc >= 1 then return string.format("%.0f Mpc", mpc) end
  if mpc >= 1e-3 then return string.format("%.0f kpc", mpc * 1000) end
  if mpc >= 1e-4 then return string.format("%.1f kpc", mpc * 1000) end
  return string.format("%.2g pc", mpc * 1e6)
end

-- A contributor's label, "kind|name", as a localised name.
local function source_name(label)
  local kind, name = label:match("^([^|]+)|(.*)$")
  if kind == "blast" then return {"gw.pem-" .. name} end
  if kind == "launch" then return {"gw.pem-launch"} end
  if name and prototypes.entity[name] then return prototypes.entity[name].localised_name end
  return label
end

-- Physical environment monitoring, as LIGO calls it: what in the factory the
-- detector hears, and where. Returns the panel's captions, title first.
local function pem_rows(v, ev)
  local env = ev.env
  if not env then return nil end
  local rows = {{"gw.pem-title", string.format("%.2g", env.v_rms * 1e6)}}
  if #env.top == 0 then
    rows[2] = {"gw.pem-quiet"}
    return rows
  end
  for _, t in ipairs(env.top) do
    local kind, name = t.label:match("^([^|]+)|(.*)$")
    local where = ""
    if kind and kind ~= "blast" and kind ~= "launch" and kind ~= "train" then
      local e = Env.loudest(v.unit, kind, name)
      if e then where = gps(e) end
    end
    rows[#rows + 1] = {"gw.pem-line", source_name(t.label), string.format("%.0f", 100 * t.share), where}
  end
  return rows
end

local function add_pem(frame, line, v, ev)
  local rows = pem_rows(v, ev)
  if not rows then return end
  frame.add{type = "line"}
  for i, caption in ipairs(rows) do line(frame, caption, i == 1 and "default-bold" or nil) end
end

-- The detector's network: who observes with it, and how its bonus is worked out. Returns
-- the panel's captions, title first.
local PARTNER_LINES = Network.MAX_SIZE - 1
local function network_rows(v)
  local net = v.network
  if not net then return {{"gw.net-title", 0}, {"gw.net-unlocked"}} end
  local rows = {{"gw.net-title", #net.partners + 1}}
  local function pct(x) return string.format("%.0f", 100 * x) end
  if #net.partners == 0 then
    rows[2] = {"gw.net-alone", pct(Network.DOUBLING_BONUS), Network.FULL_SEPARATION}
    return rows
  end
  rows[2] = {"gw.net-bonus", pct(net.bonus)}
  for i, p in ipairs(net.partners) do
    if i > PARTNER_LINES then
      rows[#rows + 1] = {"gw.net-more", #net.partners - PARTNER_LINES}
      break
    end
    rows[#rows + 1] = {"gw.net-partner", p.entity.valid and gps(p.entity) or "",
      p.distance and {"gw.net-distance", string.format("%.0f", p.distance)} or {"gw.net-elsewhere"},
      pct(p.separation), pct(p.sensitivity), string.format("%.2f", p.credit)}
  end
  rows[#rows + 1] = {"gw.net-size", string.format("%.2f", net.size), Network.MAX_SIZE,
                     pct(Network.DOUBLING_BONUS)}
  rows[#rows + 1] = {"gw.net-why", Network.FULL_SEPARATION}
  return rows
end

local function add_network(frame, line, v)
  frame.add{type = "line"}
  for i, caption in ipairs(network_rows(v)) do line(frame, caption, i == 1 and "default-bold" or nil) end
end

local function fmt_p(x) return string.format("%.1e", x) end

-- What a pump chamber is doing: "pumping", "waiting" (for the arm to be roughed
-- below its starting pressure), "regenerating", or "no-power".
local function pump_status(pm)
  local def = Vac.PUMPS[pm.ps.name]
  if pm.ps.regen and pm.ps.regen > 0 then return "regenerating" end
  if not pm.powered and not def.passive then return "no-power" end
  if def.rough or pm.ps.running then return "pumping" end
  return "waiting"
end

-- How many of an arm's pump chambers are in each state.
local function pump_summary(ev, dir)
  local counts = {}
  for _, pm in pairs(ev.vacuum and ev.vacuum.pumps or {}) do
    if pm.e.valid then
      local d = pm.dir
      if d == dir then
        local key = pm.e.name
        counts[key] = counts[key] or {n = 0, running = 0, regen = 0}
        local c = counts[key]
        c.n = c.n + 1
        if pm.ps.regen and pm.ps.regen > 0 then c.regen = c.regen + 1
        elseif pm.powered then c.running = c.running + 1 end
      end
    end
  end
  return counts
end

-- The vacuum: per arm, the mean pressure of each gas along the beam and the pumps;
-- the test-mass chambers; and the pressure profile along the whole envelope.
local function add_vacuum(player, frame, line, v, ev)
  if not ev.vacuum then return end
  line(frame, {"gw.vacuum-title"}, "default-bold")
  for _, arm in ipairs(ev.arms or {}) do
    local a = arm.vac
    if a then
      line(frame, {"gw.arm-line", DIR_NAMES[arm.dir], arm.length, fmt_p(Vac.sum(a.column)),
                   fmt_p(a.column.h2), fmt_p(a.column.h2o), fmt_p(a.column.n2)})
      for _, name in ipairs(Vac.PUMP_ORDER) do
        local c = pump_summary(ev, arm.dir)[name]
        if c then
          line(frame, {"gw.pump-line", c.n, {"entity-name." .. name}, c.running, c.regen})
        end
      end
    end
  end
  local ch = ev.vacuum.chamber
  line(frame, {"gw.chamber-line", fmt_p(Vac.sum(ch)), fmt_p(ch.h2), fmt_p(ch.h2o), fmt_p(ch.n2)})
  -- A prototype's pumps, over all its chambers.
  local bench = {}
  for _, pm in pairs(ev.vacuum.pumps) do
    if pm.e.valid and Vac.PUMPS[pm.e.name].bench then
      local c = bench[pm.e.name] or {n = 0, running = 0}
      bench[pm.e.name] = c
      c.n = c.n + 1
      if pump_status(pm) == "pumping" then c.running = c.running + 1 end
    end
  end
  for _, name in ipairs(Vac.BENCH_PUMP_ORDER) do
    local c = bench[name]
    if c then line(frame, {"gw.pump-line", c.n, {"entity-name." .. name}, c.running, 0}) end
  end
  local prof = vacuum_profile(v)
  if prof and #prof.x > 1 then
    Plot.draw_profile(v.unit, prof)
    local surface_index, position = Plot.profile_camera_target(v.unit)
    local cam = frame.add{type = "camera", surface_index = surface_index, position = position,
                          zoom = Plot.CAMERA_ZOOM * player.display_scale}
    cam.style.width = Plot.CAMERA_WIDTH
    cam.style.height = Plot.CAMERA_HEIGHT
    local legend = frame.add{type = "table", column_count = 4}
    for _, k in ipairs({"h2", "h2o", "n2", "total"}) do
      line(legend, {"gw.gas-" .. k}, nil, Plot.GAS_COLOURS[k])
    end
  end
end

local function build_panel(player, frame, v)
  frame.clear()
  local ev = v.last
  if not ev then
    frame.add{type = "label", caption = {"gw.status-waiting"}}
    return
  end
  local function line(parent, caption, font, color)
    local l = parent.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = Plot.CAMERA_WIDTH
    if font then l.style.font = font end
    if color then l.style.font_color = color end
    return l
  end

  if #ev.problems == 0 then
    line(frame, {"gw.status-locked"}, "default-bold")
  else
    line(frame, {"gw.status-unlocked"}, "default-bold")
    for _, pr in pairs(ev.problems) do
      line(frame, {"", "[color=1,0.4,0.3]- [/color]", pr})
    end
  end

  if ev.curve then
    local surface_index, position = Plot.camera_target(v.unit)
    -- The camera's size is in GUI pixels, which the display scale enlarges, but its
    -- zoom is in screen pixels. Scale the zoom too, or a high-DPI screen shows twice
    -- the area and the plot shrinks into the middle.
    local cam = frame.add{type = "camera", surface_index = surface_index, position = position,
                          zoom = Plot.CAMERA_ZOOM * player.display_scale}
    cam.style.width = Plot.CAMERA_WIDTH
    cam.style.height = Plot.CAMERA_HEIGHT

    local legend = frame.add{type = "table", column_count = 3}
    for _, k in ipairs(N.TERMS) do
      if not (ev.hidden and ev.hidden[k]) then line(legend, {"gw.term-" .. k}, nil, N.COLORS[k]) end
    end
    line(frame, {"gw.term-total"}, nil, N.COLORS.total)
    if ev.hidden then line(frame, {"gw.hidden-terms"}) end

    frame.add{type = "line"}
    line(frame, {"gw.range-line", fmt_range(ev.range)}, "default-bold")
    line(frame, {"gw.limit-line", {ev.hidden and ev.hidden[ev.limit] and "gw.term-hidden" or "gw.term-" .. ev.limit}, string.format("%.0f", ev.limit_freq)})
    if #ev.problems == 0 then
      if ev.rate > 0 then
        line(frame, {"gw.rate-line", string.format("%.1f", ev.rate * 60)})
      else
        line(frame, {"gw.basic-line", string.format("%.1f", (ev.basic_rate or 0) * (1 + (v.network and v.network.bonus or 0)) * 60),
                     tostring(Strain.DETECTION_RANGE)})
      end
    end
    local o = ev.curve.optics
    line(frame, {"gw.optics-line", string.format("%.3g", o.arm_power), string.format("%.3g", o.gain),
                 ev.stages, ev.p.max_stages})
    if o.pi_unstable then line(frame, {"gw.pi-warning"}, nil, {1, 0.6, 0.3}) end
    if ev.p.pulsar then
      local pct = v.crab_detected and 100 or math.min(100, 100 * v.cw_integration / CRAB_THRESHOLD)
      line(frame, {"gw.pulsar-line", string.format("%.0f", pct)})
    end
    add_pem(frame, line, v, ev)
  end
  add_network(frame, line, v)

  frame.add{type = "line"}
  add_vacuum(player, frame, line, v, ev)
  local index = v.entity.force.index
  line(frame, {"gw.total-line", storage.detections_by_force[index] or 0,
               storage.coincidences_by_force and storage.coincidences_by_force[index] or 0, v.detections or 0})
end

local function open_panel(player, entity)
  local rel = player.gui.relative
  if rel[PANEL] then rel[PANEL].destroy() end
  local frame = rel.add{
    type = "frame",
    name = PANEL,
    direction = "vertical",
    caption = {"gw.panel-title"},
    anchor = {
      gui = defines.relative_gui_type.container_gui,
      position = defines.relative_gui_position.right,
      name = entity.name,
    },
  }
  local v = storage.vertices[entity.unit_number]
  if v then
    if v.last and v.last.curve then Plot.draw(v.unit, v.last.curve, v.last.hidden) end
    build_panel(player, frame, v)
  end
end

------------------------------------------------------------------------------
-- GUI: the vacuum panel, opened by clicking a pump chamber or a beam tube
------------------------------------------------------------------------------

local VACUUM_PANEL = "gw_vacuum_panel"

-- Everything the vacuum panel shows for a pump chamber or beam tube, as plain data
-- (the tests read it through the vacuum_info remote).
local function vacuum_info(entity)
  local unit = entity.unit_number
  local info = {name = entity.name, is_pump = Vac.PUMPS[entity.name] ~= nil, sealed = false}
  local v, where
  for _, cand in pairs(storage.vertices) do
    local w = cand.vac and cand.vac.cell_of and cand.vac.cell_of[unit]
    if w and cand.last and cand.last.vacuum then v, where = cand, w break end
  end
  if not v then return info end
  local ev, cells = v.last, v.vac.cells
  local i0, i1 = where[1], where[2]
  local here = {h2 = 0, h2o = 0, n2 = 0}
  local k0, k1, age = math.huge, 0, 0
  for i = i0, i1 do
    local c = cells[i]
    for _, g in ipairs(Vac.SPECIES) do here[g] = here[g] + c.state[g] / (i1 - i0 + 1) end
    k0, k1 = math.min(k0, c.k0), math.max(k1, c.k1)
    age = math.max(age, c.state.age or 0)
  end
  local dir = cells[i0].dir
  if not dir then            -- a pump beside the main chamber: show it with the first arm
    for _, c in ipairs(cells) do dir = dir or c.dir end
  end
  local arm = ev.vacuum.arms[dir]
  if not arm then return info end
  info.sealed = true
  info.vertex = v.unit
  info.dir = dir
  info.here = here
  info.total = Vac.total(here)
  info.limit = Vac.LOCK_COLUMN
  info.arm_column = arm.column
  info.arm_length = arm.length
  info.k0, info.k1 = k0, k1
  local class = class_of(v)
  info.chamber = cells[i0].kind == "chamber" and (cells[i0].dir and "end" or "main") or nil
  info.unit = class.unit
  info.distance = (info.chamber == "main" and 0 or (k0 + k1) / 2 + class.reach - 1) * class.metres_per_tile
    / (class.unit == "km" and 1000 or 1)
  info.sealed_with_rubber = class.permeation_per_tile ~= nil
  -- On the profile, the first arm in the chain is drawn to the left of the vertex.
  for _, c in ipairs(cells) do
    if c.dir then
      info.profile_x = c.dir == dir and -info.distance or info.distance
      break
    end
  end
  info.age_h = age
  info.baked = (ev.p and ev.p.uhv and age >= Vac.BAKE_HOURS) or false
  -- The nearest other pump chambers either side, in tiles of tube between.
  for _, c in ipairs(cells) do
    if c.pump and c.pump ~= unit and c.dir == dir then
      if c.k1 < k0 then
        local gap = k0 - c.k1 - 1
        if not info.pump_in or gap < info.pump_in then info.pump_in = gap end
      elseif c.k0 > k1 then
        local gap = c.k0 - k1 - 1
        if not info.pump_out or gap < info.pump_out then info.pump_out = gap end
      end
    end
  end
  if info.is_pump then
    local pm = ev.vacuum.pumps[unit]
    if pm then
      local def = Vac.PUMPS[entity.name]
      info.status = pump_status(pm)
      info.start = def.start
      info.speed = pm.sp or {h2 = 0, h2o = 0, n2 = 0}
      info.regen_h = pm.ps.regen or 0
      if def.cap then
        info.load = {surf = def.cap.surf and pm.ps.surf / def.cap.surf,
                     h2 = def.cap.h2 and pm.ps.h2 / def.cap.h2}
      end
      info.kw = (entity.power_usage or 0) * 60 / 1000
      info.passive = def.passive or false
    end
  end
  return info
end

local function fmt_pct(x) return string.format("%.0f", 100 * math.min(1, math.max(0, x))) end

local function build_vacuum_panel(player, content, entity)
  content.clear()
  local function line(parent, caption, font, color)
    local l = parent.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = Plot.CAMERA_WIDTH
    if font then l.style.font = font end
    if color then l.style.font_color = color end
    return l
  end
  local info = vacuum_info(entity)
  if not info.sealed then
    line(content, {"gw.vp-not-sealed"}, "default-bold", {1, 0.45, 0.35})
    Plot.clear_profile_mark(player)
    return
  end
  local good, warn, bad = {0.45, 1, 0.45}, {1, 0.8, 0.3}, {1, 0.45, 0.35}

  -- State.
  if info.is_pump and info.status then
    local caption, colour
    if info.status == "pumping" then caption, colour = {"gw.pump-running"}, good
    elseif info.status == "waiting" then caption, colour = {"gw.pump-waiting", fmt_p(info.start)}, warn
    elseif info.status == "regenerating" then
      caption, colour = {"gw.pump-regenerating", string.format("%.1f", info.regen_h)}, warn
    else caption, colour = {"gw.pump-no-power"}, bad end
    line(content, caption, "default-bold", colour)
  end
  if info.total <= info.limit then
    line(content, {"gw.vp-below-limit", fmt_p(info.total)}, info.is_pump and nil or "default-bold", good)
  else
    line(content, {"gw.vp-above-limit", fmt_p(info.total), fmt_p(info.limit)}, info.is_pump and nil or "default-bold", bad)
  end
  if info.chamber then
    line(content, {"gw.vp-at-" .. info.chamber, DIR_NAMES[info.dir]})
  end
  local tiles = info.k0 == info.k1 and {"gw.vp-tile", info.k0} or {"gw.vp-tiles", info.k0, info.k1}
  if not info.chamber then line(content, {"gw.vp-where", DIR_NAMES[info.dir], tiles, info.arm_length, string.format("%.3g", info.distance), info.unit}) end

  -- Pressures here and along the arm, and the pump's speed, by gas.
  content.add{type = "line"}
  local cols = info.is_pump and 4 or 3
  local t = content.add{type = "table", column_count = cols}
  t.style.horizontal_spacing = 24
  local heads = {{"gw.vp-head-gas"}, {"gw.vp-head-here"}, {"gw.vp-head-arm"}}
  if info.is_pump then heads[4] = {"gw.vp-head-speed"} end
  for _, h in ipairs(heads) do line(t, h, "default-bold") end
  for _, g in ipairs({"h2", "h2o", "n2", "total"}) do
    line(t, {"gw.vp-gas-" .. g}, nil, Plot.GAS_COLOURS[g])
    if g == "total" then
      line(t, fmt_p(info.total))
      line(t, fmt_p(Vac.sum(info.arm_column)))
      if info.is_pump then line(t, "") end
    else
      line(t, fmt_p(info.here[g]))
      line(t, fmt_p(info.arm_column[g]))
      if info.is_pump then line(t, string.format("%.0f", info.speed and info.speed[g] or 0)) end
    end
  end

  -- The pump's load and power, the walls, and the neighbouring pumps.
  content.add{type = "line"}
  if info.is_pump then
    if info.load then
      local parts = {""}
      if info.load.surf then parts[#parts + 1] = {"gw.vp-load-surf", fmt_pct(info.load.surf)} end
      if info.load.h2 then parts[#parts + 1] = {"gw.vp-load-h2", fmt_pct(info.load.h2)} end
      line(content, {"gw.vp-load", parts})
    end
    line(content, {info.passive and "gw.vp-power-passive" or "gw.vp-power", string.format("%.0f", info.kw or 0)})
  end
  line(content, {"gw.vp-walls", string.format("%.0f", info.age_h),
                 info.baked and {"gw.vp-baked"} or info.sealed_with_rubber and {"gw.vp-rubber"} or {"gw.vp-unbaked"}})
  local function gap(n) return n and {"gw.vp-gap", n} or {"gw.vp-gap-none"} end
  if not info.sealed_with_rubber then line(content, {"gw.vp-neighbours", gap(info.pump_in), gap(info.pump_out)}) end

  -- Where it sits on the pressure profile.
  local v = storage.vertices[info.vertex]
  local prof = v and vacuum_profile(v)
  if prof and #prof.x > 1 then
    Plot.draw_profile(v.unit, prof)
    Plot.draw_profile_mark(v.unit, player, info.profile_x)
    local surface_index, position = Plot.profile_camera_target(v.unit)
    local cam = content.add{type = "camera", surface_index = surface_index, position = position,
                            zoom = Plot.CAMERA_ZOOM * player.display_scale}
    cam.style.width = Plot.CAMERA_WIDTH
    cam.style.height = Plot.CAMERA_HEIGHT
    local legend = content.add{type = "table", column_count = 5}
    for _, k in ipairs({"h2", "h2o", "n2", "total"}) do line(legend, {"gw.gas-" .. k}, nil, Plot.GAS_COLOURS[k]) end
    line(legend, {"gw.vp-mark"}, nil, Plot.MARK_COLOUR)
  end
end

local function close_vacuum_panel(player)
  local frame = player.gui.screen[VACUUM_PANEL]
  if frame then frame.destroy() end
  Plot.clear_profile_mark(player)
  if storage.vacuum_panels then storage.vacuum_panels[player.index] = nil end
end

local function open_vacuum_panel(player, entity)
  local screen = player.gui.screen
  local frame = screen[VACUUM_PANEL]
  local location = frame and frame.location
  if frame then frame.destroy() end
  frame = screen.add{type = "frame", name = VACUUM_PANEL, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = entity.localised_name, style = "frame_title", ignored_by_interaction = true}
  local filler = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  filler.style.horizontally_stretchable = true
  filler.style.height = 24
  bar.add{type = "sprite-button", name = VACUUM_PANEL .. "_close", style = "close_button",
          sprite = "utility/close", tooltip = {"gui.close-instruction"}}
  local content = frame.add{type = "frame", name = "content", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  if location then frame.location = location else frame.auto_center = true end
  storage.vacuum_panels = storage.vacuum_panels or {}
  storage.vacuum_panels[player.index] = entity
  build_vacuum_panel(player, content, entity)
  player.opened = frame
end

local function refresh_vacuum_panels()
  for index, entity in pairs(storage.vacuum_panels or {}) do
    local player = game.get_player(index)
    local frame = player and player.gui.screen[VACUUM_PANEL]
    if not (player and frame) then
      if storage.vacuum_panels then storage.vacuum_panels[index] = nil end
    elseif not entity.valid then
      close_vacuum_panel(player)
    else
      build_vacuum_panel(player, frame.content, entity)
    end
  end
end

local function vacuum_panel_target(entity)
  return entity and entity.valid and (Detectors.by_tube[entity.name] ~= nil or Vac.PUMPS[entity.name] ~= nil)
end

local function refresh_panels()
  local drawn = {}
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.relative[PANEL]
    local opened = player.opened
    if frame and opened and opened.object_name == "LuaEntity" and is_vertex(opened) then
      local v = storage.vertices[opened.unit_number]
      if v then
        if not drawn[v.unit] and v.last and v.last.curve then
          Plot.draw(v.unit, v.last.curve, v.last.hidden)
          drawn[v.unit] = true
        end
        build_panel(player, frame, v)
      end
    end
  end
end

------------------------------------------------------------------------------
-- Main loop
------------------------------------------------------------------------------

-- The detectors that hold lock, by force index, each with its network worked out.
local function link_detectors()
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

local function update()
  local best_range, best_lock = {}, {}
  for id, v in pairs(storage.vertices) do
    if not v.entity.valid then
      clear_lamps(v)
      Plot.clear(id)
      Env.remove_vertex(id)
      storage.vertices[id] = nil
    else
      local ev = evaluate(v)
      v.last = ev
      local force = v.entity.force
      local was_locked = v.locked
      v.locked = #ev.problems == 0
      local loss = ev.env_info and ev.env_info.lock_loss
      if v.locked and loss then
        -- Ground motion beyond what the servos can follow, as an earthquake does at LIGO.
        v.locked = false
        v.relock_until = game.tick + RELOCK_TICKS
        local where, tag = loss.where, ""
        if where and where.object_name then          -- an entity: a rocket silo
          if where.valid then tag = gps(where) end
        elseif where then                            -- a position: a blast
          tag = string.format("[gps=%d,%d,%s]", where.x, where.y, v.entity.surface.name)
        end
        force.print({"gw.env-lock-loss-" .. loss.reason, string.format("%.2g", loss.ppv * 1000), tag})
      end
      if v.locked then
        if not was_locked then force.print({"gw.locked", gps(v.entity)}) end
        if ev.curve.optics.pi_unstable and math.random() < PI_LOCK_LOSS_RATE * DT then
          v.locked = false
          v.relock_until = game.tick + RELOCK_TICKS
          force.print({"gw.pi-lock-loss", gps(v.entity)})
        end
      end
    end
  end
  -- Every detector's lock is settled: now they observe together, all under one sky.
  local signal, source = Network.signal(math.random(), DT), pick_source()
  local heard = false
  for index, observing in pairs(link_detectors()) do
    for _, v in ipairs(observing) do
      record_basic(v, v.last)
      integrate_pulsar(v, v.last)
      best_range[index] = math.max(best_range[index] or 0, v.last.range)
    end
    heard = detect(game.forces[index], observing, signal, source) or heard
  end
  if heard then storage.detections = storage.detections + 1 end
  for _, v in pairs(storage.vertices) do
    if v.entity.valid and class_of(v) == BENCH then
      v.lock_seconds = v.locked and (v.lock_seconds or 0) + DT or 0
      local index = v.entity.force.index
      best_lock[index] = math.max(best_lock[index] or 0, v.lock_seconds)
    end
    if v.entity.valid and v.last then update_lamps(v, v.last) end
  end
  Env.expire_transients()
  for _, force in pairs(game.forces) do
    check_milestones(force, best_range[force.index], best_lock[force.index])
  end
  refresh_panels()
  refresh_vacuum_panels()
end

------------------------------------------------------------------------------
-- Demo builder: a complete, powered kilometre interferometer beside the player.
------------------------------------------------------------------------------

local function build_demo(surface, origin, force, arm_tubes)
  arm_tubes = arm_tubes or KM.default_arm
  local REACH = KM.reach
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local O = {x = cx + 0.5, y = cy + 0.5}
  local span = arm_tubes + 6

  -- The site: a block round the vertex and a strip along each arm.
  local areas = {
    {{cx - 8, cy - 7}, {cx + 8, cy + 8}},
    {{cx + 2, cy - 3}, {cx + span + 3, cy + 4}},
    {{cx - 3, cy + 2}, {cx + 4, cy + span + 3}},
  }
  -- Generate every chunk the site touches first. Otherwise a chunk that generates
  -- later lays its own tiles and trees over the paving.
  for _, area in pairs(areas) do
    for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
      for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
        if not surface.is_chunk_generated({x, y}) then
          surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
        end
      end
    end
  end
  surface.force_generate_chunk_requests()
  -- Refuse to bulldoze anything the player built; clear trees and rocks.
  for _, area in pairs(areas) do
    for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
      if e.type ~= "character" then return nil, e end
    end
  end
  for _, area in pairs(areas) do
    for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
      e.destroy()
    end
    local tiles = {}
    for x = area[1][1], area[2][1] do
      for y = area[1][2], area[2][2] do
        tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}}
      end
    end
    surface.set_tiles(tiles)
  end

  local function make(name, x, y, direction)
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true,
                                 direction = direction}
  end

  local vertex = make(KM.vertex, O.x, O.y)
  -- Each arm: beam tube, with a turbo pumping station in line every 10 tiles.
  local function lay_arm(dx, dy, direction)
    local i = 1
    while i <= arm_tubes do
      local x, y = O.x + (REACH - 1 + i) * dx, O.y + (REACH - 1 + i) * dy
      if i % 10 == 6 and i < arm_tubes then
        make("gw-pump-turbo", x + dx / 2, y + dy / 2, direction)
        i = i + 2
      else
        make(KM.tube, x, y)
        i = i + 1
      end
    end
  end
  lay_arm(1, 0, defines.direction.east)
  lay_arm(0, 1, defines.direction.north)
  local east = make(KM.end_station, O.x + arm_tubes + 2 * REACH - 1, O.y)
  local south = make(KM.end_station, O.x, O.y + arm_tubes + 2 * REACH - 1)

  -- Touching the west side of the vertex chamber, firing down the east arm.
  make(KM.laser, cx - REACH, cy)
  -- South-west of the vertex: the chamber's gantry would hide it to the north.
  make(KM.recorder, O.x - REACH, O.y + REACH)

  -- Power: an infinite source and two chains of substations.
  make("electric-energy-interface", cx - 7, cy + 4)
  local hub = make("substation", cx - 5, cy + 4)
  local function chain(points)
    local prev = hub
    for _, pt in ipairs(points) do
      local s = make("substation", pt[1], pt[2])
      local a = prev.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      local b = s.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      a.connect_to(b, false)
      prev = s
    end
  end
  local east_subs, south_subs = {}, {}
  for i = 5, arm_tubes + 2, 14 do
    table.insert(east_subs, {cx + i, cy + 3})
    table.insert(south_subs, {cx + 3, cy + i})
  end
  chain(east_subs)
  chain(south_subs)

  -- Fill the chambers, with enough isolation stacks for every research level.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 4}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  for _, es in pairs({east, south}) do
    es.insert{name = "gw-seismic-isolation-stack", count = 4}
    es.insert{name = "gw-test-mass", count = 1}
  end
  register_vertex(vertex)
  -- Built conditioned: the arms have been under vacuum for a year.
  storage.vertices[vertex.unit_number].conditioned_hours = DEMO_AGE_HOURS
  return vertex
end

------------------------------------------------------------------------------
-- Demo builder for the prototype: a turbo pump at each chamber, the laser touching
-- the west side of the main chamber, in line with the east arm, the main chamber's pump
-- to the north, and the data box in the corner between them. from_air: let it pump down from air, as a
-- player's own does, instead of starting under vacuum.
------------------------------------------------------------------------------

local function build_prototype_demo(surface, origin, force, arm_tubes, from_air)
  local n = arm_tubes or BENCH.default_arm
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local x0, y0 = cx + 0.5, cy + 0.5
  local area = {{cx - 6, cy - 6}, {cx + n + 5, cy + n + 5}}
  surface.request_to_generate_chunks({cx + n / 2, cy + n / 2}, math.ceil((n + 12) / 64) + 1)
  surface.force_generate_chunk_requests()
  -- Two strips and a corner, as for the kilometre demo, not the whole square.
  local strips = {{area[1], {cx + n + 5, cy + 6}}, {area[1], {cx + 6, cy + n + 5}}}
  for _, a in pairs(strips) do
    for _, e in pairs(surface.find_entities_filtered{area = a, force = force}) do
      if e.type ~= "character" then return nil, e end
    end
  end
  for _, a in pairs(strips) do
    for _, e in pairs(surface.find_entities_filtered{area = a, type = {"tree", "simple-entity", "cliff", "fish"}}) do
      e.destroy()
    end
    local tiles = {}
    for x = a[1][1], a[2][1] do
      for y = a[1][2], a[2][2] do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end
    end
    surface.set_tiles(tiles)
  end
  local function make(name, x, y)
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true}
  end
  local vertex = make(BENCH.vertex, x0, y0)
  for i = 1, n do
    make(BENCH.tube, x0 + i, y0)
    make(BENCH.tube, x0, y0 + i)
  end
  local ends = {make(BENCH.end_station, x0 + n + 1, y0), make(BENCH.end_station, x0, y0 + n + 1)}
  local turbo = BENCH.chamber_pumps[1]
  make(turbo, x0, y0 - 1)
  make(turbo, x0 + n + 2, y0)
  make(turbo, x0, y0 + n + 2)
  make(BENCH.laser, x0 - 1, y0)
  make(BENCH.recorder, x0 - 1, y0 - 1)
  make("electric-energy-interface", cx - 4, cy + 4)
  local function connect(a, b)
    a.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      .connect_to(b.get_wire_connector(defines.wire_connector_id.pole_copper, true), false)
  end
  local hub = make("substation", cx + 3, cy + 3)
  local east, south = hub, hub
  for i = 17, n + 14, 14 do
    local a, b = make("substation", cx + i, cy + 3), make("substation", cx + 3, cy + i)
    connect(east, a)
    connect(south, b)
    east, south = a, b
  end
  -- Two stacks a chamber: with the pendulum, every stage a prototype can use.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 2}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  for _, e in pairs(ends) do
    e.insert{name = "gw-seismic-isolation-stack", count = 2}
    e.insert{name = "gw-test-mass", count = 1}
  end
  register_vertex(vertex)
  if not from_air then storage.vertices[vertex.unit_number].conditioned_hours = DEMO_AGE_HOURS end
  return vertex
end

------------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------------

-- Beam tubes may only run in straight lines. A tube (or tube ghost) is refused if
-- it would join tubes on both axes, or turn a neighbouring tube into a corner or T.
-- The detector's arm walk is straight anyway, so this only stops players building
-- arms that look connected but can never work.
local AXES = {{{x = 1, y = 0}, {x = -1, y = 0}}, {{x = 0, y = 1}, {x = 0, y = -1}}}

local function tube_at(surface, p, name)
  return surface.find_entity(name, p)
    or surface.find_entities_filtered{position = p, ghost_name = name, limit = 1}[1]
end

-- Which axes (1 = east-west, 2 = north-south) have a tube `name` beside position p.
local function tube_axes(surface, p, name)
  local axes = {}
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      if tube_at(surface, {x = p.x + d.x, y = p.y + d.y}, name) then axes[a] = true end
    end
  end
  return axes
end

-- The beam tube a built entity is, or is a ghost of, if any.
local function tube_name(entity)
  local name = entity.type == "entity-ghost" and entity.ghost_name or entity.name
  return Detectors.by_tube[name] and name
end

local function makes_kink(entity, name)
  local surface, p = entity.surface, entity.position
  local axes = tube_axes(surface, p, name)
  if axes[1] and axes[2] then return true end
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      local q = {x = p.x + d.x, y = p.y + d.y}
      if tube_at(surface, q, name) and tube_axes(surface, q, name)[3 - a] then return true end
    end
  end
  return false
end

-- Undo a kinked tube: give the item back to whoever placed it, or spill it.
local function refuse_tube(event, entity, name)
  local surface, position, force = entity.surface, entity.position, entity.force
  local ghost = entity.type == "entity-ghost"
  local stack = {name = name, count = 1, quality = entity.quality.name}
  local player = event.player_index and game.get_player(event.player_index)
  entity.destroy()
  if player then
    player.create_local_flying_text{text = {"gw.tube-kink"}, create_at_cursor = true}
    player.play_sound{path = "utility/cannot_build"}
  elseif not ghost then
    force.print({"gw.tube-kink-robot", string.format("[gps=%d,%d,%s]", position.x, position.y, surface.name)})
  end
  if ghost then return end
  local inserted = 0
  if player then
    inserted = player.insert(stack)
  elseif event.robot and event.robot.valid then
    local cargo = event.robot.get_inventory(defines.inventory.robot_cargo)
    inserted = cargo and cargo.insert(stack) or 0
  end
  if inserted == 0 then
    surface.spill_item_stack{position = position, stack = stack, force = force, allow_belts = false}
  end
end

local function on_built(event)
  local e = event.entity
  if not (e and e.valid) then return end
  local tube = tube_name(e)
  if tube then
    if makes_kink(e, tube) then refuse_tube(event, e, tube) end
    return
  end
  register_vertex(e)
  Env.register(e)
end

local build_filter = {}
for _, name in ipairs(VERTEX_NAMES) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
for _, t in ipairs(Env.TYPES) do build_filter[#build_filter + 1] = {filter = "type", type = t} end
for _, order in ipairs({Vac.PUMP_ORDER, Vac.BENCH_PUMP_ORDER}) do
  for _, name in ipairs(order) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
end
-- Built events also see beam tubes and their ghosts, to refuse kinks.
local built_filter = {}
for _, name in ipairs(TUBE_NAMES) do
  built_filter[#built_filter + 1] = {filter = "name", name = name}
  built_filter[#built_filter + 1] = {filter = "ghost_name", name = name}
end
for _, f in ipairs(build_filter) do built_filter[#built_filter + 1] = f end

local function on_removed(event)
  local e = event.entity
  if e and e.valid and e.unit_number then
    Env.unregister(e.unit_number)
    if storage.pumps then storage.pumps[e.unit_number] = nil end
  end
end

script.on_event(defines.events.on_player_mined_entity, on_removed, build_filter)
script.on_event(defines.events.on_robot_mined_entity, on_removed, build_filter)
script.on_event(defines.events.script_raised_destroy, on_removed, build_filter)
script.on_event(defines.events.on_entity_died, function(event)
  local e = event.entity
  if not (e and e.valid) then return end
  if e.type == "unit-spawner" then
    Env.add_blast(e.surface.index, e.position, NEST_DEATH_KG, "nest-death")
  end
  on_removed(event)
end, build_filter)
script.on_event(defines.events.on_biter_base_built, function(event) Env.register(event.entity) end)
script.on_event(defines.events.on_entity_spawned, function(event)
  local s = event.spawner
  if s and s.valid then Env.add_blast(s.surface.index, s.position, SPAWN_KG, "nest-birth") end
end)
script.on_event(defines.events.on_script_trigger_effect, Env.on_trigger)
script.on_event(defines.events.on_tick, function(event)
  Env.on_tick(event)
  Factory.on_tick()
end)

-- Show a force the tree beyond the prototypes once it has researched the gate. Whether a
-- technology is enabled is saved with the game, so this also runs when the mod changes.
local function sync_reveal(force)
  local techs = force.technologies
  local open = techs[T.GATE].researched
  for _, list in ipairs({T.techs, T.milestones}) do
    for _, t in ipairs(list) do
      if T.is_gated(t) then techs[t.name].enabled = open or techs[t.name].researched end
    end
  end
end

local function sync_all_reveals()
  for _, force in pairs(game.forces) do sync_reveal(force) end
end

local function on_gate_changed(event)
  if event.research.name == T.GATE then sync_reveal(event.research.force) end
end
script.on_event(defines.events.on_research_finished, on_gate_changed)
script.on_event(defines.events.on_research_reversed, on_gate_changed)
script.on_event(defines.events.on_force_reset, function(event) sync_reveal(event.force) end)
script.on_event(defines.events.on_forces_merged, function(event) sync_reveal(event.destination) end)

script.on_init(function()
  init_storage()
  sync_all_reveals()
  scan_all_vertices()
  Env.scan_all()
end)

script.on_configuration_changed(function()
  init_storage()
  sync_all_reveals()
  -- Vertices saved by 0.1.0 before the noise curve lack these fields.
  for id, v in pairs(storage.vertices) do
    v.unit = v.unit or id
    v.relock_until = v.relock_until or 0
    -- 0.2.0 replaced each arm's single pressure with the vacuum model's cells. The
    -- old pumps beside the arms are gone (migrations/gwifo_0.2.0.json): the arms
    -- start again from air.
    v.arms = nil
  end
  scan_all_vertices()
  Env.scan_all()
end)

script.on_event(defines.events.on_built_entity, on_built, built_filter)
script.on_event(defines.events.on_robot_built_entity, on_built, built_filter)
script.on_event(defines.events.script_raised_built, on_built, built_filter)
script.on_event(defines.events.script_raised_revive, on_built, built_filter)

script.on_nth_tick(UPDATE_TICKS, update)

script.on_event(defines.events.on_gui_opened, function(event)
  local e = event.entity
  if is_vertex(e) then
    register_vertex(e)
    open_panel(game.get_player(event.player_index), e)
  elseif vacuum_panel_target(e) then
    -- A beam tube is a pipe, whose own GUI shows nothing useful: show the vacuum instead.
    open_vacuum_panel(game.get_player(event.player_index), e)
  end
end)

-- Pump chambers open no GUI of their own, so clicking one is caught here
-- (prototypes/inputs.lua).
script.on_event("gw-open-vacuum-panel", function(event)
  local player = game.get_player(event.player_index)
  if not player or player.cursor_stack and player.cursor_stack.valid_for_read or player.cursor_ghost then return end
  local e = player.selected
  if vacuum_panel_target(e) and player.can_reach_entity(e) then open_vacuum_panel(player, e) end
end)

script.on_event(defines.events.on_gui_click, function(event)
  if event.element.valid and event.element.name == VACUUM_PANEL .. "_close" then
    close_vacuum_panel(game.get_player(event.player_index))
  end
end)

script.on_event(defines.events.on_gui_closed, function(event)
  if event.element and event.element.valid and event.element.name == VACUUM_PANEL then
    close_vacuum_panel(game.get_player(event.player_index))
    return
  end
  local e = event.entity
  if is_vertex(e) then
    local frame = game.get_player(event.player_index).gui.relative[PANEL]
    if frame then frame.destroy() end
  end
end)

-- An arm length from a command, within what a class allows.
local function clamp_arm(class, n)
  return math.floor(math.max(class.min_arm, math.min(class.max_arm, n)))
end

commands.add_command("gw-demo", {"gw.command-demo"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.default_arm
  n = clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_demo(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-demo-prototype", {"gw.command-demo-prototype"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  -- A demo longer than 100 m could not lock; the limit only keeps the site small.
  local n = math.min(200, clamp_arm(BENCH, tonumber(cmd.parameter) or BENCH.default_arm))
  local pos = {x = player.position.x + 8, y = player.position.y + 8}
  local vertex, blocker = build_prototype_demo(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-prototype-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-fast", {"gw.command-fast"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not (player and player.character) then return end
  local bonus = math.max(0, math.min(50, tonumber(cmd.parameter) or 4))
  player.character_running_speed_modifier = bonus
  player.print({"gw.fast-set", string.format("%g", bonus + 1)})
end)

-- Research every gw technology for a force. Milestones are left alone: they
-- complete themselves when a locked detector reaches their range.
local function research_all(force)
  for _, t in ipairs(T.techs) do force.technologies[t.name].researched = true end
end

-- A demo detector with every technology researched and a running factory inside its L.
local function build_factory_demo(surface, origin, force, arm_tubes)
  local vertex, blocker = build_demo(surface, origin, force, arm_tubes)
  if not vertex then return nil, blocker end
  local ok
  ok, blocker = Factory.build(surface, force, vertex.position, arm_tubes)
  if not ok then return nil, blocker end
  research_all(force)
  return vertex
end

commands.add_command("gw-demo-factory", {"gw.command-demo-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or 200
  n = clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_factory_demo(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  player.print({"gw.demo-factory-built", n, gps(vertex)})
end)

commands.add_command("gw-factory", {"gw.command-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local arg = (cmd.parameter or ""):lower()
  local running
  if arg == "on" then running = true
  elseif arg == "off" then running = false
  else running = not (storage.demo_factory and storage.demo_factory.running) end
  local n = Factory.set_running(running)
  player.print({running and "gw.factory-on" or "gw.factory-off", n})
end)

commands.add_command("gw-demo-max", {"gw.command-demo-max"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.max_arm
  n = clamp_arm(KM, n)
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_demo(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  research_all(player.force)
  player.print({"gw.demo-max-built", n, gps(vertex)})
end)

-- Everything needed to build one interferometer by hand with arms of `arm_tubes`,
-- including power: an infinite power source (a cheat item) and enough poles.
local function kit_contents(arm_tubes)
  local pumps = 2 * math.ceil(arm_tubes / 10)
  return {
    {KM.vertex, 1}, {KM.end_station, 2},
    {KM.tube, 2 * arm_tubes + 4}, {"gw-pump-turbo", pumps},
    {KM.laser, 1}, {KM.recorder, 1},
    {"gw-seismic-isolation-stack", 12}, {"gw-beam-splitter", 1},
    {"gw-test-mass", 2}, {"gw-photodetector", 1},
    {"electric-energy-interface", 1},
    {"substation", 2 * math.ceil((arm_tubes + 3) / 14) + 2},
    {"medium-electric-pole", 20},
    {"copper-cable", 100},
  }
end

commands.add_command("gw-kit", {"gw.command-kit"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or KM.default_arm
  n = clamp_arm(KM, n)
  local spilled = false
  for _, entry in ipairs(kit_contents(n)) do
    local name, count = entry[1], entry[2]
    local got = player.insert{name = name, count = count}
    if got < count then
      player.surface.spill_item_stack{position = player.position, stack = {name = name, count = count - got},
                                      enable_looted = true, force = player.force}
      spilled = true
    end
  end
  player.print({"gw.kit-given", n})
  if spilled then player.print({"gw.kit-spilled"}) end
end)

commands.add_command("gw-gallery", {"gw.command-gallery"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local arg = cmd.parameter and cmd.parameter:lower() or ""
  if arg == "clear" then
    player.print({"gw.gallery-cleared", Gallery.clear()})
  elseif arg == "night" or arg == "day" then
    Gallery.set_night(player.surface, arg == "night")
    player.print({"gw.gallery-" .. arg})
  else
    local origin = {x = player.position.x + 8, y = player.position.y - 4}
    local g, blocker = Gallery.build(player.surface, origin, player.force)
    if g then
      player.print({"gw.gallery-built", gps_pos(player.surface, origin)})
    else
      player.print({"gw.demo-blocked", gps(blocker)})
    end
  end
end)

commands.add_command("gw-env", {"gw.command-env"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local st = Env.stats()
  player.print({"gw.env-stats", st.sources, st.active, st.groups, st.transients})
end)

-- The largest value of a curve term, for tests.
local function term_max(curve, k)
  local m = 0
  for _, h in ipairs(curve.terms[k]) do m = math.max(m, h) end
  return m
end

remote.add_interface("gwifo", {
  -- Build the art gallery with its corner at (x, y); returns how many entities and
  -- render objects it made, and which placements failed.
  gallery_build = function(surface_index, x, y)
    local g, blocker = Gallery.build(game.surfaces[surface_index], {x = x, y = y}, game.forces.player)
    if not g then return {blocked = blocker.name} end
    return {entities = #g.entities, renders = #g.renders, failed = g.failed}
  end,
  gallery_clear = function() return Gallery.clear() end,
  kit_contents = function(arm_tubes) return kit_contents(arm_tubes) end,
  research_all = function(force_name) research_all(game.forces[force_name or "player"]) end,
  build_demo = function(surface_index, x, y, arm_tubes)
    local vertex = build_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex.unit_number
  end,
  build_prototype_demo = function(surface_index, x, y, arm_tubes, from_air)
    local vertex = build_prototype_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player,
                                        arm_tubes, from_air)
    return vertex and vertex.unit_number
  end,
  -- Draw a vertex's plot without a player, for tests and screenshots.
  draw_plot = function(unit)
    local v = storage.vertices[unit]
    if not (v and v.last and v.last.curve) then return nil end
    Plot.draw(unit, v.last.curve, v.last.hidden)
    local surface_index, position = Plot.camera_target(unit)
    return {surface_index = surface_index, position = position, zoom = Plot.CAMERA_ZOOM,
            camera_width = Plot.CAMERA_WIDTH, camera_height = Plot.CAMERA_HEIGHT,
            objects = #storage.plot_objects[unit]}
  end,
  status = function()
    local out = {}
    for id, v in pairs(storage.vertices) do
      local ev = v.last
      out[id] = ev and {
        locked = v.locked,
        class = class_of(v).key,
        problems = #ev.problems,
        hidden = ev.hidden,
        lock_seconds = v.lock_seconds,
        pressure = ev.pressure,
        range = ev.range,
        rate = ev.rate,
        basic_rate = ev.basic_rate,
        basic = ev.recorder and ev.recorder.valid and ev.recorder.get_item_count(Strain.BASIC),
        intermediate = ev.recorder and ev.recorder.valid and ev.recorder.get_item_count(Strain.INTERMEDIATE),
        limit = ev.limit,
        stages = ev.stages,
        arm_power = ev.curve and ev.curve.optics.arm_power,
        env_seismic = ev.curve and term_max(ev.curve, "env_seismic"),
        env_newtonian = ev.curve and term_max(ev.curve, "env_newtonian"),
        scatter = ev.curve and term_max(ev.curve, "scatter"),
        v_rms = ev.env and ev.env.v_rms,
        top = ev.env and ev.env.top[1] and ev.env.top[1].label,
        relocking = game.tick < v.relock_until,
        detections = v.detections or 0,
        bonus = v.network and v.network.bonus,
        network_size = v.network and v.network.size,
        partners = v.network and #v.network.partners,
        gas = ev.config and ev.config.gas,
        chamber = ev.vacuum and ev.vacuum.chamber,
        gas_term = ev.curve and term_max(ev.curve, "gas"),
        gas_damping = ev.curve and term_max(ev.curve, "gas_damping"),
      } or {}
    end
    return {vertices = out, detections = storage.detections,
            coincidences = storage.coincidences_by_force or {}, env = Env.stats()}
  end,
  -- The vacuum along a vertex's envelope, for tests: the profile, and each pump
  -- chamber's local total pressure and state.
  vacuum = function(unit)
    local v = storage.vertices[unit]
    if not (v and v.last and v.last.vacuum) then return nil end
    local pumps = {}
    for u, pm in pairs(v.last.vacuum.pumps) do
      local p = 0
      for _, c in ipairs(pm.cells) do p = p + Vac.total(c.state) / #pm.cells end
      pumps[u] = {name = pm.e.valid and pm.e.name, pressure = p, running = pm.ps.running,
                  regen = pm.ps.regen, powered = pm.powered, dir = pm.dir}
    end
    return {profile = vacuum_profile(v), pumps = pumps, arms = v.last.vacuum.arms,
            chamber = v.last.vacuum.chamber, cells = #v.vac.cells}
  end,
  -- What a pump chamber's or beam tube's vacuum panel shows, by its unit number.
  vacuum_info = function(unit)
    local e = game.get_entity_by_unit_number(unit)
    return e and e.valid and vacuum_info(e) or nil
  end,
  -- The status panel's environment rows for a vertex, for tests.
  pem = function(unit)
    local v = storage.vertices[unit]
    return v and v.last and pem_rows(v, v.last)
  end,
  -- The status panel's network rows for a vertex, for tests.
  network = function(unit)
    local v = storage.vertices[unit]
    return v and network_rows(v)
  end,
  -- Set off a blast of `kg` TNT-equivalent, as if an explosion had happened there.
  build_factory_demo = function(surface_index, x, y, arm_tubes)
    local vertex = build_factory_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex and vertex.unit_number
  end,
  factory_running = function(running) return Factory.set_running(running) end,
  factory_status = function() return Factory.status() end,
  blast = function(surface_index, x, y, kg)
    Env.add_blast(surface_index, {x = x, y = y}, kg, "explosion")
  end,
})
