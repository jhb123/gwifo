--[[
The detector array: what detectors gain from observing together (mechanics.md, "The
detector array").

One sky. Every detector listens to the same signals, so two of them can hear the same
event, each as loudly as its own range allows.

One bonus. A detector that holds lock records more strain data for each partner that
holds lock with it. A partner's credit, from 0 to 1, is the product of
  separation   detectors close together hear the same local disturbances, and cannot tell
               where on the sky a signal came from
  sensitivity  an event has to be heard by both, so a partner with a shorter range counts
               in proportion to it, and one with a longer range counts in full
The detector's network size is 1 plus the credit of its best partners, as many as make a
network of MAX_SIZE, and each doubling of that size adds DOUBLING_BONUS.

Pure functions, no game API. The numbers are game choices.
]]

local Strain = require("shared.strain_data")

local W = {}

W.MAX_SIZE = 10
W.DOUBLING_BONUS = 0.5

-- Tiles between main chambers for full credit. From about here no machine or train is
-- heard by both (just calibrate-env: a fast train carries 900 tiles, a steam turbine
-- 290), so whatever both of them hear came from the sky.
W.FULL_SEPARATION = 1000
-- Credit of a partner on the same site. LIGO Hanford ran two detectors side by side until
-- 2010: a check on each other's noise, but no help in finding a source's place on the sky.
W.SAME_SITE = 0.25

-- A signal's signal-to-noise ratio at the edge of a detector's range.
W.THRESHOLD_SNR = 8

-- Advanced Virgo (2.30): in a game of one player, a partner that is always far away,
-- with Advanced Virgo's binary neutron star range in its third observing run (about 50 Mpc,
-- Abbott et al., Phys. Rev. X 13, 041039, 2023).
W.VIRGO_RANGE = 50
-- The triangle (3.3): three detectors at the corners of a triangle on one site measure both
-- polarisations, and count as two detectors. Each counts its two triangle partners as half
-- a detector each, and an outsider counts each of the three as two thirds of one.
W.TRIANGLE_PARTNER = 0.5
W.TRIANGLE_SHARE = 2 / 3

function W.separation_credit(distance)
  return W.SAME_SITE + (1 - W.SAME_SITE) * math.min(1, distance / W.FULL_SEPARATION)
end

function W.sensitivity_credit(range, partner_range)
  if range <= 0 then return 1 end
  return math.min(1, partner_range / range)
end

function W.bonus(size) return W.DOUBLING_BONUS * math.log(size, 2) end

-- What detector i of a list gains from the others. Each has x, y, surface and range, and
-- `triangle`, the same key for the three detectors of a triangle (3.3).
-- Partners come back in order of credit, the most valuable first.
function W.gain(detectors, i)
  local me = detectors[i]
  local partners = {}
  for j, other in ipairs(detectors) do
    if j ~= i then
      local p = {index = j}
      -- Another surface is as far away as it gets.
      if other.surface == me.surface then
        p.distance = math.sqrt((other.x - me.x) ^ 2 + (other.y - me.y) ^ 2)
      end
      p.separation = p.distance and W.separation_credit(p.distance) or 1
      p.sensitivity = W.sensitivity_credit(me.range, other.range)
      p.credit = p.separation * p.sensitivity
      if other.triangle and other.triangle == me.triangle then
        p.separation, p.triangle = W.TRIANGLE_PARTNER, true
        p.credit = p.separation * p.sensitivity
      elseif other.triangle then
        p.credit = p.credit * W.TRIANGLE_SHARE
      end
      partners[#partners + 1] = p
    end
  end
  table.sort(partners, function(a, b)
    if a.credit ~= b.credit then return a.credit > b.credit end
    return a.index < b.index
  end)
  local size = 1
  for k = 1, math.min(#partners, W.MAX_SIZE - 1) do size = size + partners[k].credit end
  return {partners = partners, size = size, bonus = W.bonus(size)}
end

-- The loudest signal to reach Earth in dt seconds, as the detection rate a detector needs
-- to hear it. Signals are spread evenly through space and arrive at random, so the volume
-- out to the nearest of them follows an exponential distribution, and a detector of rate r
-- hears one with probability 1 - exp(-r dt). draw: a random number from 0 to 1.
function W.signal(draw, dt)
  return -math.log(math.max(1 - draw, 1e-12)) / dt
end

-- Which of a list of detectors form triangles (3.3): three on one surface whose main
-- chambers are each TRIANGLE_MIN to TRIANGLE_MAX tiles from the other two, with no side
-- more than TRIANGLE_SKEW longer than another. Sets `triangle` on each, to the index of the
-- first of its three. Each detector joins one triangle at most, and one whose
-- `can_triangle` is false, such as a prototype, none.
W.TRIANGLE_MIN, W.TRIANGLE_MAX, W.TRIANGLE_SKEW = 10, 600, 1.25
function W.find_triangles(list)
  local function d(a, b)
    if a.surface ~= b.surface or a.x == nil or b.x == nil then return nil end
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
  end
  local n = #list
  for i = 1, n do
    for j = i + 1, n do
      for k = j + 1, n do
        local a, b, c = list[i], list[j], list[k]
        if not (a.triangle or b.triangle or c.triangle)
            and a.can_triangle ~= false and b.can_triangle ~= false and c.can_triangle ~= false then
          local s = {d(a, b), d(b, c), d(a, c)}
          if s[1] and s[2] and s[3] then
            local lo, hi = math.min(s[1], s[2], s[3]), math.max(s[1], s[2], s[3])
            if lo >= W.TRIANGLE_MIN and hi <= W.TRIANGLE_MAX and hi <= lo * W.TRIANGLE_SKEW then
              a.triangle, b.triangle, c.triangle = i, i, i
            end
          end
        end
      end
    end
  end
  return list
end

-- How loudly a detector with a given range hears that signal, or nil if it does not: its
-- signal-to-noise ratio, and the ratio that counts towards strain data.
-- Loudness goes as range over distance, and the rate as the volume, the cube.
-- threshold: the SNR a detection needs, THRESHOLD_SNR unless matched filtering (2.3) has
-- lowered it. A lower threshold reaches as much further as THRESHOLD_SNR / threshold, so
-- more of the signals count, but only for a detector that detects at all.
-- The rate of detections has a cap (shared/strain_data.lua), so a detector past it hears only
-- the nearest signals, all of them well above its threshold. The ratio that counts is what a
-- detector just at the cap would hear, so that a longer range raises the tier of strain data and
-- not its amount (game choice).
function W.snr(signal, range, threshold)
  threshold = threshold or W.THRESHOLD_SNR
  if Strain.detection_rate(range) <= 0 then return nil end
  local reach = range * W.THRESHOLD_SNR / threshold
  local rate = Strain.detection_rate(reach)
  if signal > rate then return nil end
  signal = math.max(signal, 1e-12)
  return threshold * (Strain.signal_rate(reach) / signal) ^ (1 / 3), threshold * (rate / signal) ^ (1 / 3)
end

-- Several detectors together: their squares add.
function W.combined_snr(list)
  local sum = 0
  for _, snr in ipairs(list) do sum = sum + snr * snr end
  return math.sqrt(sum)
end

return W
