-- Prints the inspiral range and limiting noise for each epoch's reference
-- detector. Run with `just calibrate`. Plain Lua 5.2+; no game needed. `pressure` is
-- hydrogen, in the tubes and chambers alike.
package.path = arg[1] .. "/?.lua;" .. package.path
local T = require("shared.techtree")
local N = require("scripts.noise")

local function params_through(epoch)
  return T.detector_params(function(name)
    for _, t in ipairs(T.techs) do
      if t.name == name then return t.epoch <= epoch end
    end
    return false
  end)
end

local cases = {
  {"Kilometre tube, nothing researched", 0, {length = 27, stages = 1, pressure = 1e-8}},
  {"Era 1 technology, 200 tiles", 1, {length = 200, stages = 3, pressure = 1e-9}},
  {"Advanced LIGO, 200 tiles", 2, {length = 200, stages = 4, pressure = 1e-9}},
  {"A+, 200 tiles", 3, {length = 200, stages = 4, pressure = 1e-9}},
  {"A#, 200 tiles", 4, {length = 200, stages = 4, pressure = 1e-9}},
  {"Voyager, 200 tiles", 5, {length = 200, stages = 4, pressure = 3e-9}},
  {"Cosmic Explorer, 2000 tiles", 6, {length = 2000, stages = 4, pressure = 1e-10}},
}

local results = {}
for _, case in ipairs(cases) do
  local c = case[3]
  c.mismatch, c.laser_fraction = 0, 1
  local p = params_through(case[2])
  local curve = N.curve(p, c)
  local r = N.range(curve)
  local term, f = N.limiting_term(curve)
  local i100 = 1
  for i, fr in ipairs(curve.freqs) do
    if math.abs(fr - 100) < 1 then i100 = i end
  end
  -- CRAB_THRESHOLD in control.lua, with the noise at exactly 60.4 Hz as the game uses it.
  local crab_seconds = 1.2e8 * N.total_at(N.CRAB_FREQ, p, c, curve.optics) ^ 2
  results[#results + 1] = {case[1], r, term, f, curve.total[i100] * N.STRAIN_SCALE, curve.optics, crab_seconds}
end
local scale = 173 / results[3][2]
print(string.format("RANGE_SCALE to put Advanced LIGO at 173 Mpc: %.4g (current %.4g)", scale * N.RANGE_SCALE, N.RANGE_SCALE))
for _, r in ipairs(results) do
  print(string.format("%-30s %10.4g Mpc  limit %-10s at %4.0f Hz  h(100 Hz) %.2e  arm %8.3g W  Crab %8.3g s%s",
    r[1], r[2] * scale, r[3], r[4], r[5], r[6].arm_power, r[7], r[6].pi_unstable and "  PI!" or ""))
end
