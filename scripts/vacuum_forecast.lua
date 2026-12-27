--[[
How a detector's vacuum will change if nobody touches it: the vacuum model (scripts/vacuum.lua) run
ahead on a copy. Pressure does not fall at a steady rate, as the walls give off less gas the older
they are, so carrying on the present trend would give a time that keeps slipping.

The model is stable for any step, so the steps grow with the age of the walls, from the game's own
to days, and shrink when a pump starts or stops, as one can set off the next, and while a getter
fills or regenerates. Pure functions, no game API, so plain Lua
can check them (tests/vacuum_calibration.lua). A job is plain data, so that it can be kept in
storage and worked through a few steps at a time.
]]

local V = require("scripts.vacuum")

local F = {}

-- How far ahead to look, in hours of vacuum time: an hour of play.
F.HORIZON = 3600 * V.HOURS_PER_SECOND
F.FIRST_STEP = V.HOURS_PER_SECOND
-- A step's length as a share of the age of the youngest wall.
F.GROWTH = 0.1
F.MOST_STEPS = 400

-- The pressure that an item has to bring under its limit: the mean along an arm, or the worst of
-- some cells.
local function pressure(chain, item)
  if item.i0 then return V.sum(V.column(chain, item.i0, item.i1)) end
  local worst = 0
  for _, i in ipairs(item.cells) do worst = math.max(worst, V.total(chain[i].state)) end
  return worst
end

--[[
Begin a forecast. chain: cells as V.step takes them, copied and left alone. geometry: a key of
V.GEOMETRY. opts: as for V.step. items: what to follow, each {key, limit} with i0 and i1, the ends
of an arm, or cells, a list of indices. The job's items come to hold
  now      the pressure at the start
  ready    if that is over the limit, the hours until it is under, or nil
  rises    if it is under, the hours until it is over, or nil
  last     the pressure at the end
and the job `done`, and `hours`, how far it looked.
]]
function F.new(chain, geometry, opts, items)
  local job = {geometry = geometry, opts = opts, hours = 0, steps = 0, dt = F.FIRST_STEP, chain = {}, pumps = {}, items = items}
  local copies = {}
  for i, cell in ipairs(chain) do
    local c = {}
    for k, value in pairs(cell) do if type(value) ~= "table" then c[k] = value end end
    c.state = {}
    for k, value in pairs(cell.state) do c.state[k] = value end
    for _, pm in ipairs(cell.pumps or {}) do
      local pump = copies[pm.ps]
      if not pump then
        pump = {ps = {}, powered = pm.powered, cells = {}}
        for k, value in pairs(pm.ps) do pump.ps[k] = value end
        copies[pm.ps] = pump
        job.pumps[#job.pumps + 1] = pump
      end
      pump.cells[#pump.cells + 1] = i
      c.pumps = c.pumps or {}
      c.pumps[#c.pumps + 1] = {ps = pump.ps, share = pm.share, powered = pm.powered}
    end
    job.chain[i] = c
  end
  for _, item in ipairs(items) do
    item.now = pressure(job.chain, item)
    item.last = item.now
  end
  return job
end

-- What one step costs, in cells: V.step takes eight short steps in one while there is gas enough to
-- flow.
local function cost(job)
  for _, c in ipairs(job.chain) do if V.total(c.state) > 1e-3 then return 8 * #job.chain end end
  return #job.chain
end

local function next_step(job, fill, switched)
  if switched then return math.min(F.FIRST_STEP, F.HORIZON - job.hours) end
  local youngest = math.huge
  local heating = math.huge   -- hours until a saturated getter coating pumps again
  for _, c in ipairs(job.chain) do
    youngest = math.min(youngest, c.state.age or 0)
    if c.coated and (c.state.coat_s or 0) > 0.9 then heating = math.min(heating, V.BAKE_HOURS - (c.state.heat or 0)) end
  end
  local dt = math.min(math.max(F.FIRST_STEP, F.GROWTH * youngest), heating)
  -- No getter may fill by much in a step, or regenerate for longer than it needs.
  if fill > 0.3 then dt = math.min(dt, job.dt / 2) else dt = math.min(dt, job.dt * 1.5) end
  for _, pump in ipairs(job.pumps) do
    local ps, def = pump.ps, V.PUMPS[pump.ps.name]
    if ps.regen > 0 then
      dt = math.min(dt, ps.regen)
    elseif def.start and not ps.running and (pump.powered or def.passive) then
      -- Do not step past the moment when a pump can start. The pressure falls as one over the age of
      -- the walls, which gives how long there is until then.
      local p = math.huge
      for _, i in ipairs(pump.cells) do p = math.min(p, V.total(job.chain[i].state)) end
      dt = math.min(dt, youngest * math.max(p / def.start - 1, F.GROWTH / 10))
    end
  end
  return math.min(math.max(dt, F.FIRST_STEP), F.HORIZON - job.hours)
end

local function step(job)
  local dt = job.dt
  V.set_valves(job.chain)
  -- V.step takes the walls' outgassing at the age they begin the step with. Over a long step that
  -- is too much, and the pressure at its end follows what they give off then: so lend them the age.
  local older = dt - F.FIRST_STEP
  for _, c in ipairs(job.chain) do c.state.age = c.state.age + older end
  local took = V.step(job.chain, dt, V.GEOMETRY[job.geometry], job.opts)
  for _, c in ipairs(job.chain) do c.state.age = c.state.age - older end
  local fill, switched = 0, false
  for _, pump in ipairs(job.pumps) do
    local ps, def = pump.ps, V.PUMPS[pump.ps.name]
    local surf, h2 = ps.surf, ps.h2
    if (pump.ran or false) ~= ps.running then pump.ran, switched = ps.running, true end
    local _, released = V.pump_after(ps, took[ps] or {}, dt, pump.powered)
    local cap = def.cap or {}
    if cap.surf then fill = math.max(fill, (ps.surf - surf) / cap.surf) end
    if cap.h2 then fill = math.max(fill, (ps.h2 - h2) / cap.h2) end
    for s, q in pairs(released or {}) do
      for _, i in ipairs(pump.cells) do
        local c = job.chain[i]
        c.state[s] = c.state[s] + q / #pump.cells / c.volume
      end
    end
  end
  local waiting = false
  for _, item in ipairs(job.items) do
    local before, p = item.last, pressure(job.chain, item)
    item.last = p
    local event = item.now > item.limit and "ready" or "rises"
    if not item[event] and (p > item.limit) ~= (item.now > item.limit) then
      -- Where in the step it crossed, on a logarithmic scale.
      local a, b = math.log(math.max(before, 1e-30)), math.log(math.max(p, 1e-30))
      item[event] = job.hours + dt * (a - math.log(item.limit)) / (a - b)
    end
    waiting = waiting or not item[event]
  end
  job.hours, job.steps = job.hours + dt, job.steps + 1
  if not waiting or job.hours >= F.HORIZON - 1e-6 or job.steps >= F.MOST_STEPS then
    job.done, job.chain, job.pumps = true, nil, nil
  else
    job.dt = next_step(job, fill, switched)
  end
end

-- Work through a job until it is done or `budget` cells have been stepped, and at least one step.
function F.run(job, budget)
  while not job.done and budget > 0 do
    budget = budget - cost(job)
    step(job)
  end
  return job.done
end

return F
