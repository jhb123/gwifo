--[[
Vacuum: residual gas along the beam tubes. Pure functions, no game API, so it also
runs under plain Lua for calibration (tests/vacuum_calibration.lua).

The detector's vacuum envelope is one chain of cells, one per tile:

  end station - arm A tiles - vertex chamber - arm B tiles - end station

Three gases are followed in each cell: hydrogen, which diffuses out of the bulk
steel; water, which desorbs from the walls until they are baked; and air (as N2),
from venting and leaks. For each gas, each cell obeys

  V dp/dt = sum over neighbours C (p_nbr - p) + Q - S (p - p_ult)

with the tube's conductance C between cells, outgassing Q from the walls, and pump
speed S in the cells that hold a pump chamber. That is a diffusion equation, so a
pump makes a well in the pressure that rises, parabolically at steady state, towards
the midpoint between pumps. Each update solves it implicitly (backward Euler, one
tridiagonal solve per gas), which is stable for any time step.

Sources:
  LIGO proposal 1989, LIGO-M890001 (docs/references), vol. 1 section IV.D and
    tables II-2 and IV-D-2: tube size, outgassing rates and their decay, pump
    speeds and spacing, pressure requirements, and the bakeout.
  Conductances: Knudsen's long-tube formula for molecular flow and Poiseuille's
    for viscous flow (O'Hanlon, A User's Guide to Vacuum Technology, 3rd ed., ch. 3).
  Pumps: see V.PUMPS.

Units: pressure in Torr, volume in litres, conductance and speed in L/s,
throughput in Torr L/s, area in cm^2, time in seconds of vacuum time.
Vacuum time runs at V.HOURS_PER_SECOND hours per game second (game choice), so a
day's pump-down takes about 24 s and a year's conditioning about 2.4 game hours.
]]

local Detectors = require("shared.detectors")

local V = {}

V.HOURS_PER_SECOND = 1
V.SPECIES = {"h2", "h2o", "n2"}

-- Static polarisability (Angstrom^3) and mean thermal speed sqrt(8kT/(pi m)) at 300 K
-- (m/s). Polarisabilities: CRC Handbook of Chemistry and Physics, "Atomic and
-- molecular polarizabilities".
V.ALPHA = {h2 = 0.80, h2o = 1.45, n2 = 1.74}
V.MASS_AMU = {h2 = 2.016, h2o = 18.015, n2 = 28.013}
V.VBAR = {}
do
  local k, T, amu = 1.380649e-23, 300, 1.66054e-27
  for s, m in pairs(V.MASS_AMU) do V.VBAR[s] = math.sqrt(8 * k * T / (math.pi * m * amu)) end
end

-- Air as it enters on a vent, partial pressures in Torr (O2 and Ar are counted as N2).
V.AIR = {n2 = 745, h2o = 15, h2 = 4e-4}
V.ATMOSPHERE = 760

-- A detector class's vacuum envelope (shared/detectors.lua), per tile:
--   tube_volume, tube_area        L and cm^2; pump_volume and pump_area likewise for a
--                                 pump chamber's tile, the tube plus its pump tee
--   chamber_volume, chamber_area  a test-mass chamber
--   leak, permeation              air and water that come in through the seals, Torr L/s
--   c_mol    molecular-flow conductance of one tile, L/s by gas: (pi/12) vbar d^3 / l
--   c_visc   viscous (Poiseuille) conductance of one tile per Torr of mean pressure,
--            L/s/Torr: pi d^4 p / (128 eta l), eta = 1.81e-5 Pa s for air
function V.geometry(class)
  local d, l = class.tube_diameter, class.metres_per_tile
  local g = {
    tube_volume = math.pi * (d / 2) ^ 2 * l * 1000,
    tube_area = math.pi * d * l * 1e4,
    chamber_volume = class.chamber_volume,
    chamber_area = class.chamber_area,
    leak = class.leak_per_tile,
    permeation = class.permeation_per_tile or 0,
    c_mol = {},
    c_visc = math.pi * d ^ 4 / (128 * 1.81e-5 * l) * 133.322 * 1000,
  }
  g.pump_volume = g.tube_volume * class.pump_tee
  g.pump_area = g.tube_area * class.pump_tee
  for s, v in pairs(V.VBAR) do g.c_mol[s] = math.pi / 12 * v * d ^ 3 / l * 1000 end
  return g
end

-- By class key. For the kilometre class a tile of tube holds 23,400 L, with 7.7e5 cm^2
-- of wall.
V.GEOMETRY = {}
for key, class in pairs(Detectors.classes) do V.GEOMETRY[key] = V.geometry(class) end

-- Outgassing (M890001 section IV.D.2, table IV-D-2), Torr L/s per cm^2, t in hours:
-- hydrogen from the bulk, q1 (1 h / t)^1/2, with q1 = 1.5e-10 for standard 304L and
-- 1e-12 for LIGO's low-hydrogen steel; water from the surface, 1.4e-7 (1 h / t),
-- unbaked. A bake at 200 C for 24 h does "the equivalent of ~7e7 hours of room-
-- temperature water-vapor outgassing", so a baked wall is that much older for water.
-- Air leaks are a property of the detector class (shared/detectors.lua).
V.Q_H2_STANDARD = 1.5e-10
V.Q_H2_LOW = 1e-12
V.Q_H2O = 1.4e-7
V.BAKE_HOURS = 24
V.BAKE_EQUIVALENT_HOURS = 7e7

-- Requirements (M890001 table II-2 and section II.E): the initial LIGO's average beam
-- tube pressure, and the test-mass chambers' limit for gas damping and acoustic coupling.
V.LOCK_COLUMN = 1e-6
V.LOCK_CHAMBER = 1e-6

--[[
Pump chambers. Each holds a bank of pumps on a pump tee in series with the tube, as
on LIGO's beam tube (M890001: "a 2500 L/s ion pump ... on 4-ft-long pump tees spaced
one per 20 sections"). Speeds are per chamber, L/s, by gas, in molecular flow.

  start     the pump runs only below this total pressure (Torr). It stays running
            up to `trip`, above which it shuts off.
  rough     speed in viscous flow, for the only pump that starts from air
  ult       ultimate partial pressures it cannot pump below
  cap       gas it can hold before it must regenerate, Torr L: `surf` for water and
            air on a getter's or cryopanel's surface, `h2` for hydrogen in a getter
  regen_h   hours a regeneration takes, at regen_kw
  passive   keeps pumping without power (a getter), only its ion pump stops
  release_h a cryopump without power warms and gives its frost back over this time
]]
V.PUMPS = {
  -- LIGO's roughing-pump sets: a mechanical pump and a turbomolecular pump, 500 L/s in
  -- viscous flow and 1000 L/s in molecular flow (M890001 table IV-D-2). LIGO uses
  -- magnetically levitated turbos, for pump-down only, because they vibrate (Barsotti,
  -- et al., arXiv:2103.01740; Zucker, LIGO-G1900137). A turbo
  -- compresses hydrogen poorly, so hydrogen backs up through it to a floor.
  ["gw-pump-turbo"] = {
    rough = 500, mol = {h2 = 800, h2o = 1000, n2 = 1000}, ult = {h2 = 2e-10},
    kw = 150, noisy = true,
  },
  -- The LIGO beam-tube pump: a 2500 L/s sputter ion pump (M890001 IV.C.2.iv). It
  -- cannot strike a discharge until rough-pumped ("Rough pumping from atmospheric
  -- pressure to the range of 1e-6 torr is done by mechanical-pump/turbomolecular-pump
  -- sets"). A diode ion pump pumps hydrogen about 1.5 times as fast as air (Welch,
  -- Capture Pumping Technology, 2001, ch. 3). No moving parts, so it is silent.
  ["gw-pump-ion"] = {
    start = 1e-5, trip = 1e-4, mol = {h2 = 3750, h2o = 2500, n2 = 2500}, kw = 20,
  },
  -- LIGO's 80 K cryopumps: a liquid-nitrogen-cooled panel that pumps only water
  -- (LIGO Final Design Report, LIGO-C960963; M890001: "condensible gases ... are pumped
  -- by quiet liquid-nitrogen-cooled surfaces", about 26,000 L/s of water at a
  -- test-mass chamber with its ion pump). Frost loads the panel; it regenerates by
  -- warming. Without power (the LN2 plant) it warms and gives its water back.
  ["gw-pump-cryo"] = {
    start = 1e-3, trip = 1e-2, mol = {h2o = 20000}, cap = {surf = 1e6}, regen_h = 24,
    kw = 250, regen_kw = 400, release_h = 2,
  },
  -- Advanced Virgo's permanent pumping: titanium sublimation pumps of 3000 L/s for
  -- hydrogen, with small 70 L/s ion pumps for the gases titanium does not take
  -- (Acernese et al., Class. Quantum Grav. 32, 024001, 2015, arXiv:1408.3978). The
  -- film saturates, and a fresh one is sublimed every so often: a short burst of
  -- power. Proportions for the other gases are a game choice.
  ["gw-pump-tsp"] = {
    start = 1e-5, trip = 1e-4, mol = {h2 = 3000, h2o = 3000, n2 = 1500}, ion = 70,
    cap = {surf = 2, h2 = 5}, regen_h = 0.1, kw = 10, regen_kw = 1500, passive = true,
  },
  -- Non-evaporable getter cartridges assisted by an ion pump, as LIGO now runs in
  -- operation (Zucker, LIGO-G1900137) and the Einstein Telescope plans every 1000 m
  -- (Scarcia, CERN GWT workshop 2025). Hydrogen dissolves into the getter's bulk, so
  -- it holds a lot of it; water and air stay on the surface, which saturates. It must
  -- be activated by heating, about an hour at 450 C (SAES NEXTorr data), when built
  -- and after saturating. Speeds are for a bank of cartridges (game choice in scale).
  ["gw-pump-neg"] = {
    start = 1e-4, trip = 1e-3, mol = {h2 = 6000, h2o = 2000, n2 = 1000}, ion = 100,
    cap = {surf = 20, h2 = 2000}, regen_h = 1, kw = 5, regen_kw = 500, passive = true,
    activate = true,
  },
  -- The prototype's pumps stand beside its chambers instead (`bench`). A small turbo
  -- station and a small ion pump, about 100 L/s each: catalogue sizes for a laboratory
  -- chamber (game choice).
  ["gw-prototype-turbo-pump"] = {
    rough = 20, mol = {h2 = 80, h2o = 100, n2 = 100}, ult = {h2 = 2e-10},
    kw = 2, noisy = true, bench = true,
  },
  ["gw-prototype-ion-pump"] = {
    start = 1e-5, trip = 1e-4, mol = {h2 = 150, h2o = 100, n2 = 100}, kw = 1, bench = true,
  },
}
V.PUMP_ORDER = {"gw-pump-turbo", "gw-pump-ion", "gw-pump-cryo", "gw-pump-tsp", "gw-pump-neg"}
V.BENCH_PUMP_ORDER = {"gw-prototype-turbo-pump", "gw-prototype-ion-pump"}
-- A pump chamber on tunnel is buried (scripts/detector/tunnel_tubes.lua): it becomes its buried
-- twin, which pumps the same and shows only as a hatch in the ground. V.BURIED gives the twin of
-- each pump, and V.SURFACE the pump of each twin.
V.BURIED, V.SURFACE = {}, {}
for _, name in ipairs(V.PUMP_ORDER) do
  local buried = name .. "-buried"
  V.BURIED[name], V.SURFACE[buried] = buried, name
  V.PUMPS[buried] = V.PUMPS[name]
end
V.REGEN_BELOW = 0.2   -- regenerate when a saturating gas's speed falls below this fraction

-- NEG-coated tube walls (TiZrV, Benvenuti et al., Vacuum 53, 219, 1999, as in CERN's
-- LHC and studied for ET and Cosmic Explorer): every wall pumps. Speed per cm^2 is
-- sticking probability times vbar/4; sticking probabilities for an activated TiZrV
-- film at room temperature, about 0.005 for H2 and 0.1 for water and CO-like gases.
V.NEG_STICKING = {h2 = 0.005, h2o = 0.1, n2 = 0.01}
-- The film holds about a monolayer of water and air on its surface, ~3e-5 Torr L per
-- cm^2, and much more hydrogen, which diffuses into it (~3e-3 Torr L per cm^2). Air from
-- a vent saturates it at once; it is reactivated by the heating that bakes the tube,
-- 24 h under vacuum (Benvenuti et al. 1999: activation at 180-250 C for 24 h).
V.NEG_CAP_SURF = 3e-5
V.NEG_CAP_H2 = 3e-3

------------------------------------------------------------------------------
-- State
------------------------------------------------------------------------------

-- A cell full of air. coat_s and coat_h are how saturated a NEG coating on its
-- walls is (0 to 1), with surface gases and with hydrogen; heat is the hours a
-- saturated coating has been heated towards reactivation.
function V.air_cell(age_h)
  return {h2 = V.AIR.h2, h2o = V.AIR.h2o, n2 = V.AIR.n2, age = age_h or 0, coat_s = 1, coat_h = 0, heat = 0}
end
V.NEG_REACTIVATE_BELOW = 1e-4   -- Torr: the activation heating runs only under vacuum

function V.total(cell)
  return cell.h2 + cell.h2o + cell.n2
end

-- A pump chamber's own state, kept between updates.
function V.new_pump(name)
  local def = V.PUMPS[name]
  return {name = name, surf = 0, h2 = 0, running = false,
          regen = (def and def.activate) and def.regen_h or 0}
end

------------------------------------------------------------------------------
-- Pumps
------------------------------------------------------------------------------

-- Speeds of a pump at a total pressure p, by gas, and the gas it cannot pump below.
-- Updates ps.running (ion pumps strike below `start` and trip above `trip`).
-- powered: whether it has electric power.
function V.pump_speeds(ps, p, powered)
  local def = V.PUMPS[ps.name]
  local S = {h2 = 0, h2o = 0, n2 = 0}
  if not def then return S, {} end

  if def.rough then
    -- Turbo pumping station: viscous roughing, then the turbo takes over below
    -- 1e-2 Torr. Between 1e-1 and 1e-2 the two blend.
    if not powered then return S, def.ult or {} end
    local w = 0
    if p < 1e-2 then w = 1 elseif p < 1e-1 then w = math.log(1e-1 / p, 10) end
    for s in pairs(S) do S[s] = (1 - w) * def.rough + w * def.mol[s] end
    return S, def.ult or {}
  end

  -- Capture pumps
  local passive_only = def.passive and not powered
  if not powered and not def.passive then ps.running = false; return S, {} end
  if ps.regen > 0 then return S, {} end
  if ps.running then
    if p > def.trip then ps.running = false end
  elseif p < def.start then
    ps.running = true
  end
  if not ps.running then return S, {} end
  for s in pairs(S) do
    local v = def.mol[s] or 0
    if def.cap then
      local key = s == "h2" and "h2" or "surf"
      local cap = def.cap[key]
      if cap then v = v * math.max(0, 1 - ps[key] / cap) end
    end
    if def.ion and not passive_only then v = v + def.ion end
    S[s] = v
  end
  return S, {}
end

-- After a step: load the pump with what it took, and start or advance a
-- regeneration. took: Torr L by gas. hours: vacuum time passed. Returns the power it
-- wants, kW, and gas it gives back (Torr L by gas) as a cryopump without power warms.
function V.pump_after(ps, took, hours, powered)
  local def = V.PUMPS[ps.name]
  if not def then return 0, nil end
  local kw = def.kw
  local released
  if def.cap then
    ps.surf = ps.surf + (took.h2o or 0) + (took.n2 or 0)
    ps.h2 = ps.h2 + (took.h2 or 0)
    if def.release_h and not powered and ps.surf > 0 then
      -- A cryopanel without its LN2 warms and sublimes its frost back into the tube.
      local f = math.min(1, hours / def.release_h)
      released = {h2o = ps.surf * f}
      ps.surf = ps.surf * (1 - f)
    end
    if ps.regen > 0 then
      if powered then
        ps.regen = math.max(0, ps.regen - hours)
        if ps.regen == 0 then ps.surf, ps.h2 = 0, 0 end
      end
      kw = def.regen_kw or kw
    elseif powered and ps.running then
      for key, cap in pairs(def.cap) do
        if ps[key] / cap > 1 - V.REGEN_BELOW then ps.regen = def.regen_h end
      end
    end
  end
  return kw, released
end

------------------------------------------------------------------------------
-- Outgassing
------------------------------------------------------------------------------

-- Gas load of a cell's walls, Torr L/s by gas.
-- geom: the envelope's V.geometry; opts: {q_h2 = hydrogen rate at 1 h, bakeout = bool}
function V.outgassing(cell, area, geom, opts)
  local t = math.max(1, cell.age)
  local t_water = t
  if opts.bakeout and t > V.BAKE_HOURS then t_water = t + V.BAKE_EQUIVALENT_HOURS end
  return {
    h2 = area * (opts.q_h2 or V.Q_H2_STANDARD) / math.sqrt(t),
    h2o = area * V.Q_H2O / t_water + geom.permeation * area / geom.tube_area,
    n2 = geom.leak * area / geom.tube_area,
  }
end

------------------------------------------------------------------------------
-- The solver
------------------------------------------------------------------------------

-- Solve a tridiagonal system in place: a (below), b (diagonal), c (above), d (rhs).
local function thomas(n, a, b, c, d, x)
  for i = 2, n do
    local m = a[i] / b[i - 1]
    b[i] = b[i] - m * c[i - 1]
    d[i] = d[i] - m * d[i - 1]
  end
  x[n] = d[n] / b[n]
  for i = n - 1, 1, -1 do x[i] = (d[i] - c[i] * x[i + 1]) / b[i] end
end

--[[
Advance a chain by `hours` of vacuum time.

chain: array of cells, each
  {state = {h2, h2o, n2, age}, volume = L, area = cm^2, link = factor on the tube's
   conductance to the next cell (1 between tiles, 2 into a chamber),
   pumps = {{ps = pump state, share = fraction of the pump in this cell, powered}},
   coated = true for a NEG-coated tube cell}
geom: the envelope's geometry, from V.geometry
opts: {q_h2, bakeout}

Returns per pump state, Torr L taken by gas (keyed by the ps table), and kW wanted.
]]
function V.step(chain, hours, geom, opts)
  local n = #chain
  if n == 0 then return {} end
  -- Viscous flow, at high pressure, spreads a vent in seconds; substep then, so the
  -- pump-down curve is followed. At high vacuum one step is exact enough.
  local worst = 0
  for i = 1, n do
    local st = chain[i].state
    local p = st.h2 + st.h2o + st.n2
    if p > worst then worst = p end
  end
  local steps = worst > 1e-3 and 8 or 1
  local dt = hours * 3600 / steps

  -- Outgassing does not change within an update: the walls age between updates.
  local Q = {h2 = {}, h2o = {}, n2 = {}}
  local pumped = {}            -- cells with pumps or coated walls
  for i = 1, n do
    local cell = chain[i]
    local q = V.outgassing(cell.state, cell.area, geom, opts)
    Q.h2[i], Q.h2o[i], Q.n2[i] = q.h2, q.h2o, q.n2
    if (cell.pumps and #cell.pumps > 0) or cell.coated then pumped[#pumped + 1] = i end
    local st = cell.state
    if cell.coated and (st.coat_s or 0) > 0.9 and st.h2 + st.h2o + st.n2 < V.NEG_REACTIVATE_BELOW then
      -- A saturated coating is heated for a day under vacuum, then pumps again.
      st.heat = (st.heat or 0) + hours
      if st.heat >= V.BAKE_HOURS then st.coat_s, st.coat_h, st.heat = 0, 0, 0 end
    end
  end
  local coat = {}
  for s, k in pairs(V.NEG_STICKING) do coat[s] = k * V.VBAR[s] * 100 / 4 / 1000 end -- L/s per cm^2

  local took = {}
  local a, b, c, d, x = {}, {}, {}, {}, {}
  local S = {h2 = {}, h2o = {}, n2 = {}}
  local U = {h2 = {}, h2o = {}, n2 = {}}
  local P, Cv, vt = {}, {}, {}
  for i = 1, n do vt[i] = chain[i].volume / dt end
  for _ = 1, steps do
    for i = 1, n do
      local st = chain[i].state
      P[i] = st.h2 + st.h2o + st.n2
    end
    -- Pump speeds at the current pressures.
    for _, i in ipairs(pumped) do
      local cell = chain[i]
      for _, s in ipairs(V.SPECIES) do S[s][i], U[s][i] = 0, 0 end
      for _, pm in ipairs(cell.pumps or {}) do
        local sp, ult = V.pump_speeds(pm.ps, P[i], pm.powered)
        pm.sp, pm.ult = sp, ult
        for s, v in pairs(sp) do
          local add = v * pm.share
          if add > 0 then
            -- Combine ultimate pressures weighted by speed.
            local si = S[s][i]
            U[s][i] = (U[s][i] * si + (ult[s] or 0) * add) / (si + add)
            S[s][i] = si + add
          end
        end
      end
      if cell.coated then
        local st = cell.state
        local free = math.max(0, 1 - (st.coat_s or 0))
        for s, k in pairs(coat) do
          local f = free
          if s == "h2" then f = f * math.max(0, 1 - (st.coat_h or 0)) end
          S[s][i] = S[s][i] + k * cell.area * f
        end
      end
    end
    -- Viscous conductances between cells, lagged at the current pressure (Picard).
    local CV = geom.c_visc
    for i = 1, n - 1 do Cv[i] = CV * (P[i] + P[i + 1]) / 2 * chain[i].link end
    for _, s in ipairs(V.SPECIES) do
      local cm, Ss, Us, Qs = geom.c_mol[s], S[s], U[s], Q[s]
      local prev = 0
      for i = 1, n do
        local cell = chain[i]
        local cr = 0
        if i < n then cr = cm * cell.link + Cv[i] end
        local si = Ss[i] or 0
        a[i], c[i] = -prev, -cr
        b[i] = vt[i] + prev + cr + si
        d[i] = vt[i] * cell.state[s] + Qs[i] + si * (Us[i] or 0)
        prev = cr
      end
      thomas(n, a, b, c, d, x)
      for i = 1, n do
        local p = x[i]
        if p < 0 then p = 0 end
        chain[i].state[s] = p
      end
      for _, i in ipairs(pumped) do
        local cell = chain[i]
        local p = cell.state[s]
        if cell.coated and p > 0 then
          local st = cell.state
          local free = math.max(0, 1 - (st.coat_s or 0))
          if s == "h2" then
            local sp = coat.h2 * cell.area * free * math.max(0, 1 - (st.coat_h or 0))
            st.coat_h = math.min(1, (st.coat_h or 0) + sp * p * dt / (V.NEG_CAP_H2 * cell.area))
          else
            local sp = coat[s] * cell.area * free
            st.coat_s = math.min(1, (st.coat_s or 0) + sp * p * dt / (V.NEG_CAP_SURF * cell.area))
          end
        end
        for _, pm in ipairs(chain[i].pumps or {}) do
          local net = p - (pm.ult[s] or 0)
          if net > 0 and pm.sp[s] > 0 then
            local t = took[pm.ps]
            if not t then t = {h2 = 0, h2o = 0, n2 = 0}; took[pm.ps] = t end
            t[s] = t[s] + pm.sp[s] * pm.share * net * dt
          end
        end
      end
    end
  end
  for i = 1, n do chain[i].state.age = chain[i].state.age + hours end
  return took
end

-- A closed gate valve (2.10) stops the flow between its cell and the one before it: it closes
-- when one side holds more than VALVE_CLOSE_TORR and a hundred times the other, and opens
-- once the two sides are pumped close enough together. Each cell keeps its open link in
-- link_base. Returns the valves that are closed.
V.VALVE_CLOSE_TORR = 0.1
function V.set_valves(cells)
  local closed = {}
  for _, c in ipairs(cells) do c.link = c.link_base or c.link end
  for i, c in ipairs(cells) do
    if c.kind == "valve" and i > 1 and i < #cells then
      local a, b = V.total(cells[i - 1].state), V.total(cells[i + 1].state)
      local hi, lo = math.max(a, b), math.min(a, b)
      if hi > V.VALVE_CLOSE_TORR and hi > 100 * math.max(lo, 1e-15) then
        cells[i - 1].link = 0
        closed[#closed + 1] = c
      end
    end
  end
  return closed
end

------------------------------------------------------------------------------
-- Layout: tiles to cells
------------------------------------------------------------------------------

-- The tube conducts so well that the pressure profile is smooth over hundreds of
-- metres, so plain tube tiles are merged into segments of up to K tiles, with K set
-- so a chain has at most about MAX_CELLS cells. Pump tiles and chambers stay cells of
-- their own, so a pump's well is resolved where it is deepest.
V.MAX_CELLS = 300

--[[
tiles: the chain in order, each {key = unique id, unit = entity unit number,
  kind = "chamber" | "tube" | "pump" | "valve", pump = pump entity unit (pump tiles), coated}.
geom: the envelope's geometry, from V.geometry.
Returns cells {first, last, m = tiles, kind, pump, volume, area, link}, where link
is the factor on one tile's conductance to the next cell: the inverse of the
distance between their centres in tiles. Chambers have no length.
]]
function V.segment(tiles, geom)
  local tubes = 0
  for _, t in ipairs(tiles) do if t.kind == "tube" then tubes = tubes + 1 end end
  local k = math.max(1, math.ceil(tubes / V.MAX_CELLS))
  local cells = {}
  local open
  local function flush()
    if open then cells[#cells + 1] = open; open = nil end
  end
  for j, t in ipairs(tiles) do
    if t.kind == "tube" then
      if open and (open.m >= k or open.coated ~= t.coated) then flush() end
      if not open then open = {first = j, last = j, m = 0, kind = "tube", coated = t.coated} end
      open.last, open.m = j, open.m + 1
    else
      flush()
      cells[#cells + 1] = {first = j, last = j, m = t.kind == "chamber" and 0 or 1, kind = t.kind,
                           pump = t.pump, coated = t.coated}
    end
  end
  flush()
  for i, c in ipairs(cells) do
    if c.kind == "chamber" then
      c.volume, c.area = geom.chamber_volume, geom.chamber_area
    elseif c.kind == "valve" then
      c.volume, c.area = geom.tube_volume, geom.tube_area
    elseif c.kind == "pump" then
      c.volume, c.area = geom.pump_volume, geom.pump_area
    else
      c.volume, c.area = geom.tube_volume * c.m, geom.tube_area * c.m
    end
    local nxt = cells[i + 1]
    if nxt then
      local dist = (c.m + nxt.m) / 2
      c.link = 1 / math.max(dist, 0.5)
    else
      c.link = 0
    end
  end
  return cells
end

--[[
Carry gas over from the previous layout. prev: {by_key = {[key] = {unit, kind, state}}}
from V.snapshot. A tile whose entity is new (a different unit number) holds air:
it was open to the atmosphere until it was built. The exception is one pump chamber
swapped for another: pump tees have gate valves, so the tube stays under vacuum
(standard practice; LIGO-M890001 IV.C puts valves at each station). Each cell's state is the volume
average of its tiles'. age_h: age for tiles never seen before, such as a demo built
already conditioned.
]]
function V.remap(prev, tiles, cells, age_h)
  local by_key = prev and prev.by_key or {}
  for _, c in ipairs(cells) do
    local sum = {h2 = 0, h2o = 0, n2 = 0, age = 0, coat_s = 0, coat_h = 0, heat = 0}
    for j = c.first, c.last do
      local t = tiles[j]
      local old = by_key[t.key]
      local kept = old and (old.unit == t.unit or (old.kind == "pump" and t.kind == "pump"))
      local st = kept and old.state or V.air_cell(0)
      if not old and age_h then st = V.air_cell(age_h) end
      for s in pairs(sum) do sum[s] = sum[s] + (st[s] or 0) end
    end
    local m = c.last - c.first + 1
    c.state = {}
    for s2, v in pairs(sum) do c.state[s2] = v / m end
  end
end

-- Bring a chain straight to the vacuum its pumps hold after age_h hours under vacuum,
-- as if it had been pumped down and conditioned that long: walls that old, getter
-- coatings activated, and each gas at its steady state between outgassing and the
-- pumps. The pumps in chain[i].pumps run, and are not loaded by the gas they take.
-- At high vacuum the slowest time constant is a few minutes of vacuum time (a cell's
-- volume over its pump speed, or diffusion between pumps), so a few day-long implicit
-- steps reach the steady state.
function V.condition(chain, age_h, geom, opts)
  for _, c in ipairs(chain) do
    local st = c.state
    st.h2, st.h2o, st.n2 = 0, 0, 0
    st.coat_s, st.coat_h, st.heat = 0, 0, 0
    st.age = age_h
  end
  for _ = 1, 4 do V.step(chain, 24, geom, opts) end
  for _, c in ipairs(chain) do c.state.age = age_h end
end

-- Per-tile record of a chain, for the next remap.
function V.snapshot(tiles, cells)
  local by_key = {}
  for _, c in ipairs(cells) do
    for j = c.first, c.last do
      local t = tiles[j]
      by_key[t.key] = {unit = t.unit, kind = t.kind, state = c.state}
    end
  end
  return {by_key = by_key}
end

------------------------------------------------------------------------------
-- Summaries
------------------------------------------------------------------------------

-- Mean partial pressures over cells i0..i1, weighted by their length in tiles: the
-- beam's column through them. Chambers have no length and do not count. Cells
-- without a length (plain chains in calibration) count one tile each.
function V.column(chain, i0, i1)
  local m = {h2 = 0, h2o = 0, n2 = 0}
  local k = 0
  for i = i0, i1 do
    local w = chain[i].m or 1
    for s in pairs(m) do m[s] = m[s] + chain[i].state[s] * w end
    k = k + w
  end
  if k > 0 then for s in pairs(m) do m[s] = m[s] / k end end
  return m
end

function V.sum(m) return m.h2 + m.h2o + m.n2 end

-- The gas that dominates a set of partial pressures.
function V.dominant(m)
  local best, bv = "h2", -1
  for _, s in ipairs(V.SPECIES) do if m[s] > bv then best, bv = s, m[s] end end
  return best
end

return V
