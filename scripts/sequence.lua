--[[
/gw-next: step through the mod's events in order, for working on them one at a time.

The order is shared/techtree.lua's sequence: every technology and milestone, prerequisites
first, otherwise as tech/index.lua lists them. Each step researches the next one, which runs
everything that research does in a real game (reveals, completions, the technology's
on_researched hook; scripts/tech_runtime.lua), and prints what happened and what the
technology still has to do.

  /gw-next            the next event
  /gw-next 5          the next five
  /gw-next 1.13       everything up to and including 1.13 (an id or a technology name)
  /gw-next list       where you are, and the next ten
  /gw-next reset      forget every technology of the mod, back to the start

/gw-event makes the things that only happen in play, so that a milestone can be reached the
way a player reaches it:

  /gw-event detection bbh 90 3   a binary black hole heard at SNR 90 by three detectors
  /gw-event grb                  a gamma-ray burst monitor in orbit (for GW170817)
  /gw-event crab                 the Crab pulsar search finishes
]]

local T = require("shared.techtree")
local TechRuntime = require("scripts.tech_runtime")
local Observe = require("scripts.detector.observe")
local PartsRuntime = require("scripts.parts_runtime")
local Underground = require("scripts.detector.underground")

local Q = {}

local ORDER = T.sequence()
local POSITION = {}
for i, t in ipairs(ORDER) do POSITION[t.name] = i end

local function tech_of(force, t) return force.technologies[t.name] end

-- A technology by its id ("1.13", "M2.3") or name, with or without "gw-".
function Q.find(key)
  key = key:lower()
  for _, t in ipairs(ORDER) do
    if t.id:lower() == key or t.name == key or t.name == "gw-" .. key then return t end
  end
end

function Q.position(force)
  for i, t in ipairs(ORDER) do
    if not tech_of(force, t).researched then return i, t end
  end
  return #ORDER + 1, nil
end

local function revealed_by(t)
  local n = 0
  for _, other in ipairs(T.all) do
    if other.hidden_until == t.name then n = n + 1 end
  end
  return n
end

-- Research one technology and tell `out` (a player or force) about it.
local function step(force, t, out)
  local tech = tech_of(force, t)
  if tech.researched then return end
  -- Setting researched raises on_research_finished, which runs TechRuntime.on_researched.
  tech.researched = true
  out.print({"gw.next-step", POSITION[t.name], #ORDER, t.id, tech.localised_name, {"gw.tech-status-" .. t.status}})
  local n = revealed_by(t)
  if n > 0 then out.print({"gw.next-revealed", n}) end
  for _, line in ipairs(t.todo) do out.print("    TODO: " .. line) end
end

function Q.next(force, out, count)
  for _ = 1, count or 1 do
    local _, t = Q.position(force)
    if not t then
      out.print({"gw.next-done", #ORDER})
      return
    end
    step(force, t, out)
  end
end

-- Research a technology and everything it needs, prerequisites first.
function Q.go_to(force, out, t)
  local wanted = T.ancestors(t)
  wanted[t.name] = t
  for _, x in ipairs(ORDER) do
    if wanted[x.name] then step(force, x, out) end
  end
end

function Q.list(force, out)
  local i = Q.position(force)
  out.print({"gw.next-position", i - 1, #ORDER})
  for k = i, math.min(#ORDER, i + 9) do
    local t = ORDER[k]
    out.print({"gw.next-line", k, t.id, tech_of(force, t).localised_name, {"gw.tech-status-" .. t.status}})
  end
end

function Q.reset(force, out)
  for _, t in ipairs(T.all) do tech_of(force, t).researched = false end
  TechRuntime.sync_reveals(force)
  out.print({"gw.next-reset", #ORDER})
end

-- /gw-next with its argument.
function Q.command(force, out, arg)
  arg = (arg or ""):match("^%s*(.-)%s*$")
  if arg == "" then return Q.next(force, out, 1) end
  if arg == "list" then return Q.list(force, out) end
  if arg == "reset" then return Q.reset(force, out) end
  local n = tonumber(arg)
  if n and not arg:find("%.") then return Q.next(force, out, math.max(1, math.floor(n))) end
  local t = Q.find(arg)
  if not t then return out.print({"gw.next-unknown", arg}) end
  Q.go_to(force, out, t)
end

-- /gw-event with its argument.
function Q.event(force, out, arg)
  local words = {}
  for w in (arg or ""):gmatch("%S+") do words[#words + 1] = w:lower() end
  local kind = words[1]
  if kind == "detection" then
    local source = words[2] or "bbh"
    local valid = false
    for _, s in ipairs(Observe.SOURCES) do valid = valid or s.key == source end
    if not valid then return out.print({"gw.event-usage"}) end
    local snr, heard_by = tonumber(words[3]) or 12, tonumber(words[4]) or 1
    Observe.report(force, source, snr, heard_by, nil)
    out.print({"gw.event-detection", {"gw.source-" .. source}, string.format("%.0f", snr), heard_by})
  elseif kind == "massgap" then
    -- A neutron star and a black hole of 3.4 solar masses, as GW230529 was.
    Observe.report(force, "nsbh", 12, 1, nil, {3.4, 1.4})
    out.print({"gw.event-mass-gap"})
  elseif kind == "grb" then
    PartsRuntime.put_in_orbit(force)
    out.print({"gw.event-grb"})
  elseif kind == "lisa" then
    PartsRuntime.record_launch(force, {[PartsRuntime.LISA_PATHFINDER] = 1, [PartsRuntime.LISA_SPACECRAFT] = PartsRuntime.LISA_CRAFT})
    out.print({"gw.event-lisa"})
  elseif kind == "earthquake" then
    out.print({"gw.event-earthquake", Underground.earthquake(force)})
  elseif kind == "crab" then
    TechRuntime.stats(force).crab = true
    out.print({"gw.event-crab"})
  else
    out.print({"gw.event-usage"})
  end
end

Q.ORDER = ORDER
return Q
