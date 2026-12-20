--[[
Ground: how vibration travels from a source in the factory to a test mass.
Pure functions, no game API, so it also runs under plain Lua (tests/environment_calibration.lua).

Distances are in metres at Factorio's own scale, 1 tile = 1 m (the scale of its
entity sizes and train speedometer). Only the strain uses 1 tile = 20 m.

Transfer function, displacement at distance r over displacement at R0:

  T(r, f) = (R0 / r)^(1/2) * exp(-pi f r / (Q v))

The power law is the geometric spreading of surface (Rayleigh) waves, which carry
most cultural noise and dominate Newtonian noise at the LIGO sites (LIGO-T2300411
INS-1.6; Harms, Living Rev. Relativ. 22, 6, 2019). The exponential is anelastic
damping: a wave loses 2 pi / Q of its energy per cycle, and there are f r / v
cycles over the path (Aki and Richards, Quantitative Seismology, sec. 5.5).

Spectra here are power spectral densities, m^2/Hz, on an extended grid that
starts at 0.1 Hz: below the detector band, ground motion still matters through
scattered light (scripts/noise.lua).
]]

local N = require("scripts.noise")

local G = {}

G.R0 = 10                 -- m, the distance at which source spectra are given
G.R_MIN = 1               -- m; closer than this the source is not a point
G.R_MAX = 3000            -- m; beyond this even 0.1 Hz motion is lost in the site's
G.V_RAYLEIGH = 275        -- m/s; Rayleigh waves travel at a few hundred m/s in the
                          -- sediments at the LIGO sites (Harms 2019, sec. 3.3)
G.Q = 25                  -- near-surface sediments: Q of 10 to 50
G.CROSS_COUPLING = 0.01   -- power floor of the projection on an arm: no suspension
                          -- is free of cross-coupling between directions (Weiss 5.5)

-- Extended grid: the detector grid, continued down to 0.1 Hz at the same spacing.
-- FREQS[k + OFFSET] = N.FREQS[k].
G.OFFSET = math.floor(N.PER_DECADE * math.log(N.F_MIN / 0.1, 10) + 0.5)
G.FREQS, G.LO, G.HI = {}, {}, {}
do
  local half = 10 ^ (0.5 / N.PER_DECADE)
  for k = 1, G.OFFSET + #N.FREQS do
    local f = N.F_MIN * 10 ^ ((k - 1 - G.OFFSET) / N.PER_DECADE)
    G.FREQS[k], G.LO[k], G.HI[k] = f, f / half, f * half
  end
end
G.NK = #G.FREQS
-- Last grid point below 10 Hz: the band whose motion drives scattered-light fringe wrapping.
G.K_LOW = 1
for k, f in ipairs(G.FREQS) do if f < 10 then G.K_LOW = k end end

function G.transfer2(r, f)
  r = math.max(r, G.R_MIN)
  return (G.R0 / r) * math.exp(-2 * math.pi * f * r / (G.Q * G.V_RAYLEIGH))
end

-- Distance buckets, log-spaced, so that sources can be summed per bucket and the
-- transfer function computed once per bucket. 12 buckets a decade keep each within
-- 10% in distance.
G.PER_DECADE_R = 12
G.NB = math.ceil(G.PER_DECADE_R * math.log(G.R_MAX / G.R_MIN, 10)) + 1

function G.bucket(r)
  r = math.max(r, G.R_MIN)
  return math.min(G.NB, math.floor(G.PER_DECADE_R * math.log(r / G.R_MIN, 10) + 0.5) + 1)
end

function G.bucket_distance(b)
  return G.R_MIN * 10 ^ ((b - 1) / G.PER_DECADE_R)
end

-- T2[b][k]: power transfer from R0 to the centre of bucket b, at grid frequency k.
G.T2 = {}
for b = 1, G.NB do
  local row, r = {}, G.bucket_distance(b)
  for k = 1, G.NK do row[k] = G.transfer2(r, G.FREQS[k]) end
  G.T2[b] = row
end

------------------------------------------------------------------------------
-- Spectrum building. A spectrum is an array of PSD per grid point, m^2/Hz.
------------------------------------------------------------------------------

function G.zeros()
  local s = {}
  for k = 1, G.NK do s[k] = 0 end
  return s
end

-- A Lorentzian line of total mean-square displacement `power` (m^2), centre f0 and
-- half-width hw, integrated exactly over each bin and spread over the bin's width.
-- Exact integration conserves power whatever the grid spacing.
function G.add_line(s, f0, hw, power)
  if power <= 0 or f0 <= 0 then return end
  hw = math.max(hw, 1e-3)
  -- Bins within 30 half-widths take 98% of the power; skip the rest of the grid.
  local lo_f, hi_f = f0 - 30 * hw, f0 + 30 * hw
  local scale = power / math.pi
  for k = 1, G.NK do
    local a, b = G.LO[k], G.HI[k]
    if b > lo_f and a < hi_f then
      local p = scale * (math.atan((b - f0) / hw) - math.atan((a - f0) / hw))
      s[k] = s[k] + p / (b - a)
    end
  end
end

-- PSD of the same line at one exact frequency.
function G.line_density(f, f0, hw, power)
  hw = math.max(hw, 1e-3)
  local d = (f - f0) / hw
  return power / (math.pi * hw * (1 + d * d))
end

-- A smooth spectrum: fn(f) gives the PSD in m^2/Hz.
function G.add_smooth(s, fn)
  for k = 1, G.NK do s[k] = s[k] + fn(G.FREQS[k]) end
end

-- Velocity rms (m/s) of a displacement PSD from the bottom of the grid to 10 Hz.
function G.velocity_rms(s)
  local sum = 0
  for k = 1, G.K_LOW do
    local w = 2 * math.pi * G.FREQS[k]
    sum = sum + s[k] * w * w * (G.HI[k] - G.LO[k])
  end
  return math.sqrt(sum)
end

------------------------------------------------------------------------------
-- Summing sources at a detector
------------------------------------------------------------------------------

-- An accumulator for nst stations: ground PSD at the test masses projected on the
-- arms and summed over stations (d), each station's unprojected PSD below 10 Hz for
-- scattered light (low), the PSD at one probe frequency, and each contributor's
-- in-band power.
function G.new_acc(nst)
  local acc = {d = G.zeros(), probe = 0, low = {}, shares = {}}
  for i = 1, nst do acc.low[i] = G.zeros() end
  return acc
end

-- Add spectrum `spec` = {psd = grid PSD at R0, probe = PSD at the probe frequency f_probe}
-- from distance bucket b: with power weight wd (projected on the arms) to the detector,
-- and with wlow (unprojected) to station st's low band.
function G.accumulate(acc, spec, b, wd, wlow, st, label, f_probe)
  local t2 = G.T2[b]
  local psd = spec.psd
  local d = acc.d
  local share = 0
  for k = 1, G.NK do
    local x = wd * psd[k] * t2[k]
    d[k] = d[k] + x
    if k > G.OFFSET then share = share + x end
  end
  if wlow > 0 then
    local low = acc.low[st]
    for k = 1, G.K_LOW do low[k] = low[k] + wlow * psd[k] * t2[k] end
  end
  if spec.probe and spec.probe > 0 then
    acc.probe = acc.probe + wd * spec.probe * G.transfer2(G.bucket_distance(b), f_probe or N.F_MIN)
  end
  if label then acc.shares[label] = (acc.shares[label] or 0) + share end
end

-- c.env for noise.lua: amplitude spectral densities in game units on the detector
-- grid, the worst station's low-band rms velocity, the probe, and the five loudest
-- contributors with their share of in-band power. gravity: displacement PSD (m^2/Hz)
-- on the detector grid, or nil.
function G.to_env(acc, gravity, f_probe)
  local unit = N.METRES_PER_UNIT
  local env = {ground = {}, gravity = {}, v_rms = 0}
  for i = 1, #N.FREQS do
    env.ground[i] = math.sqrt(acc.d[i + G.OFFSET]) / unit
    env.gravity[i] = gravity and math.sqrt(gravity[i]) / unit or 0
  end
  for _, low in ipairs(acc.low) do env.v_rms = math.max(env.v_rms, G.velocity_rms(low)) end
  env.probe = {f = f_probe or N.F_MIN, ground = math.sqrt(acc.probe) / unit, gravity = 0}
  local total, list = 0, {}
  for label, p in pairs(acc.shares) do
    total = total + p
    list[#list + 1] = {label = label, p = p}
  end
  table.sort(list, function(a, b)
    if a.p ~= b.p then return a.p > b.p end
    return a.label < b.label
  end)
  env.top = {}
  for i = 1, math.min(5, #list) do
    if total > 0 then env.top[i] = {label = list[i].label, share = list[i].p / total} end
  end
  return env
end

------------------------------------------------------------------------------
-- Geometry
------------------------------------------------------------------------------

-- Power projection of horizontal ground motion from a source at `src` onto the arm
-- length measured at a station. Rayleigh motion is radial, along the unit vector u
-- from source to station.
--   End station on arm a: the test mass moves u.a along the beam.
--   Vertex: both input masses sit in one chamber and move together, so the
--   differential arm length moves by u.a1 - u.a2. A source on the diagonal between
--   the arms cancels: the interferometer rejects common-mode motion.
-- arms: list of unit vectors; one for an end station, two for the vertex.
function G.projection2(src, station, arms)
  local dx, dy = station.x - src.x, station.y - src.y
  local r = math.sqrt(dx * dx + dy * dy)
  local c
  if r < 1e-6 then
    c = 0.5 -- directly beneath: average over directions
  elseif #arms == 1 then
    c = (dx * arms[1].x + dy * arms[1].y) / r
  else
    c = ((dx * arms[1].x + dy * arms[1].y) - (dx * arms[2].x + dy * arms[2].y)) / r
  end
  return math.max(c * c, G.CROSS_COUPLING), r
end

return G
