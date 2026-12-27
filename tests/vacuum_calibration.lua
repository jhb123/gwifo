-- Vacuum model check against the LIGO proposal (LIGO-M890001, vol. 1 section IV.D and
-- table IV-D-2): one 2 km beam-tube module, 100 tiles, with a roughing-pump set at each
-- end and seven 2500 L/s ion pumps 250 m apart. Run with `just calibrate-vacuum`.

local root = arg[1] or "."
package.path = root .. "/?.lua;" .. package.path
local V = require("scripts.vacuum")
local G = V.GEOMETRY.km

local TILES = 100

local function module_chain(opts)
  opts = opts or {}
  local chain = {}
  for i = 1, TILES do
    chain[i] = {state = V.air_cell(0), volume = G.tube_volume, area = G.tube_area, link = 1, pumps = {}}
  end
  local function add(i, name)
    chain[i].pumps[#chain[i].pumps + 1] = {ps = V.new_pump(name), share = 1, powered = true}
  end
  if not opts.no_turbo then add(1, "gw-pump-turbo"); add(TILES, "gw-pump-turbo") end
  for _, i in ipairs(opts.pumps or {}) do add(i, opts.pump or "gw-pump-ion") end
  return chain
end

local function ion_positions()
  local t = {}
  for k = 1, 7 do t[k] = math.floor(12.5 * k + 0.5) end
  return t
end

local function run(chain, hours, opts, every)
  local t = 0
  local step = 1 / V.HOURS_PER_SECOND      -- one game update = one second
  while t < hours do
    local took = V.step(chain, step, G, opts)
    for _, cell in ipairs(chain) do
      for _, pm in ipairs(cell.pumps) do V.pump_after(pm.ps, took[pm.ps] or {}, step, pm.powered) end
    end
    t = t + step
    if every then every(t, chain) end
  end
end

local function fmt(m)
  return string.format("H2 %.2g  H2O %.2g  N2 %.2g  total %.2g", m.h2, m.h2o, m.n2, V.sum(m))
end

print(string.format("Tube tile: %.0f L, %.3g cm^2; conductance per tile: H2 %.0f, H2O %.0f, N2 %.0f L/s;"
  .. " viscous %.3g L/s per Torr", G.tube_volume, G.tube_area, G.c_mol.h2, G.c_mol.h2o, G.c_mol.n2, G.c_visc))
print()

-- 1. Pump-down and conditioning, unbaked, low-hydrogen steel: the proposal's design.
local opts = {q_h2 = V.Q_H2_LOW, bakeout = false}
local chain = module_chain{pumps = ion_positions()}
local marks = {1, 24, 100, 1000, 8000, 8760}
local mi = 1
local t_rough, t_lock
print("Design module (2 roughing sets, 7 ion pumps), unbaked, low-hydrogen steel:")
run(chain, 8760, opts, function(t, c)
  local m = V.column(c, 1, TILES)
  if not t_rough and V.sum(m) < 1e-2 then t_rough = t end
  if not t_lock and V.sum(m) < V.LOCK_COLUMN then t_lock = t end
  if marks[mi] and t >= marks[mi] then
    print(string.format("  %5d h: %s", marks[mi], fmt(m)))
    mi = mi + 1
  end
end)
print(string.format("  rough pump-down below 1e-2 Torr: %s h (proposal: under 24 h)", tostring(t_rough)))
print(string.format("  column below 1e-6 Torr: %s h", tostring(t_lock)))
print("  proposal: H2 4e-10 at 1000 h; water 1e-7 at 8000 h, 9e-8 at a year (table IV-D-2)")
print()

-- 2. The same, baked.
opts = {q_h2 = V.Q_H2_LOW, bakeout = true}
chain = module_chain{pumps = ion_positions()}
run(chain, 1000, opts)
print("Baked (24 h at 200 C, about 7e7 h of room-temperature outgassing), at 1000 h:")
print("  " .. fmt(V.column(chain, 1, TILES)) .. "   (proposal: water 1e-10 baked)")
print()

-- 3. The profile between pumps: a parabola, highest midway.
print("Profile along the module at 1000 h, baked (every 5 tiles, pumps at 1, 13, 25, 38, 50, 63, 75, 88, 100):")
local row = {}
for i = 1, TILES, 5 do row[#row + 1] = string.format("%.2g", V.total(chain[i].state)) end
print("  " .. table.concat(row, " "))
print()

-- 4. One pump alone in the middle: a symmetric well.
opts = {q_h2 = V.Q_H2_LOW, bakeout = true}
chain = module_chain{no_turbo = true, pumps = {50}, pump = "gw-pump-turbo"}
run(chain, 500, opts)
print("A single turbo station at tile 50, 500 h, baked: total pressure every 5 tiles")
row = {}
for i = 1, TILES, 5 do row[#row + 1] = string.format("%.2g", V.total(chain[i].state)) end
print("  " .. table.concat(row, " "))
local ok = math.abs(V.total(chain[1].state) - V.total(chain[TILES].state)) / V.total(chain[1].state) < 0.1
  and V.total(chain[50].state) < V.total(chain[25].state) and V.total(chain[25].state) < V.total(chain[1].state)
print("  symmetric, lowest at the pump: " .. tostring(ok))
print()

-- 5. Each pump type at the 250 m spacing, unbaked, 1000 h after a vent, with roughing.
print("Each pump type in the 7 ion-pump positions, 1000 h, unbaked / baked:")
for _, name in ipairs(V.PUMP_ORDER) do
  local out = {}
  for _, bake in ipairs({false, true}) do
    local c = module_chain{pumps = ion_positions(), pump = name}
    run(c, 1000, {q_h2 = V.Q_H2_LOW, bakeout = bake})
    out[#out + 1] = fmt(V.column(c, 1, TILES))
  end
  print(string.format("  %-14s %s\n  %-14s %s", name, out[1], "", out[2]))
end
print()

-- 6. Ion pumps cannot start from air; with a turbo station roughing, they do.
do
  local c = module_chain{no_turbo = true, pumps = ion_positions()}
  run(c, 48, {q_h2 = V.Q_H2_LOW})
  local alone = V.sum(V.column(c, 1, TILES))
  c = module_chain{pumps = ion_positions()}
  run(c, 48, {q_h2 = V.Q_H2_LOW})
  local roughed = V.sum(V.column(c, 1, TILES))
  print(string.format("Ion pumps alone from air, 48 h: %.3g Torr; with roughing: %.3g Torr  %s",
    alone, roughed, (alone > 100 and roughed < 1e-2) and "ok" or "WRONG"))
end

-- 7. A NEG-coated tube: pumps everywhere once activated, saturated by a vent.
do
  local c = module_chain{}
  for _, cell in ipairs(c) do cell.coated = true end
  run(c, 200, {q_h2 = V.Q_H2_LOW, bakeout = true})
  print("NEG-coated module with roughing only, baked, 200 h: " .. fmt(V.column(c, 1, TILES)))
end

-- 8. The forecast (scripts/vacuum_forecast.lua) against the model run an hour at a time, as the game
-- runs it: from air, with each kind of pump, and with too few.
do
  local F = require("scripts.vacuum_forecast")
  local LIMIT = V.LOCK_COLUMN
  local wrong = false
  -- swing: how far the pressure may be out, more for getters, which fill and regenerate in turn.
  local function compare(label, make, o, swing)
    local job = F.new(make(), "km", o, {{key = "arm", limit = LIMIT, i0 = 1, i1 = TILES}})
    F.run(job, math.huge)
    local item, ready, c = job.items[1], nil, make()
    run(c, job.hours, o, function(t, cells)
      if not ready and V.sum(V.column(cells, 1, TILES)) < LIMIT then ready = t end
    end)
    local last = V.sum(V.column(c, 1, TILES))
    local ok
    if ready and item.ready then ok = math.abs(item.ready - ready) <= math.max(2, 0.1 * ready)
    else ok = not ready and not item.ready and math.max(item.last / last, last / item.last) < (swing or 1.1) end
    wrong = wrong or not ok
    print(string.format("  %-34s forecast %s, in truth %s; %.2g Torr after %.0f h, in truth %.2g; %d steps  %s", label,
      item.ready and string.format("%.0f h", item.ready) or "never", ready and string.format("%d h", ready) or "never",
      item.last, job.hours, last, job.steps, ok and "ok" or "WRONG"))
  end
  print()
  print("Forecasts, column below 1e-6 Torr:")
  for _, name in ipairs(V.PUMP_ORDER) do
    compare(name, function() return module_chain{pumps = ion_positions(), pump = name} end, {q_h2 = V.Q_H2_LOW},
            V.PUMPS[name].cap and 4 or nil)
  end
  compare("two turbo stations, unbaked", function() return module_chain{} end, {q_h2 = V.Q_H2_LOW})
  compare("two turbo stations, standard steel", function() return module_chain{} end, {q_h2 = V.Q_H2_STANDARD})
  compare("ion pumps alone, which cannot start", function() return module_chain{no_turbo = true, pumps = ion_positions()} end,
          {q_h2 = V.Q_H2_LOW})
  compare("getter-coated tube, baked", function()
    local c = module_chain{}
    for _, cell in ipairs(c) do cell.coated = true end
    return c
  end, {q_h2 = V.Q_H2_LOW, bakeout = true})
  if wrong then
    print("FAIL: a forecast strays from the model")
    os.exit(1)
  end
end
