-- Checks the detector array's model (shared/network.lua): the bonus grows with diminishing
-- returns and stops at ten detectors, distance and sensitivity count, and one stream of
-- signals gives each detector the rate its own range allows. Run with `just check-network`.
package.path = arg[1] .. "/?.lua;" .. package.path
local W = require("shared.network")
local S = require("shared.strain_data")

local failed = false
local function check(ok, what)
  if not ok then failed = true end
  print((ok and "ok    " or "FAIL  ") .. what)
end

-- n equal detectors in a line, `gap` tiles apart.
local function row(n, gap, range)
  local list = {}
  for i = 1, n do list[i] = {x = i * gap, y = 0, surface = 1, range = range or 100} end
  return list
end

print("      bonus for equal detectors, by number:")
for _, gap in ipairs({0, 250, 500, 1000}) do
  local cells = {}
  for _, n in ipairs({1, 2, 3, 5, 10, 11}) do
    cells[#cells + 1] = string.format("%2d: %3.0f%%", n, 100 * W.gain(row(n, gap), 1).bonus)
  end
  print(string.format("      %4d tiles apart   %s", gap, table.concat(cells, "   ")))
end

local last, step, growing, diminishing = 0, math.huge, true, true
for n = 2, W.MAX_SIZE do
  local b = W.gain(row(n, 1000), 1).bonus
  if b <= last then growing = false end
  if b - last >= step then diminishing = false end
  last, step = b, b - last
end
check(W.gain(row(1, 0), 1).bonus == 0, "one detector alone has no bonus")
check(growing and diminishing, "each detector up to the tenth adds something, and less than the one before")
check(W.gain(row(20, 1000), 1).bonus == last and W.gain(row(11, 0), 1).bonus == W.gain(row(10, 0), 1).bonus,
  "more than ten add nothing to the bonus")
check(W.gain(row(2, 1000), 1).bonus > W.gain(row(2, 100), 1).bonus, "detectors far apart earn more")

local far = {{x = 0, y = 0, surface = 1, range = 100}, {x = 0, y = 0, surface = 2, range = 100}}
check(W.gain(far, 1).partners[1].separation == 1, "another surface counts as far away")
local mixed = {{x = 0, y = 0, surface = 1, range = 173}}
for i = 1, 9 do mixed[#mixed + 1] = {x = 2000 * i, y = 0, surface = 1, range = 0.04} end
check(W.gain(mixed, 1).bonus < 0.01, "nine prototypes add under 1% to Advanced LIGO")
check(W.gain(mixed, 2).partners[1].credit == 1, "and Advanced LIGO is a full partner to each of them")

-- One stream of signals. Deterministic: draws spaced evenly from 0 to 1.
local N = 200000
local ranges = {5, 10, 15, 173, 1000}
local heard, inside = {}, true
for i = 1, N do
  local signal = W.signal((i - 0.5) / N, 1)
  local before = false
  for k, r in ipairs(ranges) do
    local snr = W.snr(signal, r)
    if before and not snr then inside = false end
    before = snr ~= nil
    heard[k] = (heard[k] or 0) + (snr and 1 or 0)
    if snr and snr < W.THRESHOLD_SNR then inside = false end
  end
end
local rates = true
for k, r in ipairs(ranges) do
  local want = 1 - math.exp(-S.detection_rate(r))
  if math.abs(heard[k] / N - want) > 1e-4 then rates = false end
  print(string.format("      %4d Mpc hears a signal in %.4f of seconds, expected %.4f", r, heard[k] / N, want))
end
check(rates, "each detector detects at the rate its own range gives")
check(inside, "a detector hears everything that a less sensitive one does")
local s = W.signal(0.02, 1)
check(math.abs(W.snr(s, 15) / W.snr(s, 10) - 1.5) < 1e-9, "loudness goes as the range")
check(math.abs(W.snr(s, 1000) / W.snr(s, 173) - 1000 / 173) < 1e-9, "and still does past the cap on the rate")
check(math.abs(W.snr(s, 173, 6) - W.snr(s, 173)) < 1e-9, "a lower threshold does not change how loud a signal is")
check(select(2, W.snr(s, 1000)) == select(2, W.snr(s, 173)), "but both count the same towards strain data")
check(math.abs(select(2, W.snr(s, 15)) - W.snr(s, 15)) < 1e-9, "as does all of the loudness below the cap")
check(math.abs(W.combined_snr({8, 6}) - 10) < 1e-9, "signal-to-noise ratios add as squares")

-- The triangle (3.3): three detectors 200 tiles apart on one site count as two.
local tri = W.find_triangles({{x = 0, y = 0, surface = 1, range = 100}, {x = 200, y = 0, surface = 1, range = 100},
  {x = 100, y = 173, surface = 1, range = 100}, {x = 5000, y = 0, surface = 1, range = 100}})
check(tri[1].triangle and tri[1].triangle == tri[2].triangle and tri[2].triangle == tri[3].triangle
  and not tri[4].triangle, "three detectors at the corners of a triangle are found, and a distant one is not")
local inside_size = W.gain({tri[1], tri[2], tri[3]}, 1).size
check(math.abs(inside_size - 2) < 1e-9, string.format("a triangle counts as two detectors: %.3f", inside_size))
local outside_size = W.gain(tri, 4).size
check(math.abs(outside_size - 3) < 1e-9, string.format("and as two to a distant partner: %.3f", outside_size - 1))
check(not W.find_triangles({{x = 0, y = 0, surface = 1}, {x = 500, y = 0, surface = 1}, {x = 100, y = 50, surface = 1}})[1].triangle,
  "three detectors in a lopsided triangle are not one")
if failed then os.exit(1) end
