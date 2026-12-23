-- Checks the technology tree (shared/techtree.lua): every prerequisite exists and none
-- form a loop; a first prototype needs no strain data; every technology that costs basic
-- data can be researched without a detection; and those technologies alone take a 4 km
-- detector past the range where detections start. Prints what each epoch costs, and how
-- long one prototype takes to pay for its era. Run with `just check-tree`.
package.path = arg[1] .. "/?.lua;" .. package.path
local T = require("shared.techtree")
local S = require("shared.strain_data")
local D = require("shared.detectors")
local N = require("scripts.noise")

local failed = false
local function check(ok, what)
  if not ok then failed = true end
  print((ok and "ok    " or "FAIL  ") .. what)
end

local by_name = {}
for _, t in ipairs(T.techs) do by_name[t.name] = t end
for _, m in ipairs(T.milestones) do by_name[m.name] = m end
local function is_milestone(t) return t.count == nil end
local function cost(t)
  if t.data == false or is_milestone(t) then return nil end
  return t.data or T.epochs[t.epoch].data
end

-- Prerequisites, and everything a technology needs before it.
local missing = {}
local function ancestors(t, seen, path)
  for _, name in ipairs(t.prerequisites) do
    if path[name] then missing[#missing + 1] = "loop at " .. name return seen end
    local pre = by_name[name]
    if not pre then
      if name:find("^gw%-") then missing[#missing + 1] = t.name .. " needs " .. name end
    elseif not seen[name] then
      seen[name] = pre
      path[name] = true
      ancestors(pre, seen, path)
      path[name] = nil
    end
  end
  return seen
end
for _, t in pairs(by_name) do ancestors(t, {}, {[t.name] = true}) end
check(#missing == 0, "every prerequisite exists, with no loops " .. table.concat(missing, ", "))

-- The parts of a first prototype cost no strain data.
local class = D.classes.prototype
local free, unlocked = true, {}
for _, t in ipairs(T.techs) do
  local paid = cost(t) ~= nil
  for _, pre in pairs(ancestors(t, {}, {})) do if cost(pre) or is_milestone(pre) then paid = true end end
  if not paid then for _, r in ipairs(t.recipes or {}) do unlocked[r] = true end end
end
for _, part in ipairs({class.vertex, class.end_station, class.tube, class.laser, class.recorder,
                       class.chamber_pumps[1], "gw-beam-splitter", "gw-photodetector", "gw-test-mass"}) do
  if not unlocked[part] then free = false print("      needs strain data: " .. part) end
end
check(free, "a first prototype needs no strain data")

-- Basic data must be enough for everything that costs it.
local stuck = {}
for _, t in ipairs(T.techs) do
  if t.data == false or cost(t) == S.BASIC then
    for name, pre in pairs(ancestors(t, {}, {})) do
      if cost(pre) == S.INTERMEDIATE or pre.first_detection or pre.range then stuck[#stuck + 1] = t.name .. " behind " .. name end
    end
  end
end
check(#stuck == 0, "every basic technology can be had without a detection " .. table.concat(stuck, ", "))

local function km_range(tiles, researched)
  local p = T.detector_params(function(name) return researched(by_name[name]) end)
  return N.range(N.curve(p, {length = tiles, stages = p.max_stages, pressure = 1e-9, mismatch = 0, laser_fraction = 1}))
end
local function basic_only(t) return t.data == false or cost(t) == S.BASIC end
for _, tiles in ipairs({8, 24, 50, 100, 200}) do
  print(string.format("      kilometre arms of %3d tiles: %6.3g Mpc with era 1's technology, %6.3g with all that costs basic data",
    tiles, km_range(tiles, function(t) return t.epoch == 1 end), km_range(tiles, basic_only)))
end
check(km_range(200, basic_only) > 2 * S.DETECTION_RANGE, "basic data alone takes 4 km arms well past the first detections")
check(km_range(8, function(t) return t.epoch == 1 end) < S.DETECTION_RANGE, "the shortest kilometre detector starts on basic data")

-- Costs.
local totals = {}
for _, t in ipairs(T.techs) do
  local e = totals[t.epoch] or {n = 0, basic = 0, intermediate = 0}
  totals[t.epoch] = e
  e.n = e.n + 1
  local kind = cost(t)
  local amount = t.count * (t.epoch >= 4 and 2 or 1)
  if kind == S.BASIC then e.basic = e.basic + amount elseif kind then e.intermediate = e.intermediate + amount end
end
for i, e in ipairs(totals) do
  print(string.format("      epoch %d (%s): %d technologies, %d basic, %d intermediate strain data", i, T.epochs[i].key,
    e.n, e.basic, e.intermediate))
end
-- Pacing: one 10 m prototype pays for era 1 by itself, always buying the cheapest
-- technology it can, and getting better as it does. Laboratory time is not counted.
do
  local done, now, order = {}, 0, {}
  local function range()
    local p = T.limit_params(T.detector_params(function(name) return done[name] end), class.limits)
    return N.range(N.curve(p, {length = 11 * class.metres_per_tile / N.LENGTH_UNIT_M, stages = p.max_stages,
      pressure = 3.4e-8, mismatch = 0, laser_fraction = 1}))
  end
  for _, t in ipairs(T.techs) do if t.data == false then done[t.name] = true end end
  while true do
    local best
    for _, t in ipairs(T.techs) do
      if t.epoch == 1 and not done[t.name] and (not best or t.count < best.count) then
        local ready = true
        for _, pre in ipairs(t.prerequisites) do if by_name[pre] and not done[pre] then ready = false end end
        if ready then best = t end
      end
    end
    if not best then break end
    now = now + best.count / S.basic_rate(range())
    done[best.name] = true
    order[#order + 1] = string.format("%s %.0f", best.name:gsub("^gw%-", ""), now / 60)
  end
  print("      one 10 m prototype pays for era 1, in minutes: " .. table.concat(order, ", "))
  -- mechanics.md aims for 30 minutes a technology.
  check(done[T.GATE] and now / #order < 1800,
    string.format("one prototype pays for era 1 in %.1f h, %.0f minutes a technology", now / 3600, now / 60 / #order))
end
for _, r in ipairs({7e-6, 1e-3, 1e-2, 0.1, 1, 9.9}) do
  print(string.format("      a detector with a range of %7.2g Mpc writes %4.1f basic data a minute", r, 60 * S.basic_rate(r)))
end
if failed then os.exit(1) end
