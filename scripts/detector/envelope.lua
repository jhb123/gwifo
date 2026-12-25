--[[
A detector's vacuum envelope: the chain of tiles from one end station through the vertex to
the other, pumped down each update by the vacuum model (scripts/vacuum.lua).
]]

local Vac = require("scripts.vacuum")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item

local M = {}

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
  -- An arm sealed by a closed gate valve has no end station in the envelope.
  local function station(arm)
    add({key = arm.dir * 100000 + 99999, unit = arm.end_station.unit_number, kind = "chamber", dir = arm.dir,
         k = arm.length - REACH + 1, station = arm.end_station})
  end
  if a1 then
    if a1.end_station then station(a1) end
    arm_tiles(a1, true)
  end
  add({key = 0, unit = v.unit, kind = "chamber", k = 0, station = v.entity})
  if a2 then
    arm_tiles(a2, false)
    if a2.end_station then station(a2) end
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
--[[
Gate valves (2.10). A tile that leaves the envelope because a tube in its arm broke is
vented, unless a gate valve stood between it and the break: then the valve closed, and the
section beyond it keeps its gas, frozen, until the arm is whole again. Returns the previous
layout with the kept sections added, for the remap.
]]
local function stash_dropped(v, snap, tiles, sealed)
  v.vac_stash = v.vac_stash or {}
  local stash = v.vac_stash
  if snap then
    local now = {}
    for _, t in ipairs(tiles) do now[t.key] = true end
    local breaks = {}
    for _, arm in ipairs(sealed) do if arm.valved then breaks[arm.dir] = arm.break_k end end
    -- The first valve beyond each break, by arm, in the previous layout.
    local guard = {}
    for key, rec in pairs(snap.by_key) do
      local dir, k = math.floor(key / 100000), key % 100000
      local b = breaks[dir]
      if rec.kind == "valve" and b and k > b and (not guard[dir] or k < guard[dir]) then guard[dir] = k end
    end
    for key, rec in pairs(snap.by_key) do
      if not now[key] then
        local dir, k = math.floor(key / 100000), key % 100000
        if guard[dir] and k > guard[dir] then stash[key] = rec else stash[key] = nil end
      end
    end
  end
  local merged = {}
  for key, rec in pairs(stash) do merged[key] = rec end
  for key, rec in pairs(snap and snap.by_key or {}) do merged[key] = rec end
  for _, t in ipairs(tiles) do stash[t.key] = nil end
  return {by_key = merged}
end

-- A closed gate valve stops the flow between its cell and the one before it: it closes
-- when one side holds more than VALVE_CLOSE_TORR and a hundred times the other, and opens
-- once the two sides are pumped close enough together.
local VALVE_CLOSE_TORR = 0.1
local function set_valves(cells, vac)
  vac.closed = {}
  for _, c in ipairs(cells) do c.link = c.link_base or c.link end
  for i, c in ipairs(cells) do
    if c.kind == "valve" and i > 1 and i < #cells then
      local a, b = Vac.total(cells[i - 1].state), Vac.total(cells[i + 1].state)
      local hi, lo = math.max(a, b), math.min(a, b)
      if hi > VALVE_CLOSE_TORR and hi > 100 * math.max(lo, 1e-15) then
        cells[i - 1].link = 0
        vac.closed[#vac.closed + 1] = c
      end
    end
  end
end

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
      c.link_base = c.link
    end
    local prev = stash_dropped(v, vac and vac.snap, tiles, sealed)
    Vac.remap(prev, tiles, cells)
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
  set_valves(cells, vac)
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


M.gas_of = gas_of
M.update_vacuum = update_vacuum
M.vacuum_profile = vacuum_profile
M.DEMO_AGE_HOURS = DEMO_AGE_HOURS
return M
