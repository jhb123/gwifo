-- The era 1 prototype against its arm length: how long it takes to pump down to lock, and
-- its range before any upgrade, with era 1's upgrades, and with every upgrade in the tree.
-- Fails if a prototype could ever reach 10 Mpc, the range of a working kilometre
-- detector. Run with `just calibrate-prototype`. One second of game time is one hour of
-- vacuum time.
package.path = arg[1] .. "/?.lua;" .. package.path
local T = require("shared.techtree")
local D = require("shared.detectors")
local N = require("scripts.noise")
local V = require("scripts.vacuum")

local class = D.classes.prototype
local geom = V.GEOMETRY.prototype
local CEILING = 10          -- Mpc
local HOURS = 36000         -- ten hours of play

local function params(max_epoch)
  local epoch = {}
  for _, t in ipairs(T.techs) do epoch[t.name] = t.epoch end
  return T.limit_params(T.detector_params(function(name) return epoch[name] <= max_epoch end), class.limits)
end
local KITS = {{"first lock", params(0)}, {"era 1", params(1)}, {"all upgrades", params(99)}}

-- A prototype with arms of L tiles and a turbo pump at each chamber.
local function envelope(L)
  local tiles = {}
  local function add(kind) tiles[#tiles + 1] = {key = #tiles, unit = #tiles, kind = kind} end
  add("chamber")
  for _ = 1, L do add("tube") end
  add("chamber")
  local vertex = #tiles
  for _ = 1, L do add("tube") end
  add("chamber")
  local cells = V.segment(tiles, geom)
  V.remap(nil, tiles, cells)
  local mid
  for i, c in ipairs(cells) do
    if c.kind == "chamber" then
      c.pumps = {{ps = V.new_pump("gw-prototype-turbo-pump"), share = 1, powered = true}}
      if c.first == vertex then mid = i end
    end
  end
  return cells, mid
end

local function ranges(L, column, chamber)
  local out = {}
  for i, kit in ipairs(KITS) do
    local p = kit[2]
    local curve = N.curve(p, {length = (L + 1) * class.metres_per_tile / N.LENGTH_UNIT_M, mismatch = 0,
      stages = p.max_stages, laser_fraction = 1, gas = column, chamber_gas = chamber})
    out[i] = {N.range(curve), (N.limiting_term(curve))}
  end
  return out
end

local worst = 0
print(string.format("Prototype, %g m a tile, %g m tube: pump-down to lock, mean pressure after ten hours, and range",
  class.metres_per_tile, class.tube_diameter))
for _, L in ipairs({3, 10, 20, 40, 60, 100, 150, 400}) do
  local cells, mid = envelope(L)
  local t, lock, column = 0, nil, nil
  while t < HOURS do
    local dt = t < 1200 and 1 or 20
    V.step(cells, dt, geom, {q_h2 = V.Q_H2_STANDARD, bakeout = false})
    t = t + dt
    column = V.column(cells, 2, mid - 1)
    if not lock and V.sum(column) < V.LOCK_COLUMN and V.total(cells[1].state) < V.LOCK_CHAMBER then lock = t end
  end
  local r = ranges(L, column, cells[1].state)
  -- The ceiling holds even for a perfect vacuum in any arm that can lock.
  local clean = lock and ranges(L, {h2 = 0, h2o = 0, n2 = 0}, {h2 = 0, h2o = 0, n2 = 0}) or r
  worst = math.max(worst, r[3][1], clean[3][1])
  print(string.format("  %4d m  lock %9s  %.1e Torr  %s %.3g kpc (%s)  %s %.3g kpc (%s)  %s %.3g kpc (%s)", L,
    lock and lock .. " s" or "never", V.sum(column),
    KITS[1][1], r[1][1] * 1000, r[1][2], KITS[2][1], r[2][1] * 1000, r[2][2], KITS[3][1], r[3][1] * 1000, r[3][2]))
end
print(string.format("Best a prototype could ever do: %.3g Mpc (must stay below %g)", worst, CEILING))
if worst >= CEILING then print("FAIL") os.exit(1) end
