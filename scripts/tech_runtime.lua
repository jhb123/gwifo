--[[
The tech tree at run time (tech/README.md):

  reveals     a technology with `hidden_until` stays out of sight until that one is
              researched (techtree.md, "Occlusion and reveals")
  completes   researching a technology also completes those it names, for the KAGRA
              track's convergence with eras 2 and 3
  triggers    a scripted technology (a milestone) completes itself when its `trigger` is
              met, which this module checks once an update
  hooks       on_researched, on_update, on_detection and condition, which the technology
              files define

It also keeps each force's detection statistics, which the triggers read.
]]

local T = require("shared.techtree")

local R = {}

-- Technologies that define each hook, so that an update only visits those.
local with_hook = {on_update = {}, on_detection = {}}
for _, t in ipairs(T.all) do
  for hook, list in pairs(with_hook) do
    if t[hook] then list[#list + 1] = t end
  end
end

------------------------------------------------------------------------------
-- Statistics
------------------------------------------------------------------------------

-- A force's detection statistics, kept for its milestones.
--   detections   by source key
--   max_snr      the loudest detection by source key
--   max_heard_by the most detectors that heard one signal
--   crab         whether the Crab pulsar search has finished
--   bns_with_grb binary neutron stars detected with a gamma-ray burst monitor in orbit
--   mass_gap     detections with a component in a mass gap
--   lock_seconds seconds of lock summed over the force's kilometre detectors
function R.stats(force)
  storage.tech_stats = storage.tech_stats or {}
  local s = storage.tech_stats[force.index]
  if not s then
    s = {detections = {}, max_snr = {}, max_heard_by = 0, crab = false, bns_with_grb = 0}
    storage.tech_stats[force.index] = s
  end
  return s
end

------------------------------------------------------------------------------
-- Reveals and completions
------------------------------------------------------------------------------

-- Show a force each technology whose revealer it has researched, and hide the rest. Whether
-- a technology is enabled is saved with the game, so this also runs when the mod changes.
function R.sync_reveals(force)
  local techs = force.technologies
  for _, t in ipairs(T.all) do
    if t.hidden_until then
      local tech, by = techs[t.name], techs[t.hidden_until]
      tech.enabled = (by and by.researched) or tech.researched
    end
  end
end

function R.sync_all_reveals()
  for _, force in pairs(game.forces) do R.sync_reveals(force) end
end

-- After a technology is researched, by the player, a script or /gw-next.
function R.on_researched(force, name)
  local t = T.by_name[name]
  if not t then return end
  for _, other in ipairs(t.completes or {}) do
    local tech = force.technologies[other]
    if tech and not tech.researched then tech.researched = true end
  end
  if t.on_researched then t.on_researched(force) end
  R.sync_reveals(force)
end

function R.on_reversed(force, name)
  if T.by_name[name] then R.sync_reveals(force) end
end

------------------------------------------------------------------------------
-- Triggers
------------------------------------------------------------------------------

-- Whether a force meets one trigger. ctx: best_range, the best range of its locked
-- detectors in Mpc; best_lock, the longest time in seconds a prototype of its has held
-- lock; stats, its statistics.
local TRIGGERS = {
  range = function(force, value, ctx) return (ctx.best_range or 0) >= value end,
  prototype_lock = function(force, value, ctx) return (ctx.best_lock or 0) >= value end,
  basic_data = function(force, value) return (storage.basic_by_force[force.index] or 0) >= value end,
  first_detection = function(force, source, ctx) return (ctx.stats.detections[source] or 0) > 0 end,
  heard_by = function(force, value, ctx) return ctx.stats.max_heard_by >= value end,
  bns_with_grb = function(force, _, ctx) return ctx.stats.bns_with_grb > 0 end,
  detections = function(force, counts, ctx)
    for source, n in pairs(counts) do
      if (ctx.stats.detections[source] or 0) < n then return false end
    end
    return true
  end,
  snr = function(force, levels, ctx)
    for source, snr in pairs(levels) do
      if (ctx.stats.max_snr[source] or 0) < snr then return false end
    end
    return true
  end,
  crab = function(force, _, ctx)
    if ctx.stats.crab then return true end
    for _, v in pairs(storage.vertices) do
      if v.crab_detected and v.entity.valid and v.entity.force == force then return true end
    end
    return false
  end,
}

local function met(t, force, ctx)
  for key, value in pairs(t.trigger) do
    if key == "custom" then
      if not (t.condition and t.condition(force, ctx)) then return false end
    else
      local check = TRIGGERS[key]
      if not (check and check(force, value, ctx)) then return false end
    end
  end
  return true
end

local function prerequisites_done(tech)
  for _, pre in pairs(tech.prerequisites) do
    if not pre.researched then return false end
  end
  return true
end

-- Complete every scripted technology whose trigger a force now meets.
function R.check_triggers(force, ctx)
  for _, t in ipairs(T.milestones) do
    local tech = force.technologies[t.name]
    if tech and not tech.researched and prerequisites_done(tech) and met(t, force, ctx) then
      tech.researched = true
      force.print({"gw.milestone-reached", tech.localised_name})
    end
  end
end

------------------------------------------------------------------------------
-- Hooks
------------------------------------------------------------------------------

-- Once an update, for each force: run the on_update hooks of its researched technologies,
-- then check its triggers. ctx as for the triggers.
function R.update(force, ctx)
  ctx.stats = R.stats(force)
  local techs = force.technologies
  for _, t in ipairs(with_hook.on_update) do
    if techs[t.name].researched then t.on_update(force, ctx) end
  end
  R.check_triggers(force, ctx)
end

-- A detection by a force's detectors (scripts/detector/observe.lua). detection: source, snr
-- (the network's), counted_snr (what counts towards strain data), heard_by, detector (the loudest, or nil), and record(amount), which
-- writes extra strain data at that detector.
function R.on_detection(force, detection)
  local s = R.stats(force)
  local source = detection.source
  s.detections[source] = (s.detections[source] or 0) + 1
  s.max_snr[source] = math.max(s.max_snr[source] or 0, detection.snr or 0)
  s.max_heard_by = math.max(s.max_heard_by, detection.heard_by or 1)
  if source == "bns" and storage.grb_in_orbit and storage.grb_in_orbit[force.index] then
    s.bns_with_grb = s.bns_with_grb + 1
  end
  if detection.mass_gap then
    s.mass_gap = (s.mass_gap or 0) + 1
    if s.mass_gap == 1 then
      local m = detection.masses
      force.print({"gw.mass-gap-" .. detection.mass_gap, {"gw.source-" .. source},
        string.format("%.1f", m[1]), string.format("%.1f", m[2])})
    end
  end
  local techs = force.technologies
  for _, t in ipairs(with_hook.on_detection) do
    if techs[t.name].researched then t.on_detection(force, detection) end
  end
end

return R
