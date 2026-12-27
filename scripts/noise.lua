--[[
Frequency-dependent noise model. Pure functions, no game API, so it also runs
under plain Lua for calibration (see tests/noise_calibration.lua).

Each term returns a displacement-like amplitude spectral density in game units.
Strain noise is the quadrature sum divided by the mean arm length in tiles.
Multiplying by STRAIN_SCALE gives a strain in 1/sqrt(Hz) that is comparable with
published curves. One tile stands for 20 m, so 200 tiles is a 4 km LIGO arm.

The shapes follow Weiss (1972) section 5 and the noise budgets in figures 1, 3,
4, and 6 of LIGO-T2300411.

The factory's own noise (scripts/environment.lua) arrives as c.env, ground motion
already propagated to the test masses. It enters along the three real paths:
through the isolation stack (env_seismic), through gravity, bypassing isolation
(env_newtonian), and through scattered light (scatter). Without c.env the curve is
exactly the site-only curve.
]]

local N = {}

-- The arm length in a configuration, c.length, is in kilometre-class tiles of this many
-- metres, whatever the detector's own scale (shared/detectors.lua).
N.LENGTH_UNIT_M = 20

N.TERMS = {
  "shot", "radiation", "seismic", "newtonian", "suspension",
  "coating", "gas", "gas_damping", "frequency", "scatter", "env_seismic", "env_newtonian",
}

N.COLORS = {
  shot = {0.55, 0.35, 1.0},
  radiation = {0.85, 0.45, 1.0},
  seismic = {0.6, 0.4, 0.2},
  newtonian = {0.2, 0.75, 0.3},
  suspension = {0.2, 0.6, 1.0},
  coating = {1.0, 0.25, 0.25},
  gas = {1.0, 0.85, 0.2},
  gas_damping = {0.75, 0.65, 0.35},
  frequency = {0.3, 0.9, 0.9},
  scatter = {1.0, 0.55, 0.1},
  env_seismic = {0.95, 0.75, 0.55},
  env_newtonian = {0.6, 1.0, 0.45},
  total = {1, 1, 1},
  sql = {0.75, 0.75, 0.8},
}

-- Frequency grid: 1 Hz to 10 kHz, of which the noise plot shows up to 5 kHz, 30 points per decade, fine enough
-- that the factory's spectral lines show as spikes. Its points are 5 Hz times a power of
-- 10^(1/30), so that 5 Hz and 5 kHz lie on it. The range and the limiting term count only
-- the band from BAND_MIN to BAND_MAX, the grid the game was calibrated on; below it the ground
-- swamps every detector, and above it the inspiral has merged.
N.PER_DECADE = 30
N.BAND_MIN, N.BAND_MAX = 5, 5000
N.F_MIN = N.BAND_MIN * 10 ^ (-21 / N.PER_DECADE)  -- 0.998 Hz
N.F_MAX = N.BAND_MAX * 10 ^ (9 / N.PER_DECADE)    -- 9976 Hz
N.FREQS = {}
for i = -21, 90 + 9 do N.FREQS[#N.FREQS + 1] = N.BAND_MIN * 10 ^ (i / N.PER_DECADE) end
-- The indices of the band's first and last points in N.FREQS.
N.BAND_FIRST, N.BAND_LAST = 22, 22 + 90

N.STRAIN_SCALE = 2.6e-18     -- game strain index to 1/sqrt(Hz)
N.RANGE_SCALE = 0.003055     -- game range to Mpc: Advanced LIGO at 200 tiles gives 173 Mpc
-- Game displacement unit in metres. A strain index h over an arm of L tiles is a
-- displacement h*L game units, and a strain h*STRAIN_SCALE over L*20 m, so one unit
-- is STRAIN_SCALE*20 m. The site's ground motion, 6e8/f^2 units, is then 3.1e-8/f^2
-- m/sqrt(Hz): 3e-10 m/sqrt(Hz) at 10 Hz, a quiet surface site (Weiss 5.5 quotes
-- 5e-9/f^2 for a deep mine and an order of magnitude more at the surface).
N.METRES_PER_UNIT = N.STRAIN_SCALE * N.LENGTH_UNIT_M
N.SITE_GROUND = 6e8          -- site ground motion is SITE_GROUND/f^2 game units
-- Newtonian coupling, test-mass displacement per ground displacement, times f^2.
-- Rayleigh-wave gravity perturbations give x_m/x_g = 2 pi G rho gamma / (2 pi f)^2,
-- about 1e-8/f^2 for rho = 1800 kg/m^3 (Harms, Living Rev. Relativ. 22, 6, 2019,
-- eq. 85). Weiss 5.8's cruder sphere model gives 1e-7/f^2. The site term below uses
-- 5/f^4 = (SITE_GROUND/f^2) * K_NN/f^2, so the factory couples exactly as the site does.
N.K_NN = 5 / N.SITE_GROUND
N.WAVELENGTH_REF = 1.064e-6  -- m; scattered light is calibrated at the Nd:YAG wavelength
-- The Crab pulsar (NP 0532) radiates at twice its 30.2 Hz rotation of 1972.
N.CRAB_FREQ = 60.4
-- Integrating 1/h^2 for this long detects it (game choice): ten minutes for a 4 km
-- detector with the prototype era's technology.
N.CRAB_THRESHOLD = 9e11
local POLE_CONSTANT = 2.39e6 -- cavity pole (Hz) times arm tiles times optical gain:
                             -- 42 Hz for a 200-tile arm with finesse 446
local BS_POWER_LIMIT = 500   -- W on the beam splitter without thermal compensation
local PI_POWER_LIMIT = 1e6   -- W in each arm without parametric instability dampers

-- Optical gain: passes for delay lines, 2F/pi for Fabry-Perot arm cavities.
local function optical_gain(p)
  if p.finesse > 0 then return 2 * p.finesse / math.pi end
  local b = p.passes
  return b * math.exp(-b * (1 - p.mirror_r) / 2)
end

-- Advanced LIGO's signal-recycling mirror transmits 32.5 % of the power (pygwinc's aLIGO
-- budget, Optics.SRM.Transmittance), which resonant sideband extraction (2.25) uses.
N.RSE_SRM_TRANSMISSION = 0.325

--[[
How much a signal-recycling mirror changes the band of the arms, the ratio of the signal's
bandwidth to the arm cavity's, gamma_s / gamma. Buonanno and Chen (Phys. Rev. D 64, 042006,
2001, eqs. 2.20 to 2.26) give the quantum noise of a signal-recycled interferometer. Tuned,
it takes the form of a conventional interferometer's (Kimble et al., Phys. Rev. D 65,
022002, 2001) with the arm's half-bandwidth gamma replaced by gamma_s, at the same power
stored in the arms. With rho the mirror's amplitude reflectivity, resonant sideband
extraction (phi = pi/2) widens the band, gamma_s = gamma (1 + rho) / (1 - rho), 10.2 times
for Advanced LIGO, and signal recycling (phi = 0) narrows it by the same form with -rho:
p.signal_recycling is that narrowing.
]]
local function signal_band(p)
  if p.rse then
    local rho = math.sqrt(1 - N.RSE_SRM_TRANSMISSION)
    return (1 + rho) / (1 - rho)
  end
  return 1 / math.max(1, p.signal_recycling)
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
  o.band = signal_band(p)
  -- The arms' pole, and the signal's, which a signal-recycling mirror moves.
  o.arm_pole = POLE_CONSTANT / (c.length * o.gain)
  o.pole = o.arm_pole * o.band
  o.pi_unstable = (not p.pi_damping) and o.arm_power > PI_POWER_LIMIT
  return o
end

-- Heterodyne readout (1.11) adds the vacuum noise at twice the modulation frequency, which
-- raises the shot noise by sqrt(3/2) in amplitude over DC or homodyne readout for sinusoidal
-- modulation with balanced sidebands (Buonanno, Chen & Mavalvala, Phys. Rev. D 67, 122005,
-- 2003; Hild et al., Class. Quantum Grav. 26, 055012, 2009, measure between sqrt(1.5) and
-- sqrt(2) on GEO600, depending on the balance of the sidebands).
N.COOLER_LINE = 3e-6
N.HETERODYNE_PENALTY = math.sqrt(1.5)

local HBAR = 1.054571817e-34   -- J s
local K_B = 1.380649e-23        -- J/K
local G_EARTH = 9.81            -- m/s^2

--[[
Suspension thermal noise. Each test mass hangs from a last stage of length PENDULUM_LENGTH,
whose motion dies away through a loss angle phi that is the same at every frequency
(structural damping). The fluctuation-dissipation theorem then gives each mass a
displacement x^2 = 4 k T w0^2 phi / (m w ((w0^2 - w^2)^2 + w0^4 phi^2)), with w0^2 = g / l
(Saulson, Phys. Rev. D 42, 2437, 1990, eq. 21), which falls as f^-2.5 above the pendulum's
resonance. A wire's own loss is diluted by the pendulum, which stores most of its energy in
gravity, not in the bending wire (Gonzalez and Saulson, J. Acoust. Soc. Am. 96, 207, 1994).
For steel wire, phi = 2e-4 (pygwinc's C70Steel) diluted by sqrt(T E I) / (m g l) = 1.5e-3 for
initial LIGO's 10.7 kg masses on two 0.31 mm wires 0.45 m long, gives 3e-7.
p.susp scales it: 0.0014 for Advanced LIGO's tapered fused silica fibres puts the term within
4 % of the horizontal fibre noise in pygwinc's aLIGO budget from 10 Hz to 100 Hz, and 0.00015
for Voyager's silicon at 123 K within 1 % of its budget from 20 Hz to 50 Hz. The model leaves
out the upper stages' vertical resonances near 10 Hz and the violin modes above 300 Hz.
]]
N.PENDULUM_LENGTH = 0.6         -- m: Advanced LIGO's final stage (pygwinc, 0.59 m)
N.PENDULUM_LOSS_STEEL = 3e-7    -- loss angle of a test mass hung on a loop of steel wire
local C_LIGHT = 299792458       -- m/s

-- Displacement of one test mass from the thermal noise of its last stage, in m/sqrt(Hz).
function N.suspension_thermal(f, p)
  local w0sq = G_EARTH / N.PENDULUM_LENGTH
  local w = 2 * math.pi * f
  local phi = N.PENDULUM_LOSS_STEEL * p.susp
  local x2 = 4 * K_B * p.temperature * w0sq * phi / (p.mass * w * ((w0sq - w * w) ^ 2 + w0sq * w0sq * phi * phi))
  return math.sqrt(x2)
end

-- Each seismic isolation stage is a pendulum, which passes ground motion below its resonance
-- f0, amplifies it Q times at f0, and falls as (f0/f)^2 above (Weiss 5.5; Saulson,
-- "Fundamentals of Interferometric Gravitational Wave Detectors", 1994, ch. 11):
-- |H| = f0^2 / sqrt((f0^2 - f^2)^2 + (f0 f / Q)^2). Stages in series multiply. Every stage
-- here rings at N.STAGE_F0, and local damping (1.26) lowers p.stage_q from 30 to 3.
N.STAGE_F0 = 1   -- Hz
function N.pendulum_tf(f, f0, q)
  return f0 * f0 / math.sqrt((f0 * f0 - f * f) ^ 2 + (f0 * f / q) ^ 2)
end
function N.isolation(f, p, stages)
  return N.pendulum_tf(f, N.STAGE_F0, p.stage_q or 30) ^ stages
end

-- The standard quantum limit for strain, h_SQL = sqrt(8 hbar / (m Omega^2 L^2)), with m the
-- mass of each test mass and L the arm length (Buonanno and Chen, eq. 2.12), as a strain
-- index. It is the lowest quantum noise that shot noise and radiation pressure can make
-- together at one frequency, whatever the power, the finesse or the recycling.
function N.sql(f, p, c)
  local L = c.length * N.LENGTH_UNIT_M
  return math.sqrt(8 * HBAR / (p.mass * (2 * math.pi * f) ^ 2 * L * L)) / N.STRAIN_SCALE
end


-- Amplitude factors from squeezing on shot noise and radiation-pressure noise. Squeezing
-- lowers the noise of one quadrature of the light and raises the other's (Caves & Schumaker
-- 1985). Light the readout loses, 1 - readout_eff, is replaced by ordinary vacuum, so a
-- variance V squeezed at the source reaches the photodetector as eta V + (1 - eta)
-- (Vahlbruch et al. 2016): 10 dB with 10 % loss is 7 dB. Without a filter cavity the player
-- chooses the squeezing angle (1.30), c.squeeze_angle in radians: at 0 the phase quadrature
-- is squeezed and shot noise falls, at pi/2 the amplitude quadrature is, and radiation
-- pressure falls instead.
local function squeeze_factors(p, c)
  if p.squeeze_db <= 0 then return 1, 1 end
  local eta = math.max(0, math.min(1, p.readout_eff))
  local v = 10 ^ (-p.squeeze_db / 10)
  local squeezed, anti = eta * v + (1 - eta), eta / v + (1 - eta)
  if p.squeeze_fd then return math.sqrt(squeezed), math.sqrt(squeezed) end -- a filter cavity rotates the angle
  local theta = p.squeeze_angle and c.squeeze_angle or 0
  local cs, sn = math.cos(theta) ^ 2, math.sin(theta) ^ 2
  return math.sqrt(squeezed * cs + anti * sn), math.sqrt(squeezed * sn + anti * cs)
end

-- How the shot noise follows frequency. Broadband, it rises above the signal's pole. A
-- detuned signal-recycling mirror (1.20) moves the peak to c.sr_freq and narrows it by
-- c.sr_q, which lowers the noise power at the peak by as much: the product of peak
-- sensitivity and bandwidth is fixed by the light stored in the interferometer (Mizuno, PhD
-- thesis, 1995).
local function shot_response(f, p, c, o)
  local q, fd = 1, 0
  if p.sr_detuning and (p.rse or p.signal_recycling > 1) then
    q, fd = math.max(1, c.sr_q or 1), math.max(0, c.sr_freq or 0)
  end
  local width = o.pole / q
  return math.sqrt(1 + ((f - fd) / width) ^ 2) / math.sqrt(q)
end

--[[
Shot noise for strain with a perfect photodetector and no squeezing, in 1/sqrt(Hz). At low
frequency a Michelson with light P on its beam splitter reads h = sqrt(hbar c lambda /
(4 pi P)) / (G L), with G its optical gain: the passes of a delay line, or 2F/pi for
Fabry-Perot arms, for which this is the low-frequency limit of Kimble et al. eq. 2.13 and
Buonanno and Chen eq. 2.20. A signal band gamma_s scales the noise power by gamma_s / gamma
and sets the pole where it rises, h^2 = hbar c (gamma_s^2 + Omega^2) / (4 omega_0 P_arm L
gamma_s) for Fabry-Perot arms.
]]
local function shot_strain(f, p, c, o)
  local L = c.length * N.LENGTH_UNIT_M
  local lambda = p.wavelength or N.WAVELENGTH_REF
  local P = math.max(o.bs_power, 1e-9)
  return math.sqrt(HBAR * C_LIGHT * lambda / (4 * math.pi * P)) / (o.gain * L) * math.sqrt(o.band)
    * shot_response(f, p, c, o)
end

------------------------------------------------------------------------------
-- Residual gas
------------------------------------------------------------------------------

-- The gas a configuration sees: c.gas, mean partial pressures (Torr) along the two
-- arms, and c.chamber_gas, in the test-mass chambers. Without them, c.pressure is
-- hydrogen everywhere, the dominant gas of a baked steel tube (M890001 IV.D.2).
local function arm_gas(c)
  return c.gas or {h2 = c.pressure or 0, h2o = 0, n2 = 0}
end
local function chamber_gas(c)
  return c.chamber_gas or arm_gas(c)
end

-- Per gas: polarisability (cm^3), mean thermal speed (cm/s), molecular mass (kg).
N.GASES = {
  h2 = {alpha = 0.80e-24, vbar = 1.774e5, mass = 2.016 * 1.66054e-27},
  h2o = {alpha = 1.45e-24, vbar = 0.5935e5, mass = 18.015 * 1.66054e-27},
  n2 = {alpha = 1.74e-24, vbar = 0.4762e5, mass = 28.013 * 1.66054e-27},
}
local KT = 1.380649e-23 * 300          -- J
local TORR = 133.322                    -- Pa

--[[
Forward scattering by residual gas molecules crossing the beam: as they come and go,
the column's refractive index fluctuates. LIGO-M890001 appendix B, eq. B.35, for a
beam of the minimum radius an arm of length L allows:

  h(f) = 2^(5/2) pi^(5/4) alpha rho^(1/2) / (b^(1/2) vbar^(1/2) lambda^(1/4) L^(3/4))
         * exp(-sqrt(2 pi) f (lambda L)^(1/2) / vbar)        (CGS units)

with alpha the polarisability, rho the number density, vbar the mean thermal speed,
lambda the wavelength, and b the number of beams (passes of a delay line; 1 for a
Fabry-Perot arm). Gases add in power. For Advanced LIGO (4 km, 1064 nm) with 1e-9
Torr of hydrogen it is 1.6e-25 /sqrt(Hz), flat in band; the cut-off, where molecules
cross the beam in one period, is above 10 kHz.
]]
function N.gas_phase(f, p, c)
  local gas = arm_gas(c)
  local L = c.length * N.LENGTH_UNIT_M * 100          -- cm
  local lambda = (p.wavelength or N.WAVELENGTH_REF) * 100
  local b = p.finesse > 0 and 1 or math.max(1, p.passes)
  local k = 2 ^ 2.5 * math.pi ^ 1.25 / (math.sqrt(b) * lambda ^ 0.25 * L ^ 0.75)
  local h2 = 0
  for s, g in pairs(N.GASES) do
    local ps = gas[s] or 0
    if ps > 0 then
      local rho = ps * TORR / KT * 1e-6               -- cm^-3
      local h = k * g.alpha * math.sqrt(rho / g.vbar)
        * math.exp(-math.sqrt(2 * math.pi) * f * math.sqrt(lambda * L) / g.vbar)
      h2 = h2 + h * h
    end
  end
  -- Strain to game units: h * L_tiles / STRAIN_SCALE.
  return math.sqrt(h2) * c.length / N.STRAIN_SCALE
end

--[[
Gas damping: molecules striking a test mass give it a random force, the
fluctuation that goes with their viscous drag. In free molecular flow the one-sided
force PSD on a body of area A is (Cavalleri et al., Phys. Rev. Lett. 103, 140601, 2009)

  S_F = (1 + pi/8) p A sqrt(512 m kT / pi)

per gas of molecular mass m. The reaction mass a few mm behind each Advanced LIGO
test mass confines the gas and enhances this several-fold (Dolesi et al., Phys. Rev. D
84, 063007, 2011). GAP_FACTOR would carry that; it is 1, the free-molecular result,
because with the enhancement the milestone detectors (A+, Voyager) fall short of their
design ranges at the reference pressures (game choice). Displacement x = sqrt(S_F) / (M (2 pi f)^2); four independent masses give a
strain 2 x / L. The area scales with the mass: 0.18 m^2 for a 40 kg mirror.
]]
N.GAP_FACTOR = 1
function N.gas_damping(f, p, c)
  local gas = chamber_gas(c)
  local area = 0.18 * (p.mass / 40) ^ (2 / 3)
  local sf = 0
  for s, g in pairs(N.GASES) do
    local ps = gas[s] or 0
    if ps > 0 then
      sf = sf + (1 + math.pi / 8) * ps * TORR * area * math.sqrt(512 * g.mass * KT / math.pi)
    end
  end
  local x = math.sqrt(sf * N.GAP_FACTOR) / (p.mass * (2 * math.pi * f) ^ 2)   -- m/sqrt(Hz)
  return 2 * x / N.METRES_PER_UNIT
end

-- T2300411 INS-2.2: the strength of scattered light, which grows with power.
function N.scatter_amplitude(p, o)
  local amp = 2e-4 * p.scatter * math.sqrt(o.arm_power / 1e5)
  -- A delay line's spots sit side by side on its mirrors, and light scattered from one spot
  -- into the path of another recombines with the beam: the more passes, the more of it
  -- (Billing et al. 1979; one reason LIGO chose Fabry-Perot cavities).
  if p.finesse <= 0 and p.passes > 1 then amp = amp * math.sqrt(p.passes) end
  return amp
end

-- The three terms that depend on the factory: env_seismic, env_newtonian and scatter. g is
-- its ground displacement in game units at f, already summed over the test masses with each
-- one's projection on its arm, grav the direct pull of moving masses as a displacement, and
-- v_rms the ground's velocity below 10 Hz in m/s.
function N.factory_terms(f, p, isolation, scatter_amp, g, grav, v_rms)
  local scatter = scatter_amp * (20 / f) ^ 2   -- a low-frequency shelf
  if v_rms > 0 then
    -- Fringe wrapping (Ottaway, Fritschel and Waldman, Opt. Express 20, 8329, 2012):
    -- light scattered off a surface moving at velocity v gets a phase that wraps at
    -- up to f_cut = 2 v / lambda, so low-frequency ground motion from the factory
    -- reaches far into the band. A longer wavelength wraps less often but each wrap
    -- is a larger displacement.
    local lambda = p.wavelength or N.WAVELENGTH_REF
    local f_cut = 2 * math.sqrt(2) * v_rms / lambda
    local shelf = math.sqrt(20 / f_cut) / (1 + (f / f_cut) ^ 4) * (lambda / N.WAVELENGTH_REF)
    scatter = math.sqrt(scatter ^ 2 + (scatter_amp * shelf) ^ 2)
  end
  return g * p.ground * isolation, (g * N.K_NN / (f * f) + grav) * p.nn, scatter
end

-- All noise terms at frequency f.
-- i, if given, is the index of f in N.FREQS, where c.env has its values.
function N.terms_at(f, p, c, o, i)
  local t = {}
  local sqz_shot, sqz_rp = squeeze_factors(p, c)

  -- Shot noise (Weiss 5.1; Kimble et al. 2001; Buonanno and Chen 2001), raised by the light
  -- the photodetector loses, 1 - readout_eff. Junk light (p.junk_light, a share of the local
  -- oscillator) adds its own shot noise, which the squeezing does not lower: the variances add.
  local shot0 = shot_strain(f, p, c, o)
  local junk = p.readout ~= "rf" and (p.junk_light or 0) or 0
  -- Each term here is a displacement in game units, a strain index times the arm's length,
  -- which N.curve divides by the length.
  local per_strain = c.length / N.STRAIN_SCALE
  t.shot = shot0 / math.sqrt(math.max(p.readout_eff, 1e-3)) * math.sqrt(sqz_shot * sqz_shot + junk) * per_strain
  if p.readout == "rf" then t.shot = t.shot * N.HETERODYNE_PENALTY end
  -- Radiation-pressure noise (Weiss 5.4). Coherent light's shot noise and radiation pressure
  -- multiply to h_SQL^2 / 2 at every frequency (Kimble et al. eq. 2.15, h^2 = h_SQL^2 (1/K +
  -- K) / 2), so it follows from the shot noise with a perfect photodetector.
  local sql = N.sql(f, p, c) * N.STRAIN_SCALE
  t.radiation = sql * sql / (2 * shot0) * sqz_rp * per_strain
  -- Balanced homodyne readout (2.32) chooses the readout angle. Reading a little of the
  -- amplitude quadrature with the phase, at c.readout_angle radians from it, adds a copy of
  -- the shot noise that is correlated with the radiation-pressure noise and cancels it where
  -- the two match (Kimble et al., Phys. Rev. D 65, 022002, 2001, variational readout): the
  -- quantum noise s^2 (1 + cot^2) - 2 r s cot + r^2 is s^2 + (r - s tan(angle))^2.
  if p.readout == "bhd" and (c.readout_angle or 0) ~= 0 then
    t.radiation = math.abs(t.radiation - t.shot * math.tan(c.readout_angle))
  end
  -- Weiss 5.5: ground motion ~ 1/f^2, filtered by each isolation stage in turn.
  local isolation = N.isolation(f, p, c.stages)
  t.seismic = N.SITE_GROUND * p.ground / (f * f) * isolation
  -- A cryocooler's pulse tube shakes the mass it cools through its heat links, round the
  -- isolation, until K.4's vibration-free coolers: a vibration that falls steeply above
  -- 10 Hz (game choice, after the 1 Hz line and harmonics of Tomaru et al. 2004).
  if c.cooler_vibration then t.seismic = t.seismic + N.COOLER_LINE * c.cooler_vibration * (10 / f) ^ 4 end
  -- Weiss 5.8 and T2300411 INS-1.6: Newtonian noise ~ 1/f^4, untouched by isolation.
  t.newtonian = 5.0 * p.nn / f ^ 4
  -- Suspension thermal noise of the four test masses, each with its own last stage, in strain:
  -- h = 2 x / L. Weiss 5.3; Saulson 1990.
  t.suspension = N.suspension_thermal(f, p) * 2 / (c.length * N.LENGTH_UNIT_M) * per_strain
  -- T2300411 INS-3: coating Brownian noise ~ f^-0.5.
  t.coating = 1.5e-4 * p.coating * math.sqrt(p.temperature / 300) * (100 / f) ^ 0.5
  -- Residual gas in the beam tubes (LIGO-M890001 appendix B, eq. B.35) and gas
  -- damping of the test masses in their chambers (Cavalleri et al.; Dolesi et al.).
  t.gas = N.gas_phase(f, p, c)
  t.gas_damping = N.gas_damping(f, p, c)
  -- Weiss 5.2: laser frequency noise through unequal arms. Perfect symmetry is not possible.
  -- The input mode cleaner (1.15) strips the laser's jitter and its higher-order modes.
  t.frequency = 40 * math.max(c.mismatch, 0.0005) * p.freq * p.mode_cleaner
  -- The factory's share, by the index of f on the grid or, for narrow-band searches, from a
  -- probe that holds the same two numbers at one exact frequency.
  local env = c.env
  local g, grav = 0, 0
  if env then
    if i then
      g, grav = env.ground[i] or 0, env.gravity[i] or 0
    elseif env.probe and math.abs(env.probe.f - f) < 1e-9 then
      g, grav = env.probe.ground, env.probe.gravity
    end
  end
  t.env_seismic, t.env_newtonian, t.scatter =
    N.factory_terms(f, p, isolation, N.scatter_amplitude(p, o), g, grav, env and env.v_rms or 0)
  return t
end

-- The full curve: per-term arrays and the total strain index at each frequency.
function N.curve(p, c)
  local o = N.optics(p, c)
  local out = {freqs = N.FREQS, terms = {}, total = {}, optics = o, sql = {}}
  for _, k in ipairs(N.TERMS) do out.terms[k] = {} end
  for i, f in ipairs(N.FREQS) do
    out.sql[i] = N.sql(f, p, c)
    local t = N.terms_at(f, p, c, o, i)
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

-- Total strain index at one exact frequency, for narrow-band searches (the Crab
-- pulsar). The factory counts through c.env.probe, evaluated at exactly f, so a
-- spectral line 0.4 Hz away does not count as it would in a grid bin.
function N.total_at(f, p, c, o)
  local t = N.terms_at(f, p, c, o or N.optics(p, c))
  local sum = 0
  for _, k in ipairs(N.TERMS) do sum = sum + (t[k] / c.length) ^ 2 end
  return math.sqrt(sum)
end

-- Inspiral range, proportional to sqrt(integral of f^(-7/3) / h(f)^2 df).
function N.range(curve)
  local step = math.log(10) / N.PER_DECADE
  local sum = 0
  for i = N.BAND_FIRST, N.BAND_LAST do
    local f, h = curve.freqs[i], curve.total[i]
    sum = sum + f ^ (-7 / 3) / (h * h) * f * step
  end
  return math.sqrt(sum) * N.RANGE_SCALE
end

-- The range a detector would have with another factory round it, for the parameters and
-- configuration that gave `curve`: a function of c.env, or of nil for a silent factory. Only the
-- factory's terms are worked out again for each, so many can be tried.
function N.range_by_env(curve, p, c)
  local amp, rest, isolation = N.scatter_amplitude(p, curve.optics), {}, {}
  for i = N.BAND_FIRST, N.BAND_LAST do
    local sum = 0
    for _, k in ipairs(N.TERMS) do
      if k ~= "env_seismic" and k ~= "env_newtonian" and k ~= "scatter" then sum = sum + curve.terms[k][i] ^ 2 end
    end
    rest[i], isolation[i] = sum, N.isolation(curve.freqs[i], p, c.stages)
  end
  return function(env)
    local other = {freqs = curve.freqs, total = {}}
    for i = N.BAND_FIRST, N.BAND_LAST do
      local a, b, s = N.factory_terms(curve.freqs[i], p, isolation[i], amp, env and env.ground[i] or 0,
                                      env and env.gravity[i] or 0, env and env.v_rms or 0)
      other.total[i] = math.sqrt(rest[i] + (a * a + b * b + s * s) / (c.length * c.length))
    end
    return N.range(other)
  end
end

-- Which term is largest where the detector is most sensitive.
function N.limiting_term(curve)
  local best_i, best = N.BAND_FIRST, math.huge
  for i = N.BAND_FIRST, N.BAND_LAST do
    local h = curve.total[i]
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
