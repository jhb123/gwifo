--[[
The main loop, once a second: evaluate every detector, settle which hold lock, let the locked
ones observe together under one sky, then run the technologies (scripts/tech_runtime.lua) and
redraw the panels.
]]

local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Network = require("shared.network")
local TechRuntime = require("scripts.tech_runtime")
local S = require("scripts.detector.state")
local evaluate = require("scripts.detector.evaluate")
local Observe = require("scripts.detector.observe")
local Lamps = require("scripts.detector.lamps")
local StatusPanel = require("scripts.gui.status_panel")
local VacuumPanel = require("scripts.gui.vacuum_panel")

local DT = S.DT

-- Time to reacquire lock after a parametric instability or a large disturbance.
-- TODO(game): local damping (tech/era1/local_damping.lua) should shorten it for prototypes.
local RELOCK_TICKS = 600
local PI_LOCK_LOSS_RATE = 1 / 60

-- Settle one detector's lock from its evaluation, and say when it changes.
local function settle_lock(v, ev)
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
      if where.valid then tag = S.gps(where) end
    elseif where then                            -- a position: a blast
      tag = string.format("[gps=%d,%d,%s]", where.x, where.y, v.entity.surface.name)
    end
    force.print({"gw.env-lock-loss-" .. loss.reason, string.format("%.2g", loss.ppv * 1000), tag})
  end
  if v.locked then
    if not was_locked then force.print({"gw.locked", S.gps(v.entity)}) end
    if ev.curve.optics.pi_unstable and math.random() < PI_LOCK_LOSS_RATE * DT then
      v.locked = false
      v.relock_until = game.tick + RELOCK_TICKS
      force.print({"gw.pi-lock-loss", S.gps(v.entity)})
    end
  end
end

local function update()
  local best_range, best_lock = {}, {}
  for id, v in pairs(storage.vertices) do
    if not v.entity.valid then
      Lamps.clear(v)
      Plot.clear(id)
      Env.remove_vertex(id)
      storage.vertices[id] = nil
    else
      local ev = evaluate(v)
      v.last = ev
      settle_lock(v, ev)
    end
  end
  -- Every detector's lock is settled: now they observe together, all under one sky.
  local signal, source = Network.signal(math.random(), DT), Observe.pick_source()
  local heard = false
  for index, observing in pairs(Observe.link_detectors()) do
    for _, v in ipairs(observing) do
      Observe.record_basic(v, v.last)
      Observe.integrate_pulsar(v, v.last)
      best_range[index] = math.max(best_range[index] or 0, v.last.range)
    end
    heard = Observe.detect(game.forces[index], observing, signal, source) or heard
  end
  if heard then storage.detections = storage.detections + 1 end
  for _, v in pairs(storage.vertices) do
    if v.entity.valid and S.class_of(v) == S.BENCH then
      v.lock_seconds = v.locked and (v.lock_seconds or 0) + DT or 0
      local index = v.entity.force.index
      best_lock[index] = math.max(best_lock[index] or 0, v.lock_seconds)
    end
    if v.entity.valid and v.last then Lamps.update(v, v.last) end
  end
  Env.expire_transients()
  for _, force in pairs(game.forces) do
    TechRuntime.update(force, {best_range = best_range[force.index], best_lock = best_lock[force.index]})
  end
  StatusPanel.refresh()
  VacuumPanel.refresh()
end

return update
