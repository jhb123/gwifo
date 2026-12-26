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
local Underground = require("scripts.detector.underground")
local Xylophone = require("scripts.detector.xylophone")
local PartsRuntime = require("scripts.parts_runtime")
local PulsarTiming = require("scripts.pulsar_timing")
local StatusPanel = require("scripts.gui.status_panel")
local VacuumPanel = require("scripts.gui.vacuum_panel")
local Stats = require("scripts.stats")
local Observatory = require("scripts.gui.observatory")
local NetworkPanel = require("scripts.gui.network_panel")

local DT = S.DT

-- Time to reacquire lock after a parametric instability or a large disturbance: the
-- detector's `relock` in seconds, which local damping (tech/era1/local_damping.lua) shortens.
local function relock_ticks(ev) return math.floor(((ev.p and ev.p.relock) or 10) * 60) end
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
    v.relock_until = game.tick + relock_ticks(ev)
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
      v.relock_until = game.tick + relock_ticks(ev)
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
      Stats.clear("range", id)
      storage.vertices[id] = nil
    else
      local ev = evaluate(v)
      -- A part went in or came out: keep the curve from before, for the plot to show beside
      -- the new one, so that what each part does can be seen (scripts/plot.lua).
      local old = v.last
      if old and old.curve and ev.curve and old.hardware and ev.hardware ~= old.hardware then
        v.before = {total = old.curve.total, range = old.range, tick = game.tick}
      end
      v.last = ev
      settle_lock(v, ev)
    end
  end
  -- Two detectors on one site may observe as a xylophone (3.4).
  Xylophone.update(storage.vertices)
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
    -- Hours of lock for the science runs (2.28): every locked kilometre detector counts.
    if v.entity.valid and v.locked and S.class_of(v) == S.KM then
      local stats = TechRuntime.stats(v.entity.force)
      stats.lock_seconds = (stats.lock_seconds or 0) + DT
      -- A KAGRA-type detector: hours observing with a partner (MK.1), and its best range (MK.2).
      if v.last.site and v.last.site.kagra then
        if v.network and #v.network.partners > 0 then
          stats.kagra_network_seconds = (stats.kagra_network_seconds or 0) + DT
        end
        stats.kagra_range = math.max(stats.kagra_range or 0, v.last.range or 0)
      end
    end
    if v.entity.valid and S.class_of(v) == S.BENCH then
      v.lock_seconds = v.locked and (v.lock_seconds or 0) + DT or 0
      local index = v.entity.force.index
      best_lock[index] = math.max(best_lock[index] or 0, v.lock_seconds)
    end
    if v.entity.valid and v.last then Lamps.update(v, v.last) end
  end
  Underground.maybe_earthquake(DT)
  PulsarTiming.update(game.tick)
  Env.expire_transients()
  for _, force in pairs(game.forces) do
    TechRuntime.update(force, {best_range = best_range[force.index], best_lock = best_lock[force.index],
                               lisa_locked = PartsRuntime.lisa_locked(force)})
  end
  -- The observatory's statistics (scripts/stats.lua), a second at a time.
  Stats.sample_ranges(storage.vertices)
  Stats.tick(game.tick)
  StatusPanel.refresh()
  VacuumPanel.refresh()
  Observatory.refresh()
  NetworkPanel.refresh()
end

return update
