-- Exclusion distances for the factory's noise sources. Run with `just calibrate-env`.
-- Plain Lua 5.2+; no game needed.
--
-- For each reference detector and each source, prints the distance (tiles = m) from
-- an end station, out along its arm (the worst direction), at which one running
-- source costs 1% and 10% of the binary neutron star range. Then the radius within
-- which a blast or a rocket launch knocks the detector out of lock.
package.path = arg[1] .. "/?.lua;" .. package.path
local T = require("shared.techtree")
local N = require("scripts.noise")
local G = require("scripts.ground")
local S = require("scripts.sources")

-- Detector parameters at a step of the tree: a key of T.REFERENCES.
local function params_through(ref)
  return T.detector_params(T.researched_at(ref))
end

local detectors = {
  {"Era 1 technology, 27 tiles", "era1", 27, 3, 1e-9},
  {"Advanced LIGO, 200 tiles", "aligo", 200, 4, 1e-9},
  {"A#, 200 tiles", "asharp", 200, 4, 1e-9},
}

-- Sprite cycles measured by data-final-fixes.lua in Factorio 2.1 (see `just sprites`).
local SPRITE = {
  ["assembling-machine-1"] = 0.9375, ["electric-mining-drill"] = 4.8, ["burner-mining-drill"] = 0.9375,
  pumpjack = 0.75, ["steam-engine"] = 1.875, ["oil-refinery"] = 1.125, ["chemical-plant"] = 2.5,
  lab = 0.6061, ["biter-spawner"] = 1.5429,
}

local sources = {
  {"Assembling machine 1", "assembler", {name = "assembling-machine-1", sprite = SPRITE["assembling-machine-1"]}},
  {"Assembling machine 2", "assembler", {name = "assembling-machine-2", sprite = SPRITE["assembling-machine-1"]}},
  {"Assembling machine 3", "assembler", {name = "assembling-machine-3", sprite = SPRITE["assembling-machine-1"]}},
  {"Assembler 3, 4 speed modules", "assembler",
   {name = "assembling-machine-3", sprite = SPRITE["assembling-machine-1"], speed = 3, power = 3}},
  {"Assembler 3, 4 productivity", "assembler",
   {name = "assembling-machine-3", sprite = SPRITE["assembling-machine-1"], speed = 0.4, prod = 0.4, power = 2.6}},
  {"Electric mining drill", "electric-drill", {sprite = SPRITE["electric-mining-drill"]}},
  {"Burner mining drill", "burner-drill", {sprite = SPRITE["burner-mining-drill"]}},
  {"Pumpjack", "pumpjack", {sprite = SPRITE.pumpjack}},
  {"Steam engine", "steam-engine", {sprite = SPRITE["steam-engine"]}},
  {"Steam turbine", "steam-turbine", {}},
  {"Oil refinery", "oil-refinery", {sprite = SPRITE["oil-refinery"]}},
  {"Chemical plant", "chemical-plant", {sprite = SPRITE["chemical-plant"]}},
  {"Lab", "lab", {sprite = SPRITE.lab, kw = 60}},
  {"Lab, +250% research speed", "lab", {sprite = SPRITE.lab, kw = 60, speed = 3.5}},
  {"Boiler", "generic-burner", {kw = 1800}},
  {"Biter nest, evolution 0", "nest", {sprite = SPRITE["biter-spawner"], evo = 0}},
  {"Biter nest, evolution 0.8", "nest", {sprite = SPRITE["biter-spawner"], evo = 0.8}},
  {"Train carriage, 20 m/s", "carriage", {v = 20, mass = 50}},
  {"Train carriage, 72 m/s", "carriage", {v = 72, mass = 50}},
  {"Locomotive, 72 m/s", "carriage", {v = 72, mass = 100, loco = true, throttle = 1}},
}

local function spectrum(kind, state)
  local comps = kind == "carriage" and S.carriage(state) or S.components(kind, state)
  return {psd = S.render(comps), probe = S.density(comps, N.CRAB_FREQ), n = #comps}
end

local function stations(L)
  return {
    {x = 0, y = 0, arms = {{x = 1, y = 0}, {x = 0, y = 1}}},
    {x = L, y = 0, arms = {{x = 1, y = 0}}},
    {x = 0, y = L, arms = {{x = 0, y = 1}}},
  }
end

local function env_for(spec, pos, sts)
  local acc = G.new_acc(#sts)
  for i, st in ipairs(sts) do
    local c2, r = G.projection2(pos, st, st.arms)
    if r <= G.R_MAX then G.accumulate(acc, spec, G.bucket(r), c2, 1, i, "x", N.CRAB_FREQ) end
  end
  return G.to_env(acc, nil, N.CRAB_FREQ)
end

local function config(det)
  return {length = det[3], stages = det[4], pressure = det[5], mismatch = 0, laser_fraction = 1}
end

-- Distance at which the range falls to `keep` of its quiet value, by bisection in log r.
local function exclusion(det, p, spec, keep)
  local c = config(det)
  local quiet = N.range(N.curve(p, c))
  local sts = stations(det[3])
  local function ratio(r)
    c.env = env_for(spec, {x = det[3] + r, y = 0}, sts)
    local v = N.range(N.curve(p, c)) / quiet
    c.env = nil
    return v
  end
  if ratio(G.R_MAX) < keep then return ">" .. G.R_MAX end
  if ratio(G.R_MIN) >= keep then return "<1" end
  local lo, hi = math.log(G.R_MIN), math.log(G.R_MAX)
  for _ = 1, 40 do
    local mid = (lo + hi) / 2
    if ratio(math.exp(mid)) < keep then lo = mid else hi = mid end
  end
  return string.format("%.0f", math.exp(hi))
end

-- Radius within which a peak velocity ppv at R0 and frequency f exceeds the lock-loss
-- threshold used by scripts/environment.lua.
local LOCK_LOSS_PPV = 1e-3
local function lock_radius(ppv, f)
  if ppv * math.sqrt(G.transfer2(G.R_MAX, f)) > LOCK_LOSS_PPV then return ">" .. G.R_MAX end
  if ppv * math.sqrt(G.transfer2(G.R_MIN, f)) < LOCK_LOSS_PPV then return "<1" end
  local lo, hi = math.log(G.R_MIN), math.log(G.R_MAX)
  for _ = 1, 40 do
    local mid = (lo + hi) / 2
    if ppv * math.sqrt(G.transfer2(math.exp(mid), f)) > LOCK_LOSS_PPV then lo = mid else hi = mid end
  end
  return string.format("%.0f", math.exp(lo))
end

print(string.format("Ground: Rayleigh waves at %d m/s, Q = %d; 1 tile = 1 m. e-folding distance %.0f m at 10 Hz, %.0f m at 60 Hz.",
  G.V_RAYLEIGH, G.Q, G.Q * G.V_RAYLEIGH / (math.pi * 10), G.Q * G.V_RAYLEIGH / (math.pi * 60)))
print("")
for _, det in ipairs(detectors) do
  local p = params_through(det[2])
  local quiet = N.range(N.curve(p, config(det))) * 173 / N.range(N.curve(params_through("aligo"), config(detectors[2])))
  print(string.format("%s: %.4g Mpc quiet. Distance beyond an end station at which one source costs", det[1], quiet))
  print(string.format("  %-32s %8s %8s %6s", "source", "1%", "10%", "lines"))
  for _, src in ipairs(sources) do
    local spec = spectrum(src[2], src[3])
    print(string.format("  %-32s %8s %8s %6d", src[1], exclusion(det, p, spec, 0.99), exclusion(det, p, spec, 0.9), spec.n))
  end
  print("")
end

print("Lock loss (peak ground velocity above 1 mm/s at a test mass) within:")
for _, b in ipairs({{"Grenade", 0.18}, {"Rocket", 0.7}, {"Explosive rocket", 5}, {"Artillery shell", 7},
                    {"Cliff explosives", 10}, {"Atomic bomb", 2e4}}) do
  local ppv, f_c = S.explosion_source(b[2])
  print(string.format("  %-20s %8.3g kg  PPV at 10 m %7.3g m/s  corner %6.1f Hz  radius %6s m",
    b[1], b[2], ppv, f_c, lock_radius(ppv, f_c)))
end
print(string.format("  %-20s %8s     peak at 10 m %7.3g m/s  centre %6.1f Hz  radius %6s m", "Rocket launch", "",
  3 * S.LAUNCH_V, S.LAUNCH_F, lock_radius(3 * S.LAUNCH_V, S.LAUNCH_F)))

-- The assembler family: same envelope, more structure each tier.
print("")
print("Assembler family, ground ASD at 10 m (m/sqrt(Hz)) at a few frequencies:")
local probe_f = {10, 29.5, 60, 120, 500, 3000}
local header = "  tier"
for _, f in ipairs(probe_f) do header = header .. string.format(" %10s", f .. " Hz") end
print(header)
for tier = 1, 3 do
  local comps = S.components("assembler", {name = "assembling-machine-" .. tier, sprite = SPRITE["assembling-machine-1"]})
  local row = string.format("  %4d", tier)
  for _, f in ipairs(probe_f) do row = row .. string.format(" %10.2e", math.sqrt(S.density(comps, f))) end
  print(row .. string.format("   (%d components)", #comps))
end

-- The survey's shortcut (scripts/siting.lua) against the whole noise curve: a chamber at some
-- distances from ten of each source.
local Siting = require("scripts.siting")
local worst, worst_at = 0, ""
for _, det in ipairs(detectors) do
  local p, c = params_through(det[2]), config(det)
  local range_with = N.range_by_env(N.curve(p, c), p, c)
  local ref = Siting.reference(p, c)
  for _, src in ipairs(sources) do
    local spec = spectrum(src[2], src[3])
    for _, r in ipairs({10, 30, 100, 300}) do
      local acc = G.new_acc(1)
      G.accumulate(acc, spec, G.bucket(r), 10, 10, 1, "x", N.CRAB_FREQ)
      local exact = range_with(G.to_env(acc, nil, N.CRAB_FREQ)) / range_with(nil)
      local quick = Siting.share_kept(ref, Siting.blocks({{x = r, y = 0, w = 10, key = "x"}}), 0, 0,
                                      function(_, b) return Siting.profile(spec.psd, b) end)
      if math.abs(quick - exact) > worst then
        worst = math.abs(quick - exact)
        worst_at = string.format("%s, %s at %d tiles: %.3f, not %.3f", det[1], src[1], r, quick, exact)
      end
    end
  end
end
-- A field of 400 machines, its near edge at some distances: summed in blocks, and one by one.
do
  local det = detectors[2]
  local p, c = params_through(det[2]), config(det)
  local ref = Siting.reference(p, c)
  local spec = spectrum("steam-engine", {sprite = SPRITE["steam-engine"]})
  local function profile(_, b) return Siting.profile(spec.psd, b) end
  for _, r in ipairs({10, 60, 120, 140, 200, 400}) do
    local field, single = {}, {}
    for x = 0, 19 do for y = 0, 19 do
      local s = {x = r + 8 * x, y = 8 * y, w = 1, key = "x"}
      field[#field + 1] = s
      single[#single + 1] = {x = s.x, y = s.y, w = 1, key = "x", parts = {s}}
    end end
    local quick, exact = Siting.share_kept(ref, Siting.blocks(field), 0, 0, profile), Siting.share_kept(ref, single, 0, 0, profile)
    if math.abs(quick - exact) > worst then
      worst, worst_at = math.abs(quick - exact), string.format("a field at %d tiles: %.3f, not %.3f", r, quick, exact)
    end
  end
end
print("")
print(string.format("Survey: at most %.1f%% of the range out (%s)", 100 * worst, worst_at))
if worst > 0.03 then
  print("FAIL: the survey strays from the noise curve")
  os.exit(1)
end
