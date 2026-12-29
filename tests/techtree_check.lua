-- Checks the technology tree (tech/, loaded by shared/techtree.lua) without the game:
--
--   structure   every prerequisite, `completes` and `hidden_until` exists, with no loops,
--               and the ids match the tables of techtree.md
--   packs       each technology can be paid for: a technology that uses n science packs
--               has the technology that unlocks the n-th pack before it
--   strain data a technology never costs a tier of strain data that the technologies
--               cheaper than it cannot reach; a first prototype needs only what Weber bars
--               make; everything that costs basic data comes without a detection
--   locale      every technology, part, trigger, problem and notice has its text
--   pacing      one prototype pays for era 1 in mechanics.md's time
--
-- Prints what each era costs. Run with `just check-tree`.
package.path = arg[1] .. "/?.lua;" .. package.path
local root = arg[1]
local T = require("shared.techtree")
local S = require("shared.strain_data")
local D = require("shared.detectors")
local N = require("scripts.noise")
local Parts = require("shared.parts")

local failed = false
local function check(ok, what, problems)
  if not ok then failed = true end
  local extra = problems and #problems > 0 and (": " .. table.concat(problems, ", ")) or ""
  print((ok and "ok    " or "FAIL  ") .. what .. extra)
end

local by_name = T.by_name
local function tier(t) return t.data and T.DATA_TIER[t.data] or 0 end

------------------------------------------------------------------------------
-- Structure
------------------------------------------------------------------------------

local missing = {}
for _, t in ipairs(T.all) do
  for _, name in ipairs(t.prerequisites) do
    if name:find("^gw%-") and not by_name[name] then missing[#missing + 1] = t.name .. " needs " .. name end
  end
  for _, name in ipairs(t.completes or {}) do
    if not by_name[name] then missing[#missing + 1] = t.name .. " completes " .. name end
  end
  if t.hidden_until and not by_name[t.hidden_until] then
    missing[#missing + 1] = t.name .. " hidden until " .. t.hidden_until
  end
end
check(#missing == 0, "every prerequisite, completion and reveal exists", missing)

-- T.sequence() orders the tree prerequisites first: it holds every entry only if there
-- is no loop.
check(#T.sequence() == #T.all, string.format("no loops: %d of %d entries in order", #T.sequence(), #T.all))

-- A technology is hidden until the one that reveals it, so it must come after it.
local unreachable = {}
for _, t in ipairs(T.all) do
  if t.hidden_until and t.hidden_until ~= t.name then
    local before = T.ancestors(t)
    if not before[t.hidden_until] then unreachable[#unreachable + 1] = t.name end
  end
end
check(#unreachable == 0, "every hidden technology comes after the one that reveals it", unreachable)

-- Ids against techtree.md: the tables list the technologies, and the milestone lists
-- (lines starting "- **M") the milestones.
do
  local doc = assert(io.open(root .. "/techtree.md")):read("a")
  local in_doc, problems = {}, {}
  for id in doc:gmatch("\n| *([MK]?[0-9K]*%.[0-9]+) |") do in_doc[id] = "tech" end
  for id in doc:gmatch("\n%- %*%*(M[K0-9]*%.[0-9]+) ") do in_doc[id] = "milestone" end
  local in_tree = {}
  for _, t in ipairs(T.all) do
    local id = t.id:gsub("a$", "")    -- 2.9a is a game addition beside 2.9
    in_tree[id] = true
    if not in_doc[id] then problems[#problems + 1] = t.id .. " not in techtree.md" end
  end
  for id in pairs(in_doc) do
    if not in_tree[id] then problems[#problems + 1] = id .. " has no file in tech/" end
  end
  table.sort(problems)
  local n = 0
  for _ in pairs(in_doc) do n = n + 1 end
  check(#problems == 0, string.format("the %d ids of techtree.md each have a technology", n), problems)
end

------------------------------------------------------------------------------
-- Science packs
------------------------------------------------------------------------------

local PACK_TECH = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack",
                   "production-science-pack", "utility-science-pack", "space-science-pack"}
do
  local problems = {}
  for _, t in ipairs(T.all) do
    if t.packs and t.packs > 1 then
      local have = 1
      local function note(x)
        for _, name in ipairs(x.prerequisites) do
          for n, tech in ipairs(PACK_TECH) do
            if name == tech then have = math.max(have, n) end
          end
        end
      end
      note(t)
      for _, pre in pairs(T.ancestors(t)) do note(pre) end
      if have < t.packs then problems[#problems + 1] = string.format("%s uses %d packs, has %d", t.name, t.packs, have) end
    end
  end
  check(#problems == 0, "every technology comes after the technology for its science packs", problems)
end

------------------------------------------------------------------------------
-- Strain data
------------------------------------------------------------------------------

-- Each tier is written by a detector past its range (shared/strain_data.lua).
local TIER_RANGE = {0, S.DETECTION_RANGE, S.COSMOLOGICAL_RANGE}
local TIER_NAME = {"basic", "intermediate", "cosmological"}

local function km_range(tiles, researched)
  local p = T.detector_params(function(name) return by_name[name] and researched(by_name[name]) end)
  return N.range(N.curve(p, {length = tiles, stages = p.max_stages, pressure = 1e-9, mismatch = 0, laser_fraction = 1}))
end

-- What can be had with strain data up to a tier: the technologies that cost no more,
-- whose prerequisites cost no more either. Milestones count when they complete by
-- themselves at that tier, which range triggers do below the range the tier reaches.
local function affordable(max_tier)
  local ok = {}
  for _, t in ipairs(T.sequence()) do
    local fine = t.scripted or tier(t) <= max_tier
    if t.scripted and t.trigger then
      local tr = t.trigger
      if tr.range and tr.range >= TIER_RANGE[max_tier + 1 > 3 and 3 or max_tier + 1] and max_tier < 3 then fine = false end
      if max_tier < 2 and (tr.first_detection or tr.detections or tr.snr or tr.heard_by or tr.bns_with_grb or tr.crab) then
        fine = false
      end
      if tr.custom then fine = false end
    end
    for _, pre in ipairs(t.prerequisites) do
      if by_name[pre] and not ok[pre] then fine = false end
    end
    if fine then ok[t.name] = true end
  end
  return ok
end

for k = 1, 2 do
  local ok = affordable(k)
  local function researched(t) return ok[t.name] end
  local best, at = 0, 0
  for _, tiles in ipairs({8, 24, 50, 100, 200, 400, 2000}) do
    local r = km_range(tiles, researched)
    if r > best then best, at = r, tiles end
  end
  check(best >= TIER_RANGE[k + 1],
    string.format("%s strain data alone reaches %s data: %.4g Mpc at %d tiles (needs %g)", TIER_NAME[k],
      TIER_NAME[k + 1], best, at, TIER_RANGE[k + 1]))
end

-- The kilometre detector is the way out of the prototype era: with basic data alone, 4 km
-- arms must be well past the range where detections start, or the player has to build
-- far longer arms before the tree goes on.
do
  local ok = affordable(1)
  local function researched(t) return ok[t.name] end
  for _, tiles in ipairs({8, 24, 50, 100, 200}) do
    print(string.format("      kilometre arms of %3d tiles: %6.3g Mpc with all that costs basic data", tiles, km_range(tiles, researched)))
  end
  check(km_range(200, researched) > 2 * S.DETECTION_RANGE, "basic data alone takes 4 km arms well past the first detections")
  check(km_range(8, researched) < S.DETECTION_RANGE, "the shortest kilometre detector starts on basic data")
end

do
  local ok = affordable(1)
  local problems = {}
  for _, t in ipairs(T.techs) do
    if tier(t) <= 1 and not ok[t.name] then problems[#problems + 1] = t.name end
  end
  check(#problems == 0, "every technology that costs basic data can be had without a detection", problems)
end

do
  -- A tech costing a tier must not need a technology costing a higher one.
  local problems = {}
  for _, t in ipairs(T.techs) do
    for _, pre in ipairs(t.prerequisites) do
      local p = by_name[pre]
      if p and not p.scripted and tier(p) > tier(t) then
        problems[#problems + 1] = string.format("%s (%s) after %s (%s)", t.name, TIER_NAME[tier(t)] or "none",
          pre, TIER_NAME[tier(p)])
      end
    end
  end
  check(#problems == 0, "no technology costs less strain data than one before it", problems)
end

-- A first prototype needs only basic strain data, which Weber bars make, and no milestone.
local class = D.classes.prototype
do
  local unlocked_by = {}
  for _, t in ipairs(T.techs) do
    for _, r in ipairs(t.recipes or {}) do unlocked_by[r] = t end
  end
  local problems = {}
  for _, part in ipairs({class.vertex, class.end_station, class.tube, class.laser, class.recorder,
                         class.chamber_pumps[1], "gw-beam-splitter", "gw-photodetector", "gw-pockels-cell", "gw-test-mass"}) do
    local t = unlocked_by[part]
    if not t then
      problems[#problems + 1] = part .. " is unlocked by nothing"
    else
      for name, pre in pairs(T.ancestors(t)) do
        if pre.scripted or tier(pre) > 1 then problems[#problems + 1] = part .. " behind " .. name end
      end
      if tier(t) > 1 then problems[#problems + 1] = part .. " costs " .. TIER_NAME[tier(t)] end
    end
  end
  check(#problems == 0, "a first prototype needs only what Weber bars make", problems)
end

-- Every recipe a technology unlocks exists: a part of the detector or of parts/.
do
  local known = {}
  for _, part in ipairs(Parts.list) do
    known[part.name] = true
    if part.machine and part.machine.recipe then known[part.machine.recipe] = true end
  end
  local recipes = io.open(root .. "/prototypes/recipes.lua"):read("a")
  for name in recipes:gmatch('"(gw%-[%w%-]+)"') do known[name] = true end
  for name in pairs(D.by_vertex) do known[name] = true end
  local problems = {}
  for _, t in ipairs(T.all) do
    for _, r in ipairs(t.recipes or {}) do
      if not known[r] then problems[#problems + 1] = t.name .. " unlocks " .. r end
    end
  end
  check(#problems == 0, "every recipe a technology unlocks exists", problems)
end

------------------------------------------------------------------------------
-- Art: a technology that borrows no base-game icon has its own
------------------------------------------------------------------------------

do
  local problems = {}
  for _, t in ipairs(T.all) do
    if not t.icon then
      local path = "graphics/technology/" .. (t.locale_key or t.name):gsub("^gw%-", "") .. ".png"
      local fh = io.open(root .. "/" .. path, "rb")
      if fh then fh:close() else problems[#problems + 1] = t.name .. ": " .. path end
    end
  end
  check(#problems == 0, "every technology without a base-game icon has its own (just render-icons)", problems)
end

------------------------------------------------------------------------------
-- Locale
------------------------------------------------------------------------------

do
  local text = {}
  local function read(file)
    local fh = io.open(root .. "/locale/en/" .. file)
    if not fh then return end
    local section
    for line in fh:lines() do
      local s = line:match("^%[(.-)%]")
      if s then section = s
      else
        local key = line:match("^([^;=][^=]*)=")
        if key and section then text[section .. "." .. key] = true end
      end
    end
  end
  for _, file in ipairs({"gwifo.cfg", "parts.cfg", "tech-era0.cfg", "tech-era1.cfg", "tech-era2.cfg",
                         "tech-era3.cfg", "tech-kagra.cfg"}) do read(file) end
  local problems = {}
  local function need(key, who) if not text[key] then problems[#problems + 1] = (who or "") .. key end end
  for _, t in ipairs(T.all) do
    local key = t.locale_key or t.name
    need("technology-name." .. key)
    need("technology-description." .. key)
    if t.trigger then
      for k in pairs(t.trigger) do
        need("gw-trigger." .. (k == "custom" and t.name or k:gsub("_", "-")), t.name .. ": ")
      end
    end
    for k in pairs(t.detector or {}) do need("gw-effect." .. k) end
    if t.factoriopedia then need("gw-factoriopedia." .. key, t.name .. ": ") end
    for _, level in ipairs(t.levels or {}) do
      for k in pairs(level.detector or {}) do need("gw-effect." .. k) end
    end
  end
  for _, part in ipairs(Parts.list) do
    need("item-name." .. part.name)
    need("item-description." .. part.name)
    if Parts.is_placed(part) then need("entity-name." .. part.name) end
  end
  -- Each category of component, and its slot (scripts/gui/slots.lua).
  local categorised = {}
  for key, items in pairs(require("shared.components")) do
    need("gw-category." .. key)
    -- Delay-line mirrors share a prototype's arm slots with input test masses.
    local slot = key == "delay-line-mirror" and "arm-mirror" or key
    need("gw.slot-" .. slot)
    need("gw.slot-" .. slot .. "-why")
    for _, name in ipairs(items) do categorised[name] = true end
  end
  for _, part in ipairs(Parts.list) do
    if part.kind == "component" and not categorised[part.name] then
      problems[#problems + 1] = part.name .. " has no category in shared/components.lua"
    end
  end
  -- Each problem, and each notice of a fault, shows in the status pane by a short form, with the whole on hover
  -- (scripts/gui/status_panel.lua).
  for key in pairs(text) do
    local name = key:match("^gw%.(problem%-.+)$")
    if name then need("gw.short-" .. name) end
  end
  for _, name in ipairs({"point-absorbers", "cryostat", "cryocooler"}) do need("gw.short-notice-" .. name) end
  table.sort(problems)
  check(#problems == 0, "every technology, part, component category, trigger, problem and notice has its text", problems)
end

------------------------------------------------------------------------------
-- Costs and pacing
------------------------------------------------------------------------------

local eras = {}
for _, t in ipairs(T.techs) do
  local key = tostring(t.era)
  local e = eras[key] or {n = 0, data = {0, 0, 0}}
  eras[key] = e
  e.n = e.n + 1
  local k = tier(t)
  if k > 0 and t.count then e.data[k] = e.data[k] + t.count * (t.data_per_unit or 1) end
end
for _, era in ipairs(T.ERAS) do
  local e = eras[tostring(era.key)]
  if e then
    print(string.format("      era %-2s %3d technologies: %5d basic, %5d intermediate, %5d cosmological strain data",
      era.key, e.n, e.data[1], e.data[2], e.data[3]))
  end
end

-- One 10 m prototype pays for era 1 by itself, always buying the cheapest technology it
-- can and getting better as it does. Era 0 is done, as are technologies that cost no
-- strain data, and milestones complete when reached. Laboratory time is not counted.
do
  local done, now, order = {}, 0, {}
  local function range()
    local p = T.limit_params(T.detector_params(function(name) return done[name] end), class.limits)
    return N.range(N.curve(p, {length = 11 * class.metres_per_tile / N.LENGTH_UNIT_M, stages = p.max_stages,
      pressure = 3.4e-8, mismatch = 0, laser_fraction = 1}))
  end
  local function ready(t)
    for _, pre in ipairs(t.prerequisites) do if by_name[pre] and not done[pre] then return false end end
    return true
  end
  local function settle()
    local changed = true
    while changed do
      changed = false
      for _, t in ipairs(T.all) do
        if not done[t.name] and (t.era == 0 or t.scripted or tier(t) == 0) and t.era ~= 2 and t.era ~= 3
          and t.era ~= "K" and ready(t) and (t.era == 0 or t.era == 1) then
          done[t.name], changed = true, true
        end
      end
    end
  end
  settle()
  local n = 0
  while true do
    local best
    for _, t in ipairs(T.techs) do
      if t.era == 1 and not done[t.name] and ready(t) and (not best or t.count < best.count) then best = t end
    end
    if not best then break end
    now = now + best.count / S.basic_rate(range())
    done[best.name] = true
    n = n + 1
    order[#order + 1] = string.format("%s %.0f", best.name:gsub("^gw%-", ""), now / 60)
    settle()
  end
  print("      one 10 m prototype pays for era 1, in minutes: " .. table.concat(order, ", "))
  -- mechanics.md aims for 30 minutes a technology.
  check(done[T.GATE] and now / n < 1800,
    string.format("one prototype pays for era 1 in %.1f h, %.0f minutes a technology", now / 3600, now / 60 / n))
end

for _, r in ipairs({7e-6, 1e-3, 1e-2, 0.1, 1, 9.9}) do
  print(string.format("      a detector with a range of %7.2g Mpc writes %4.1f basic data a minute", r, 60 * S.basic_rate(r)))
end
if failed then os.exit(1) end
