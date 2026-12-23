--[[
Noise sources: what each machine, train, explosion, and biter nest puts into the
ground. Pure functions, no game API.

A source's spectrum is a list of components, given as ground motion at G.R0 = 10 m:
  line      a Lorentzian spectral line of rms velocity v (m/s) and fractional width w
  smooth    a velocity PSD Sv(f) in (m/s)^2/Hz: flow, combustion, wheel-rail roughness
Velocity is the natural unit for vibration (ISO 20816 grades machines by rms
velocity, and FTA rail vibration criteria are velocity levels), and the spectrum is
converted to displacement, x = v / (2 pi f), only when rendered.

Amplitudes are anchored where the literature has a number and are marked "game
choice" where it does not. The physics of each shape is cited with it.

State (all optional):
  sprite   Hz, the period of the entity's working animation (data-final-fixes.lua)
  speed    speed ratio: crafting or mining speed over the prototype's base speed
  prod     productivity bonus, 0.5 = +50%
  power    energy consumption ratio, 1 + consumption bonus
  kw       base power in kW, for the generic profiles
  hardness mining time of the ore under a drill, 1 for iron
  evo      enemy evolution, 0 to 1
]]

local G = require("scripts.ground")

local S = {}

-- Mains and motors. The LIGO sites are on the 60 Hz North American grid, and its
-- harmonics are a familiar comb in their spectra.
S.F_LINE = 60
S.F_EM = 2 * S.F_LINE   -- magnetostriction and stator forces pulse twice a cycle
-- Induction motors turn just below synchronous speed, 120 f / poles rpm, by a slip
-- of about 1.7% at full load.
S.F_MOTOR4 = S.F_LINE / 2 * 0.983   -- 4 poles: 1770 rpm, 29.5 Hz
S.F_MOTOR6 = S.F_LINE / 3 * 0.983   -- 6 poles: 1180 rpm, 19.7 Hz
S.F_MOTOR2 = S.F_LINE * 0.983       -- 2 poles: 3540 rpm, 59.0 Hz
S.F_MAX_HARMONIC = 1000             -- harmonics above this are lost in the ground anyway

------------------------------------------------------------------------------
-- Components
------------------------------------------------------------------------------

local function line(c, f, v, w)
  if f > 0 and v > 0 then c[#c + 1] = {f = f, v = v, w = w or 0.003} end
end

-- Harmonics n = 1..n_max of f0 with v_n = v1 * n^-rolloff.
local function comb(c, f0, v1, rolloff, w, n_max)
  if f0 <= 0 then return end
  n_max = math.min(n_max or 60, math.floor(S.F_MAX_HARMONIC / f0))
  for n = 1, n_max do line(c, n * f0, v1 * n ^ -rolloff, w) end
end

-- A gear mesh at f_mesh, amplitude-modulated by the shaft rate f_mod: sidebands at
-- f_mesh +- k f_mod (Randall, Vibration-based Condition Monitoring, 2011, ch. 2).
local function mesh(c, f_mesh, v, f_mod, depth, w)
  line(c, f_mesh, v, w)
  if f_mod <= 0 then return end
  for k = 1, 3 do
    line(c, f_mesh + k * f_mod, v * depth / k, w)
    line(c, f_mesh - k * f_mod, v * depth / k, w)
  end
end

local function smooth(c, fn) c[#c + 1] = {fn = fn} end

-- Random impacts at mean rate `rate` (1/s), each moving the ground by J metres over
-- a pulse shorter than 1/f_c. Campbell's theorem gives the one-sided velocity PSD
-- 2 rate J^2 below the corner.
local function shot(c, rate, J, f_c)
  if rate <= 0 or J <= 0 then return end
  local level = 2 * rate * J * J
  smooth(c, function(f) return level / (1 + (f / f_c) ^ 2) end)
end

-- Displacement PSD on the grid, m^2/Hz at R0.
function S.render(c)
  local s = G.zeros()
  for _, k in ipairs(c) do
    if k.fn then
      G.add_smooth(s, function(f) return k.fn(f) / (2 * math.pi * f) ^ 2 end)
    else
      local x = k.v / (2 * math.pi * k.f)
      G.add_line(s, k.f, k.w * k.f, x * x)
    end
  end
  return s
end

-- Displacement PSD at one exact frequency.
function S.density(c, f)
  local d = 0
  for _, k in ipairs(c) do
    if k.fn then
      d = d + k.fn(f) / (2 * math.pi * f) ^ 2
    else
      local x = k.v / (2 * math.pi * k.f)
      d = d + G.line_density(f, k.f, k.w * k.f, x * x)
    end
  end
  return d
end

------------------------------------------------------------------------------
-- Deterministic randomness for the assembler tiers: the same machine gets the same
-- extra components in every save and on every multiplayer peer.
------------------------------------------------------------------------------

local function rng_for(name)
  local h = 5381
  for i = 1, #name do h = (h * 33 + name:byte(i)) % 2147483647 end
  local x = math.max(1, h)
  return function(lo, hi)
    x = (16807 * x) % 2147483647 -- Park and Miller's minimal standard generator
    return lo + (hi - lo) * x / 2147483647
  end
end

------------------------------------------------------------------------------
-- Machines
------------------------------------------------------------------------------

local P = {}

local function st(state, key, default)
  local v = state[key]
  if v == nil then return default end
  return v
end

-- Assembling machine 1. Its sprite turns a mechanism once a cycle (0.94 Hz). The
-- mechanism runs off a 4-pole motor through a reduction gearbox, so:
--   the motor at 29.5 Hz and the stator's 120 Hz hum, fixed by the grid;
--   the first gear mesh, 17 teeth on the motor shaft, with sidebands at the
--     mechanism rate where the output shaft modulates the mesh force;
--   the mechanism's own comb, rich in harmonics because it moves in jerks;
--   a little cycle-to-cycle jitter, as random impacts.
-- Speed speeds up the mechanism, not the motor: an induction motor's speed is set
-- by the grid. Productivity moves more material per cycle, so the mechanism's force
-- grows. Power draw (modules) scales the motor.
-- Amplitudes are a game choice, below ISO 20816 class I limits at the machine
-- (0.7 mm/s) by a foundation-to-ground loss of about 1e-3 at 10 m.
local function assembler_base(c, state, scale)
  local f_mech = st(state, "sprite", 0.94) * st(state, "speed", 1)
  local prod = 1 + st(state, "prod", 0)
  local motor = math.sqrt(st(state, "power", 1)) * scale
  line(c, S.F_MOTOR4, 1.0e-6 * motor, 0.002)
  line(c, 2 * S.F_MOTOR4, 3e-7 * motor, 0.002)
  line(c, S.F_EM, 4e-7 * motor, 0.001)
  mesh(c, 17 * S.F_MOTOR4, 6e-7 * motor, f_mech, 0.5, 0.002)
  comb(c, f_mech, 3e-6 * prod * scale, 1, 0.01)
  shot(c, f_mech, 5e-8 * prod * scale, 300)
  return f_mech, motor, prod
end

-- Assembling machines 2 and 3: machine 1, plus components drawn at random once per
-- machine, 6 to 12 dB below the motor line. Each tier keeps the tier below's extras,
-- so the family looks alike and grows more complex.
--   Tier 2: a second gear stage after the first (it turns with the mechanism, so it
--     speeds up with it), and a second motor a little off the first, which beats with
--     it as two real drives do.
--   Tier 3: a variable-frequency drive. Its PWM carrier, 2 to 4 kHz, puts a comb at the
--     carrier and its sidebands, and a servo loop adds a line that tracks the speed.
local function assembler_extras(c, tier, f_mech, motor, prod, speed)
  if tier >= 2 then
    local r = rng_for("assembling-machine-2")
    local db = function() return 10 ^ (-r(6, 12) / 20) end
    mesh(c, r(120, 260) * speed, 6e-7 * motor * db(), f_mech, 0.6, 0.003)
    line(c, S.F_MOTOR4 * (1 - r(0.004, 0.012)), 1.0e-6 * motor * db(), 0.002)
  end
  if tier >= 3 then
    local r = rng_for("assembling-machine-3")
    local db = function() return 10 ^ (-r(6, 12) / 20) end
    local carrier, drive = r(2000, 4000), S.F_MOTOR4
    local v = 1.0e-6 * motor * db()
    line(c, carrier, v, 0.001)
    line(c, carrier - 2 * drive, v * 0.6, 0.001)
    line(c, carrier + 2 * drive, v * 0.6, 0.001)
    line(c, 2 * carrier, v * 0.3, 0.001)
    line(c, r(40, 90) * speed, 1.0e-6 * prod * db(), 0.02)
  end
end

local ASSEMBLER_TIER = {["assembling-machine-1"] = 1, ["assembling-machine-2"] = 2, ["assembling-machine-3"] = 3}
-- Bigger machines shake harder: amplitude ~ (power)^(1/4), 77.5, 150, and 375 kW.
local ASSEMBLER_SCALE = {1, (150 / 77.5) ^ 0.25, (375 / 77.5) ^ 0.25}

function P.assembler(state)
  local c = {}
  local tier = ASSEMBLER_TIER[state.name] or 1
  local f_mech, motor, prod = assembler_base(c, state, ASSEMBLER_SCALE[tier])
  assembler_extras(c, tier, f_mech, motor, prod, st(state, "speed", 1))
  return c
end

-- Steam engine: a double-acting reciprocating engine, one crank turn per sprite cycle
-- (1.9 Hz, 112 rpm, a real mill-engine speed). Unbalanced reciprocating masses give
-- a primary force at 1x and a secondary at 2x the crank rate, and the steam admission
-- jerks give a long comb. The generator's stator hums at 120 Hz. Game choice:
-- 4e-5 m/s at 10 m, a large engine on a poor foundation.
P["steam-engine"] = function(state)
  local c = {}
  local f = st(state, "sprite", 1.875)
  comb(c, f, 4e-5, 1.2, 0.01)
  line(c, 2 * f, 3e-5, 0.01) -- the secondary unbalance adds to the 2x harmonic
  line(c, S.F_EM, 3e-6, 0.001)
  return c
end

-- Steam turbine: a 2-pole turbine-generator locked to the grid at 3600 rpm.
--   The rotor line at 60 Hz, with 2x (misalignment) and 3x, all as narrow as the
--     grid frequency is steady.
--   Blade passing: rows of 52 and 62 blades at 60 Hz, 3.1 and 3.7 kHz.
--   Broadband steam flow.
-- The sprite's 7.5 Hz is a stroboscopic view of the rotor and makes no sound.
-- ISO 20816-2 rates large turbine bearings good below about 3.8 mm/s; game choice of
-- 2e-5 m/s at 10 m in the ground.
P["steam-turbine"] = function(state)
  local c = {}
  line(c, S.F_LINE, 2e-5, 0.0005)
  line(c, 2 * S.F_LINE, 8e-6, 0.0005)
  line(c, 3 * S.F_LINE, 2.5e-6, 0.0005)
  line(c, 52 * S.F_LINE, 3e-6, 0.002)
  line(c, 62 * S.F_LINE, 2e-6, 0.002)
  smooth(c, function(f) return 2e-12 / (1 + (f / 400) ^ 2) end)
  return c
end

-- Pumpjack: a beam pump. One stroke per sprite cycle (0.75 Hz; real units run 5 to 15
-- strokes a minute). The horsehead and counterweights move several tonnes nearly
-- sinusoidally, so the stroke line is large and its harmonics fall fast. A 6-pole
-- motor drives the gearbox through V-belts, and the gearbox mesh is modulated by the
-- stroke. Pumpjacks run on variable-frequency drives to set the stroke rate, so
-- speed scales every line here, the motor's included.
function P.pumpjack(state)
  local c = {}
  local speed = st(state, "speed", 1)
  local f = st(state, "sprite", 0.75) * speed
  local prod = 1 + st(state, "prod", 0)
  comb(c, f, 2e-5 * prod, 2, 0.01, 30)
  line(c, S.F_MOTOR6 * speed, 3e-6, 0.003)
  mesh(c, 23 * S.F_MOTOR6 / 5 * speed, 2e-6, f, 0.6, 0.003)
  return c
end

-- Oil refinery: process pumps (2- and 4-pole), a reciprocating compressor at 300 rpm,
-- and fired heaters whose flames roar at low frequency and flicker at the sprite rate.
P["oil-refinery"] = function(state)
  local c = {}
  local speed, prod = st(state, "speed", 1), 1 + st(state, "prod", 0)
  local motor = math.sqrt(st(state, "power", 1))
  line(c, S.F_MOTOR2, 4e-6 * motor, 0.002)
  line(c, S.F_MOTOR4, 3e-6 * motor, 0.002)
  comb(c, 5 * speed, 6e-6 * prod, 1, 0.01, 40)
  line(c, st(state, "sprite", 1.125) * speed, 4e-6 * prod, 0.2)
  smooth(c, function(f) return 4e-12 * prod / (1 + (f / 15) ^ 2) end)
  return c
end

-- Chemical plant: an agitated vessel. The agitator turns once a sprite cycle (2.5 Hz)
-- with 4 blades, so a blade-pass line at 10 Hz, broadened by turbulence. Its gearbox
-- mesh is modulated by the agitator shaft. Plus a transfer pump and fluid noise.
P["chemical-plant"] = function(state)
  local c = {}
  local f = st(state, "sprite", 2.5) * st(state, "speed", 1)
  local prod = 1 + st(state, "prod", 0)
  local motor = math.sqrt(st(state, "power", 1))
  comb(c, f, 1e-6 * prod, 1.5, 0.02)
  line(c, 4 * f, 2e-6 * prod, 0.03)
  line(c, S.F_MOTOR4, 1.5e-6 * motor, 0.002)
  mesh(c, 19 * S.F_MOTOR4, 8e-7 * motor, f, 0.5, 0.002)
  line(c, S.F_MOTOR2, 1e-6 * motor, 0.002)
  smooth(c, function(fr) return 5e-13 * prod / (1 + (fr / 50) ^ 2) end)
  return c
end

-- Electric mining drill: a 4-pole motor, a rotary cutting head (the sprite's 4.8 Hz)
-- with 8 picks, so a tooth-pass line at 38 Hz widened by the rock, and a crushing
-- roller at half the head's rate with 4 lobes. Each piece of rock that breaks is an
-- impact: a Poisson stream at a rate set by the mining speed, each impact as large as
-- the ore is hard (mining time 1 for iron, 2 for uranium).
P["electric-drill"] = function(state)
  local c = {}
  local speed = st(state, "speed", 1)
  local f = st(state, "sprite", 4.8) * speed
  local prod = 1 + st(state, "prod", 0)
  local motor = math.sqrt(st(state, "power", 1))
  line(c, S.F_MOTOR4, 2e-6 * motor, 0.002)
  line(c, S.F_EM, 4e-7 * motor, 0.001)
  line(c, 8 * f, 3e-6 * prod, 0.04)
  line(c, 16 * f, 1.5e-6 * prod, 0.04)
  line(c, 2 * f, 2e-6 * prod, 0.05) -- roller at f/2, 4 lobes
  shot(c, 20 * speed, 1.5e-7 * prod * st(state, "hardness", 1), 250)
  return c
end

-- Burner mining drill: a single-cylinder four-stroke engine at 1200 rpm (20 Hz crank).
-- It fires once every two turns, at 10 Hz, and no two cycles burn alike, so its
-- spectrum shows half orders (0.5x, 1.5x, 2.5x) beside the whole ones, which is the
-- signature of a four-stroke engine. Lines are broad (3%) because combustion jitters,
-- and combustion adds a broadband floor. An engine's rpm follows its load, so speed
-- scales these lines too. The sprite moves back and forth once a cycle: a percussive
-- drill, whose blows go straight into the ground, so a comb rich in harmonics.
P["burner-drill"] = function(state)
  local c = {}
  local speed = st(state, "speed", 1)
  local crank = 20 * speed
  local prod = 1 + st(state, "prod", 0)
  local orders = {[0.5] = 1.2e-5, [1] = 8e-6, [1.5] = 4e-6, [2] = 5e-6, [2.5] = 1.5e-6, [3] = 2e-6}
  for _, o in ipairs({0.5, 1, 1.5, 2, 2.5, 3}) do line(c, o * crank, orders[o], 0.03) end
  smooth(c, function(f) return 3e-12 / (1 + (f / 100) ^ 2) end)
  local blow = st(state, "sprite", 0.94) * speed
  comb(c, blow, 5e-6 * prod, 0.5, 0.02, 150)
  shot(c, blow, 4e-7 * prod, 400)
  return c
end

-- Anything else with an electric motor: electric furnaces, centrifuges, pumps,
-- silos while building, modded machines. A motor line and stator hum scaled with
-- power, and the sprite's mechanism comb.
local function power_scale(state)
  return math.sqrt(math.max(st(state, "kw", 100), 1) / 100) * math.sqrt(st(state, "power", 1))
end

P["generic-electric"] = function(state)
  local c = {}
  local a = power_scale(state)
  local prod = 1 + st(state, "prod", 0)
  line(c, S.F_MOTOR4, 1e-6 * a, 0.002)
  line(c, S.F_EM, 3e-7 * a, 0.001)
  if state.sprite then comb(c, state.sprite * st(state, "speed", 1), 1e-6 * a * prod, 1, 0.01, 40) end
  return c
end

-- Lab: a thunderstorm under glass. What a lab does is fiction: here, it discharges a
-- high-voltage supply through the science packs and reads the result in the arcs. It
-- has no motor and no gears, so it is the one electric machine with no 29.5 Hz line.
--   Flashes. The sprite's dome lights up about 6 times a cycle, 3.6 times a second,
--     at random moments like the flashes of a storm.
--   Strokes. A lightning flash is not one stroke but typically 3 to 5, about 60 ms
--     apart, down the same channel (Rakov and Uman, Lightning: Physics and Effects,
--     2003, ch. 4). Strokes in one flash are correlated, so they add in amplitude
--     below about 3 Hz, and give a broad hump at 1 / 60 ms = 17 Hz and its double.
--     For n strokes with independent gamma-distributed gaps, whose characteristic
--     function is phi, a flash has n + 2 Re sum_m (n - m) phi^m times one stroke's
--     energy. The supply recharges at a steady rate, so the gaps vary by only 20%
--     (game choice; nature's vary more).
--   Thunder. Each stroke's shock wave kicks the floor. Its corner is at
--     0.63 c sqrt(P0 / E) for E joules a metre of channel (Few, J. Geophys. Res. 74,
--     6926, 1969): 60 kW over 14 strokes a second and 2 m of arc is 2 kJ/m, so
--     1.5 kHz, a crack where natural lightning rumbles.
--   Schumann resonances. Lightning rings the cavity between a planet's surface and
--     its ionosphere, at 7.8, 14.3, 20.8, 27.3, and 33.8 Hz on Earth with Q of about 5.
--     LIGO worries about them as magnetic noise shared by distant detectors (Thrane,
--     Christensen, and Schofield, Phys. Rev. D 87, 123009, 2013). That a lab rings
--     Nauvis's cavity, and shakes the ground with it, is fiction.
--   Supply. A transformer and rectifier hum at 120 Hz and its harmonics.
-- Research speed makes flashes more frequent, so it raises the storm's level and
-- moves nothing in frequency, unlike a mechanism. Productivity makes each stroke
-- stronger, and power draw scales the supply. Amplitudes are a game choice.
S.LAB_FLASHES_PER_CYCLE = 6
S.LAB_STROKES, S.LAB_STROKE_GAP, S.LAB_GAP_SHAPE = 4, 0.06, 25 -- shape k: spread 1/sqrt(k)
S.LAB_CORNER = 1500
S.SCHUMANN = {{7.83, 1}, {14.3, 0.8}, {20.8, 0.65}, {27.3, 0.5}, {33.8, 0.4}}

-- Energy spectrum of a flash over that of one stroke: n^2 at low f, n at high f.
local function flash_factor(f)
  local n, k = S.LAB_STROKES, S.LAB_GAP_SHAPE
  local x = 2 * math.pi * f * S.LAB_STROKE_GAP / k
  local sum = n
  for m = 1, n - 1 do
    sum = sum + 2 * (n - m) * (1 + x * x) ^ (-k * m / 2) * math.cos(k * m * math.atan(x))
  end
  return sum
end

P.lab = function(state)
  local c = {}
  local size = math.sqrt(math.max(st(state, "kw", 60), 1) / 60)
  local speed, prod = st(state, "speed", 1), 1 + st(state, "prod", 0)
  local rate = S.LAB_FLASHES_PER_CYCLE * st(state, "sprite", 0.606) * speed
  local J = 6e-8 * size * prod
  local level = 2 * rate * J * J -- Campbell's theorem, as in shot()
  smooth(c, function(f) return level * flash_factor(f) / (1 + (f / S.LAB_CORNER) ^ 2) end)
  for _, mode in ipairs(S.SCHUMANN) do
    line(c, mode[1], 1.2e-6 * mode[2] * size * prod * math.sqrt(speed), 0.1) -- half-width f / 2Q
  end
  comb(c, S.F_EM, 6e-7 * size * math.sqrt(st(state, "power", 1)), 1, 0.001, 8)
  return c
end

-- Burners: boilers, stone and steel furnaces. Combustion roar, broadband and low, with
-- the flame's flicker at the sprite rate.
P["generic-burner"] = function(state)
  local c = {}
  local a = power_scale(state)
  smooth(c, function(f) return 1e-12 * a * a / (1 + (f / 30) ^ 2) end)
  if state.sprite then line(c, state.sprite * st(state, "speed", 1), 2e-6 * a, 0.2) end
  return c
end

------------------------------------------------------------------------------
-- Biter nests: speculative biology
--
-- A spawner is alive, so its spectrum is everything a machine's is not: broad,
-- drifting, and inharmonic.
--   Heartbeat. A double "lub-dub" beat at the sprite's 1.5 Hz pulsation, slowing as
--     the creatures grow. The second beat follows the first by 0.3 of a period, which
--     puts a notch pattern of |cos(0.3 pi n)| on the harmonics. The harmonics are
--     stretched, f_n = n f (1 + 0.02 n), like a stiff string, and 15% wide.
--   Seismic call. Elephants talk through the ground at 10 to 20 Hz (O'Connell-Rodwell
--     et al., J. Acoust. Soc. Am. 108, 3066, 2000); so, here, do biters, lower and
--     louder as evolution grows them.
--   Breathing. A slow, large heave at 0.3 Hz, below the band, that reaches it through
--     scattered light.
-- The runtime multiplies all of this by agitation, which grows with the pollution the
-- nest absorbs, and by the chorus of neighbouring nests (scripts/environment.lua).
------------------------------------------------------------------------------

function P.nest(state)
  local c = {}
  local evo = st(state, "evo", 0)
  local f = st(state, "sprite", 1.54) * (1 - 0.3 * evo)
  for n = 1, 30 do
    local beat = 2 * math.abs(math.cos(0.3 * math.pi * n))
    line(c, n * f * (1 + 0.02 * n), 4e-6 * n ^ -0.8 * beat, 0.15)
  end
  line(c, 18 * (1 - 0.4 * evo), 6e-6 * (1 + 3 * evo), 0.25)
  line(c, 0.3, 3e-6 * (1 + evo), 0.3)
  return c
end

-- Worms: buried, so no heartbeat reaches the surface, only their call.
function P.worm(state)
  local c = {}
  local evo = st(state, "evo", 0)
  line(c, 25 * (1 - 0.3 * evo), 2e-6 * (1 + 3 * evo), 0.25)
  return c
end

------------------------------------------------------------------------------
-- Trains. Each carriage is a source of its own, so a long train is spread along the
-- track. v is in m/s; at 1 m a tile, Factorio's speedometer reads the same.
--   Wheel-rail roughness and the P2 resonance of the unsprung mass on the track,
--     broadband to about 100 Hz. Amplitude grows with speed, 20 log(v) in the
--     FTA Transit Noise and Vibration Impact Assessment Manual (2018), and with axle
--     load. Level: locomotive-hauled trains at 50 mph give about 80 VdB (2.5e-4 m/s)
--     at 15 m (FTA fig. 6-4), shared out over the carriages near the receiver.
--   Moving loads: each carriage, bogie, and axle presses the track down as it passes,
--     so lines at v / L for car length L, bogie spacing, and axle spacing (2 m).
--   Sleepers: the rail is supported every 0.6 m, so a line at v / 0.6 m, 37 Hz at
--     80 km/h. It sweeps with speed, so an accelerating train draws a chirp
--     (Thompson, Railway Noise and Vibration, 2009, ch. 12).
--   The locomotive's diesel: 16 cylinders, four-stroke, firing 8 times a crank turn,
--     from 200 rpm idle to 900 rpm at full throttle.
------------------------------------------------------------------------------

S.TRAIN_V_REF = 22.4   -- m/s, 50 mph, the FTA reference speed
S.TRAIN_M_REF = 50     -- t, a carriage of reference axle load

function S.carriage(state)
  local c = {}
  local v = math.abs(st(state, "v", 0))
  if v < 0.1 then return c end
  local sv = v / S.TRAIN_V_REF
  local load = st(state, "mass", S.TRAIN_M_REF) / S.TRAIN_M_REF
  local a = sv * math.sqrt(load)
  smooth(c, function(f)
    local band = (f / 8) ^ 2 / (1 + (f / 8) ^ 2) / (1 + (f / 100) ^ 4)
    return 1.25e-10 * a * a * band
  end)
  line(c, 70, 5e-5 * a, 0.35) -- P2 resonance
  local car = st(state, "length", 7)
  comb(c, v / car, 4e-5 * a, 1, 0.05, 12)
  line(c, v / st(state, "joint", 4), 2e-5 * a, 0.05)
  line(c, v / 2, 1.5e-5 * a, 0.05)
  line(c, v / 0.6, 1e-5 * a, 0.03)
  line(c, 2 * v / 0.6, 4e-6 * a, 0.03)
  if state.loco then
    local throttle = math.max(0, math.min(1, st(state, "throttle", 0.5)))
    local crank = (200 + 700 * throttle) / 60
    local level = 0.3 + 0.7 * throttle
    line(c, 8 * crank, 2e-5 * level, 0.02)
    line(c, 16 * crank, 8e-6 * level, 0.02)
    line(c, crank, 5e-6 * level, 0.02)
    line(c, 0.5 * crank, 3e-6 * level, 0.02)
  end
  return c
end

------------------------------------------------------------------------------
-- Transients: explosions and rocket launches. The detector's curve is a power
-- spectral density, so a transient is counted as its energy spread over the update
-- window, decaying as its coda rings down: a glitch.
------------------------------------------------------------------------------

S.EXPLOSION_K, S.EXPLOSION_BETA = 1.14, 1.6 -- m/s, scaled-distance law
S.PPV_CAP = 1.0                               -- m/s; closer is not ground vibration

-- Peak particle velocity at R0 and corner frequency of an explosion of W kg TNT.
-- Scaled distance: PPV = K (R / sqrt(W))^-beta, with K = 1140 mm/s and beta = 1.6
-- typical of surface blasting (Siskind et al., USBM RI 8507, 1980; Dowding, Blast
-- Vibration Monitoring and Control, 1985). Corner: cube-root scaling,
-- f_c ~ W^(-1/3) (Mueller and Murphy, BSSA 61, 1675, 1971), 200 Hz for 1 kg, which
-- puts 1 kt at 2 Hz.
function S.explosion_source(kg)
  kg = math.max(kg, 1e-3)
  local ppv = math.min(S.PPV_CAP, S.EXPLOSION_K * (G.R0 / math.sqrt(kg)) ^ -S.EXPLOSION_BETA)
  return ppv, 200 * kg ^ (-1 / 3)
end

-- A band-pass velocity shape peaking at f_c, (f/f_c)^2 / (1 + (f/f_c)^4), whose
-- integral over all f is pi / (2 sqrt 2) f_c.
local HUMP_AREA = math.pi / (2 * math.sqrt(2))

local function hump(c, f_c, v_rms)
  local level = v_rms * v_rms / (HUMP_AREA * f_c)
  smooth(c, function(f)
    local x = f / f_c
    return level * x * x / (1 + x ^ 4)
  end)
end

-- The ground motion an explosion leaves in one update window of `window` seconds:
-- energy integral of v^2 over the pulse (about PPV^2 times 1.5 cycles), spread over
-- the window.
function S.explosion(kg, window)
  local ppv, f_c = S.explosion_source(kg)
  local energy = ppv * ppv * 1.5 / f_c
  local c = {}
  hump(c, f_c, math.sqrt(energy / window))
  return c, ppv, f_c
end

-- A rocket launch: jet noise couples into the ground as air-to-ground Rayleigh waves,
-- broadband around 20 Hz. Game choice: 5 mm/s rms at 10 m at full thrust. `level`
-- follows the launch sequence, from engine start to the rocket climbing away.
S.LAUNCH_V, S.LAUNCH_F = 5e-3, 20
function S.launch(level)
  local c = {}
  hump(c, S.LAUNCH_F, S.LAUNCH_V * level)
  return c
end

------------------------------------------------------------------------------

-- Turbo pumping station (scripts/vacuum.lua): a turbomolecular pump backed by a
-- mechanical roughing pump. The roughing pump's 4-pole motor and its vanes, four a
-- revolution, give a strong low comb; the turbo's rotor, at about 30,000 rpm for a
-- 2000 L/s pump (500 Hz; e.g. Pfeiffer HiPace 2300 data), gives a fine line with its
-- second harmonic, small on magnetic bearings. LIGO runs them only to pump down
-- (LIGO-M890001: "then the noisy pumps can be turned off"). Amplitudes are a game
-- choice, at the level of a small motor-driven machine.
P["turbo-pump"] = function(state)
  local c = {}
  comb(c, S.F_MOTOR4, 3e-6, 1.2, 0.003, 12)
  line(c, 4 * S.F_MOTOR4, 2e-6, 0.005)
  line(c, S.F_EM, 5e-7, 0.001)
  line(c, 500, 4e-7, 0.0005)
  line(c, 1000, 1.5e-7, 0.0005)
  smooth(c, function(f) return 2e-13 / (1 + (f / 200) ^ 2) end)
  return c
end

-- The prototype's turbo pump: the same machine at a fiftieth of the speed, on the floor
-- beside the chamber. Its amplitude, a hundredth of the station's, is a game choice.
P["bench-turbo"] = function(state)
  local c = {}
  comb(c, S.F_MOTOR4, 3e-8, 1.2, 0.003, 12)
  line(c, 4 * S.F_MOTOR4, 2e-8, 0.005)
  line(c, S.F_EM, 5e-9, 0.001)
  line(c, 1000, 4e-9, 0.0005)
  smooth(c, function(f) return 2e-17 / (1 + (f / 200) ^ 2) end)
  return c
end

S.PROFILES = P

-- The component list for a profile, or nil.
function S.components(kind, state)
  local fn = P[kind]
  return fn and fn(state or {})
end

return S
