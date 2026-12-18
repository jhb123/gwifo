--[[
Frequency-dependent noise model. Pure functions, no game API, so it also runs
under plain Lua for calibration (see tests/noise_calibration.lua).

Each term returns a displacement-like amplitude spectral density in game units.
Strain noise is the quadrature sum divided by the mean arm length in tiles.
Multiplying by STRAIN_SCALE gives a strain in 1/sqrt(Hz) that is comparable with
published curves. One tile stands for 20 m, so 200 tiles is a 4 km LIGO arm.

The shapes follow Weiss (1972) section 5 and the noise budgets in figures 1, 3,
4, and 6 of LIGO-T2300411.
]]

local N = {}

N.TERMS = {
  "shot", "radiation", "seismic", "newtonian", "suspension",
  "coating", "gas", "frequency", "scatter",
}

N.COLORS = {
  shot = {0.55, 0.35, 1.0},
  radiation = {0.85, 0.45, 1.0},
  seismic = {0.6, 0.4, 0.2},
  newtonian = {0.2, 0.75, 0.3},
  suspension = {0.2, 0.6, 1.0},
  coating = {1.0, 0.25, 0.25},
  gas = {1.0, 0.85, 0.2},
  frequency = {0.3, 0.9, 0.9},
  scatter = {1.0, 0.55, 0.1},
  total = {1, 1, 1},
}

-- Frequency grid: 5 Hz to 5 kHz, 10 points per decade.
N.F_MIN, N.F_MAX, N.PER_DECADE = 5, 5000, 10
N.FREQS = {}
do
  local decades = math.log(N.F_MAX / N.F_MIN, 10)
  for i = 0, math.floor(decades * N.PER_DECADE + 0.5) do
    N.FREQS[#N.FREQS + 1] = N.F_MIN * 10 ^ (i / N.PER_DECADE)
  end
end

N.STRAIN_SCALE = 2.6e-18     -- game strain index to 1/sqrt(Hz)
N.RANGE_SCALE = 0.002984     -- game range to Mpc: Advanced LIGO at 200 tiles gives 173 Mpc
local MIRROR_R = 0.995       -- delay-line mirror reflectivity, Weiss section 5.1
local POLE_CONSTANT = 2.39e6 -- cavity pole (Hz) times arm tiles times optical gain:
                             -- 42 Hz for a 200-tile arm with finesse 446
local BS_POWER_LIMIT = 500   -- W on the beam splitter without thermal compensation
local PI_POWER_LIMIT = 1e6   -- W in each arm without parametric instability dampers

-- Optical gain: passes for delay lines, 2F/pi for Fabry-Perot arm cavities.
local function optical_gain(p)
  if p.finesse > 0 then return 2 * p.finesse / math.pi end
  local b = p.passes
  return b * math.exp(-b * (1 - MIRROR_R) / 2)
end

-- Derived optical quantities for a detector.
-- p: parameters from techtree.detector_params; c: the built configuration
-- {length, mismatch, stages, laser_fraction, pressure}.
function N.optics(p, c)
  local o = {}
  o.gain = optical_gain(p)
  o.bs_power = p.laser_watts * c.laser_fraction * p.recycling
  if not p.tcs then o.bs_power = math.min(o.bs_power, BS_POWER_LIMIT) end
  o.arm_power = o.bs_power / 2 * o.gain
  o.pole = POLE_CONSTANT / (c.length * o.gain)
  o.pi_unstable = (not p.pi_damping) and o.arm_power > PI_POWER_LIMIT
  return o
end

-- Amplitude factors from squeezing on shot noise and radiation-pressure noise.
local function squeeze_factors(p)
  if p.squeeze_db <= 0 then return 1, 1 end
  local a = 10 ^ (-p.squeeze_db / 20)
  if p.squeeze_fd then return a, a end -- a filter cavity rotates the squeezing angle
  return a, 1 / a                      -- otherwise radiation pressure gets worse
end

-- All noise terms at frequency f.
function N.terms_at(f, p, c, o)
  local t = {}
  local sqz_shot, sqz_rp = squeeze_factors(p)
  local pole = math.sqrt(1 + (f / o.pole) ^ 2)
  local qe_power = math.max(1e-9, p.readout_eff * o.bs_power)

  -- Weiss 5.1: shot noise, dx^2 ~ 1 / (eta P b^2 e^{-b(1-R)}), rising above the cavity pole.
  t.shot = 6.0 / (o.gain * math.sqrt(qe_power / 0.25)) * pole * sqz_shot
  -- Weiss 5.4: radiation-pressure noise, ~ sqrt(P_arm) / (m f^2).
  t.radiation = 2e-4 * o.gain * math.sqrt(math.max(o.bs_power, 1e-9) / 0.5)
    / (p.mass * f * f) / pole * sqz_rp
  -- Weiss 5.5: ground motion ~ 1/f^2, each suspension stage adds (f0/f)^2 with f0 = 1 Hz.
  t.seismic = 6e8 * p.ground / (f * f) * (1 / (f * f)) ^ c.stages
  -- Weiss 5.8 and T2300411 INS-1.6: Newtonian noise ~ 1/f^4, untouched by isolation.
  t.newtonian = 5.0 * p.nn / f ^ 4
  -- Weiss 5.3: suspension thermal noise ~ f^-2.5, lower for heavier, colder masses.
  t.suspension = 4e-3 * p.susp * math.sqrt(p.temperature / 300) * math.sqrt(10 / p.mass)
    * (10 / f) ^ 2.5
  -- T2300411 INS-3: coating Brownian noise ~ f^-0.5.
  t.coating = 1.5e-4 * p.coating * math.sqrt(p.temperature / 300) * (100 / f) ^ 0.5
  -- Weiss 5.6 and T2300411 figure 3: residual gas, flat, ~ sqrt(pressure).
  t.gas = 1e-4 * math.sqrt(c.pressure / 1e-8)
  -- Weiss 5.2: laser frequency noise through unequal arms. Perfect symmetry is not possible.
  t.frequency = 40 * math.max(c.mismatch, 0.0005) * p.freq
  -- T2300411 INS-2.2: scattered light, a low-frequency shelf that grows with power.
  t.scatter = 2e-4 * p.scatter * math.sqrt(o.arm_power / 1e5) * (20 / f) ^ 2
  return t
end

-- The full curve: per-term arrays and the total strain index at each frequency.
function N.curve(p, c)
  local o = N.optics(p, c)
  local out = {freqs = N.FREQS, terms = {}, total = {}, optics = o}
  for _, k in ipairs(N.TERMS) do out.terms[k] = {} end
  for i, f in ipairs(N.FREQS) do
    local t = N.terms_at(f, p, c, o)
    local sum = 0
    for _, k in ipairs(N.TERMS) do
      local h = t[k] / c.length
      out.terms[k][i] = h
      sum = sum + h * h
    end
    out.total[i] = math.sqrt(sum)
  end
  return out
end

-- Inspiral range, proportional to sqrt(integral of f^(-7/3) / h(f)^2 df).
function N.range(curve)
  local step = math.log(10) / N.PER_DECADE
  local sum = 0
  for i, f in ipairs(curve.freqs) do
    local h = curve.total[i]
    sum = sum + f ^ (-7 / 3) / (h * h) * f * step
  end
  return math.sqrt(sum) * N.RANGE_SCALE
end

-- Which term is largest where the detector is most sensitive.
function N.limiting_term(curve)
  local best_i, best = 1, math.huge
  for i, h in ipairs(curve.total) do
    local w = h * curve.freqs[i] ^ (7 / 6) -- weight by the inspiral integrand
    if w < best then best, best_i = w, i end
  end
  local top, top_v = nil, -1
  for _, k in ipairs(N.TERMS) do
    if curve.terms[k][best_i] > top_v then top, top_v = k, curve.terms[k][best_i] end
  end
  return top, curve.freqs[best_i]
end

return N
