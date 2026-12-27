--[[
A detector's vacuum in a few lines, for the Vacuum view of its window (scripts/gui/vacuum_view.lua)
and the vacuum problems of its status: the pressure in each arm and in the worst chamber, the gas
there is most of, and what a forecast (scripts/vacuum_forecast.lua) says will become of it.

A forecast is worked out only while a player has the detector's window open, a little each tick,
and again every PERIOD ticks, or when the vacuum envelope or the power of its pumps changes.
v.forecast = {tick, sig, job, result}: the job in hand, begun at tick, and the last result
{tick, sig, hours, items}.
]]

local Vac = require("scripts.vacuum")
local Forecast = require("scripts.vacuum_forecast")
local S = require("scripts.detector.state")
local G = require("scripts.detector.geometry")

local M = {}

M.PERIOD = 300
-- Cells stepped a tick, for all detectors together.
local BUDGET = 600

-- What a pump chamber is doing: "pumping", "waiting" (for the arm to be roughed
-- below its starting pressure), "regenerating", or "no-power".
function M.pump_status(pm)
  local def = Vac.PUMPS[pm.ps.name]
  if pm.ps.regen and pm.ps.regen > 0 then return "regenerating" end
  if not pm.powered and not def.passive then return "no-power" end
  if def.rough or pm.ps.running then return "pumping" end
  return "waiting"
end

-- Pumps in the order they were built: storage keeps the order of a table's keys, but a new pump
-- would come anywhere.
local function pumps_of(v)
  local out = {}
  for unit, pm in pairs(v.last.vacuum.pumps) do if pm.e.valid then out[#out + 1] = {unit = unit, pm = pm} end end
  table.sort(out, function(a, b) return a.unit < b.unit end)
  return out
end

-- A string that changes when a forecast no longer holds.
local function signature(v)
  local out = {v.vac.sig}
  for _, p in ipairs(pumps_of(v)) do out[#out + 1] = p.unit .. (p.pm.powered and "+" or "-") end
  return table.concat(out, ",")
end

local function has_vacuum(v)
  return v.vac and v.last and v.last.vacuum and next(v.last.vacuum.arms) ~= nil
end

local function begin(v)
  local cells, index = v.vac.cells, {}
  local chain = {}
  for i, c in ipairs(cells) do
    index[c] = i
    -- The cells as they are, but with their pumps, which they hold only during an update.
    chain[i] = {}
    for k, value in pairs(c) do chain[i][k] = value end
    chain[i].pumps = {}
  end
  for _, p in ipairs(pumps_of(v)) do
    for _, c in ipairs(p.pm.cells) do
      local i = index[c]
      if i then table.insert(chain[i].pumps, {ps = p.pm.ps, share = c.pump and 0.5 or 1, powered = p.pm.powered}) end
    end
  end
  local items, chambers = {}, {}
  for dir = 1, #S.DIRS do
    if v.last.vacuum.arms[dir] then
      local item = {key = dir, limit = Vac.LOCK_COLUMN}
      for i, c in ipairs(cells) do
        if c.dir == dir and c.kind ~= "chamber" then item.i0, item.i1 = item.i0 or i, i end
      end
      if item.i0 then items[#items + 1] = item end
    end
  end
  for i, c in ipairs(cells) do if c.kind == "chamber" then chambers[#chambers + 1] = i end end
  items[#items + 1] = {key = "chambers", limit = Vac.LOCK_CHAMBER, cells = chambers}
  local p = v.last.p
  return Forecast.new(chain, S.class_of(v).key, {q_h2 = p.h2_outgassing, bakeout = p.uhv}, items)
end

-- Work on a detector's forecast.
function M.advance(v, budget)
  if not has_vacuum(v) then v.forecast = nil return end
  local f, sig = v.forecast, signature(v)
  if not f or f.sig ~= sig then
    f = {sig = sig, tick = game.tick, job = begin(v)}
    v.forecast = f
  elseif not f.job and game.tick - f.tick >= M.PERIOD then
    f.tick, f.job = game.tick, begin(v)
  end
  if f.job and Forecast.run(f.job, budget) then
    f.result = {tick = f.tick, hours = f.job.hours, items = f.job.items}
    f.job = nil
  end
end

-- Each tick: the detectors whose windows are open.
function M.on_tick()
  local open, n = {}, 0
  for _, u in pairs(storage.facility_ui or {}) do
    local v = u.unit and storage.vertices[u.unit]
    if v and v.entity.valid and not open[v.unit] then open[v.unit] = v; n = n + 1 end
  end
  for _, v in pairs(open) do M.advance(v, BUDGET / n) end
end

--[[
What becomes of an arm (its direction) or of "chambers", as
  {state = "ready", seconds}   under its limit in that time
  {state = "never", pressure, seconds}   still over it, at that pressure, then
  {state = "rises", seconds}   over it in that time
  {state = "holds", margin}    under it, by that factor
  {state = "unknown"}          there is no forecast yet
total: its pressure now.
]]
function M.outlook(v, key, total)
  local limit = key == "chambers" and Vac.LOCK_CHAMBER or Vac.LOCK_COLUMN
  local over = total > limit
  local r = v.forecast and v.forecast.result
  local item
  for _, i in ipairs(r and r.items or {}) do if i.key == key then item = i end end
  -- The pressure has crossed the limit since the forecast: wait for the next.
  if item and (item.now > item.limit) ~= over then item = nil end
  if not item then return over and {state = "unknown"} or {state = "holds", margin = limit / total} end
  local function seconds(hours) return math.max(1, hours / Vac.HOURS_PER_SECOND - (game.tick - r.tick) / 60) end
  if over then
    if item.ready then return {state = "ready", seconds = seconds(item.ready)} end
    return {state = "never", pressure = item.last, seconds = seconds(r.hours)}
  end
  if item.rises then return {state = "rises", seconds = seconds(item.rises)} end
  return {state = "holds", margin = limit / total}
end

--[[
The whole vacuum, or nil if no arm is sealed:
  rows    {key, dir = "north" and so on for an arm, name (localised), total, gas, outlook, at = where it is worst}, the arms and then the
          chambers
  pumps   [status] = how many
  idle    the position of a pump that is not pumping, one without power first, or nil
]]
function M.summary(v)
  if not has_vacuum(v) then return nil end
  local vac, class = v.last.vacuum, S.class_of(v)
  local out = {rows = {}, pumps = {}}
  for dir = 1, #S.DIRS do
    local arm = vac.arms[dir]
    if arm then
      local total = Vac.sum(arm.column)
      out.rows[#out.rows + 1] = {
        key = dir, dir = S.DIR_NAMES[dir], name = {"gw.vacv-arm", (S.DIR_NAMES[dir]:gsub("^%l", string.upper))}, total = total, gas = Vac.dominant(arm.column),
        outlook = M.outlook(v, dir, total), at = G.arm_tile_position(v.entity, class, dir, arm.worst_k or 1),
      }
    end
  end
  local worst, at = nil, v.entity
  for _, c in ipairs(v.vac.cells) do
    if c.kind == "chamber" and (not worst or Vac.total(c.state) > Vac.total(worst.state)) then worst = c end
  end
  for _, arm in ipairs(v.last.arms or {}) do
    if arm.end_station and arm.end_station.valid and worst and arm.end_station.unit_number == worst.station_unit then at = arm.end_station end
  end
  if worst then
    local total = Vac.total(worst.state)
    out.rows[#out.rows + 1] = {key = "chambers", name = {"gw.vacv-chambers"}, total = total, gas = Vac.dominant(worst.state),
                               outlook = M.outlook(v, "chambers", total), at = at.position}
  end
  local rank, best = {["no-power"] = 3, waiting = 2, regenerating = 1}, 0
  for _, p in ipairs(pumps_of(v)) do
    local status = M.pump_status(p.pm)
    out.pumps[status] = (out.pumps[status] or 0) + 1
    if (rank[status] or 0) > best then best, out.idle = rank[status], p.pm.e.position end
  end
  return out
end

return M
