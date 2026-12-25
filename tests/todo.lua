-- Writes TODO.md, a checklist of the whole mod, and the progress line in README.md.
-- Plain Lua and git; no game needed.
--
--   lua tests/todo.lua <root>          write TODO.md and README.md's progress line
--   lua tests/todo.lua <root> check    fail if either is out of date, or a status is wrong
--
-- Run it as `just todo` and `just todo-check`. Every technology and part is listed, with ✅
-- for what is in the game and ❌ for what is not:
--   - what a technology does, generated from its fields (detector parameters, recipes,
--     reveals, triggers, rewards), ticked because the game reads them;
--   - the `done` list of each technology and part, ticked, and its `todo` list, crossed;
--   - TODO(<kind>) markers in the code, such as TODO(game) and TODO(balance), crossed;
--   - art: each technology's icon and each part's sprites.
--
-- Progress counts each technology file and each part as one unit: a technology that is done
-- or a part that works counts 1, one that is partly done counts a half, and the rest count
-- nothing. Art does not count towards it.
package.path = arg[1] .. "/?.lua;" .. package.path
local root = arg[1]
local mode = arg[2] or "write"
local T = require("shared.techtree")
local Parts = require("shared.parts")

local YES, NO = "✅", "❌"

local function read(path)
  local fh = io.open(root .. "/" .. path, "rb")
  if not fh then return nil end
  local text = fh:read("a")
  fh:close()
  return text
end

-- Names from the locale files, by section and key.
local names = {}
for _, file in ipairs({"tech-era0.cfg", "tech-era1.cfg", "tech-era2.cfg", "tech-era3.cfg", "tech-kagra.cfg", "parts.cfg"}) do
  local text = read("locale/en/" .. file) or ""
  local section
  for line in text:gmatch("[^\r\n]+") do
    local s = line:match("^%[(.-)%]")
    if s then section = s
    else
      local k, v = line:match("^([^;=][^=]*)=(.*)$")
      if k and section then names[section .. "." .. k] = v end
    end
  end
end

local out = {}
local function w(s) out[#out + 1] = s or "" end
local function file_of(module) return (module:gsub("%.", "/")) .. ".lua" end
local function link(path, line)
  local text = line and (path .. ":" .. line) or path
  return string.format("[`%s`](%s%s)", text, path, line and ("#L" .. line) or "")
end
local function sorted_keys(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end
local function value(v)
  if type(v) == "string" then return '"' .. v .. '"' end
  return tostring(v)
end
local function capital(s) return (s:gsub("^%l", string.upper)) end

local ticks, crosses = 0, 0
local function item(ok, text, indent)
  if ok then ticks = ticks + 1 else crosses = crosses + 1 end
  w(string.rep("  ", indent or 1) .. "- " .. (ok and YES or NO) .. " " .. text)
end

------------------------------------------------------------------------------
-- Markers in the code
------------------------------------------------------------------------------

local markers, art_markers, icon_todo, markers_in = {}, {}, {}, {}
do
  local cmd = string.format('git -C "%s" grep -n -E "TODO\\([a-z]+\\)" -- ":!*.md" ":!tests/todo.lua" ":!tests/status.lua"', root)
  local pipe = assert(io.popen(cmd))
  for line in pipe:lines() do
    local path, n, text = line:match("^([^:]+):(%d+):(.*)$")
    if path then
      local kind, note = text:match("TODO%((%a+)%):?%s*(.*)$")
      note = (note or ""):gsub("%s+$", "")
      if note == "" then note = "(no note)" end
      local entry = {path = path, line = tonumber(n), kind = kind, note = note}
      local own_file = path:find("^tech/") or path:find("^parts/")
      if kind == "art" then
        -- Technology icons and part sprites have their own lists below.
        if path:find("^tech/") and text:find("icon =") then icon_todo[path] = true
        elseif not path:find("^parts/") then art_markers[#art_markers + 1] = entry end
      elseif own_file then
        markers_in[path] = markers_in[path] or {}
        table.insert(markers_in[path], entry)
      else
        markers[#markers + 1] = entry
      end
    end
  end
  pipe:close()
  table.sort(markers, function(a, b) return a.path < b.path or (a.path == b.path and a.line < b.line) end)
end

------------------------------------------------------------------------------
-- What a technology does, from its fields
------------------------------------------------------------------------------

local CLASS = {kagra = "KAGRA-type", km = "kilometre", prototype = "prototype"}
local SOURCE = {bbh = "binary black hole", bns = "binary neutron star", nsbh = "neutron star and black hole", burst = "burst"}

local function trigger_text(tr)
  local parts = {}
  for _, k in ipairs(sorted_keys(tr)) do
    local v = tr[k]
    if k == "range" then parts[#parts + 1] = string.format("a detector reaches %g Mpc", v)
    elseif k == "prototype_lock" then parts[#parts + 1] = string.format("a prototype holds lock for %g s", v)
    elseif k == "basic_data" then parts[#parts + 1] = string.format("%g units of basic strain data are recorded", v)
    elseif k == "first_detection" then parts[#parts + 1] = "the first " .. SOURCE[v] .. " is detected"
    elseif k == "heard_by" then parts[#parts + 1] = string.format("one signal is heard by %d detectors", v)
    elseif k == "bns_with_grb" then parts[#parts + 1] = "a binary neutron star is detected with a burst monitor in orbit"
    elseif k == "crab" then parts[#parts + 1] = "the Crab pulsar search finishes"
    elseif k == "detections" then
      for _, s in ipairs(sorted_keys(v)) do parts[#parts + 1] = string.format("%d %s detections are made", v[s], SOURCE[s]) end
    elseif k == "snr" then
      for _, s in ipairs(sorted_keys(v)) do parts[#parts + 1] = string.format("a %s is detected at SNR %g", SOURCE[s], v[s]) end
    end
  end
  return table.concat(parts, " and ")
end

local revealed_by = {}
for _, t in ipairs(T.all) do
  if t.hidden_until then revealed_by[t.hidden_until] = (revealed_by[t.hidden_until] or 0) + 1 end
end

local function effects_of(t, levels)
  if t.trigger and not t.trigger.custom then item(true, "Completes itself when " .. trigger_text(t.trigger)) end
  local rt = t.research_trigger
  if rt and rt.type == "craft-item" then item(true, "Researched by crafting `" .. rt.item .. "`")
  elseif rt and rt.type == "build-entity" then item(true, "Researched by building `" .. rt.entity .. "`")
  elseif rt then item(true, "Researched by a `" .. rt.type .. "` trigger") end
  for i, l in ipairs(levels) do
    local prefix = #levels > 1 and ("level " .. i .. " ") or ""
    for _, k in ipairs(sorted_keys(l.detector or {})) do
      item(true, capital(string.format("%ssets `%s = %s`", prefix, k, value(l.detector[k]))))
    end
  end
  for _, class in ipairs(sorted_keys(t.class_detector or {})) do
    local params = t.class_detector[class]
    for _, k in ipairs(sorted_keys(params)) do
      -- The detector classes of shared/detectors.lua, and the KAGRA type
      -- (scripts/detector/underground.lua); any other key waits for its class.
      local known = CLASS[class] ~= nil
      item(known, string.format("For %s detectors, sets `%s = %s`%s", CLASS[class] or class, k, value(params[k]),
        known and "" or ", which waits for that detector class"))
    end
  end
  for _, r in ipairs(t.recipes or {}) do item(true, "Unlocks `" .. r .. "`") end
  for _, term in ipairs(t.reveals or {}) do item(true, "Shows the `" .. term .. "` noise term") end
  if revealed_by[t.name] then item(true, string.format("Reveals %d technologies", revealed_by[t.name])) end
  for _, c in ipairs(t.completes or {}) do item(true, "Also completes `" .. c .. "`") end
  for _, e in ipairs(t.effects or {}) do
    if e.type == "change-recipe-productivity" then
      item(true, string.format("Raises the productivity of `%s` by %g%%", e.recipe, 100 * e.change))
    end
  end
  for i, l in ipairs(levels) do
    local prefix = #levels > 1 and ("level " .. i .. " ") or ""
    for _, r in ipairs(l.rewards or {}) do
      local amount = r.modifier and string.format(" %+g", r.modifier) or ""
      item(true, capital(string.format("%sgives `%s`%s", prefix, r.type, amount)))
    end
  end
end

------------------------------------------------------------------------------
-- Counting
------------------------------------------------------------------------------

-- One entry per file: a technology in levels has one file for all its levels.
local techs, levels_of = {}, {}
for _, t in ipairs(T.all) do
  if not levels_of[t.module] then
    levels_of[t.module] = {}
    techs[#techs + 1] = t
  end
  table.insert(levels_of[t.module], t)
end

local count = {}
for _, t in ipairs(techs) do count["tech " .. t.status] = (count["tech " .. t.status] or 0) + 1 end
for _, p in ipairs(Parts.list) do count["part " .. p.status] = (count["part " .. p.status] or 0) + 1 end
local function n(k) return count[k] or 0 end
local units = #techs + #Parts.list
local score = n("tech done") + n("tech partial") / 2 + n("part working") + n("part partial") / 2
local percent = math.floor(1000 * score / units + 0.5) / 10
local summary = string.format("Technologies: %d of %d done and %d partly done. Parts: %d of %d working and %d partly working.",
  n("tech done"), #techs, n("tech partial"), n("part working"), #Parts.list, n("part partial"))

-- A finished entry must have no tasks left.
local wrong = {}
for _, t in ipairs(techs) do
  if t.status == "done" and (#t.todo > 0 or markers_in[file_of(t.module)]) then
    wrong[#wrong + 1] = t.id .. " is done but has tasks left"
  end
end
for _, p in ipairs(Parts.list) do
  if p.status == "working" and (#p.todo > 0 or markers_in[file_of(p.module)]) then
    wrong[#wrong + 1] = p.name .. " is working but has tasks left"
  end
end

------------------------------------------------------------------------------
-- TODO.md body
------------------------------------------------------------------------------

local ERA_TITLE = {[0] = "Era 0, prologue", [1] = "Era 1, prototypes", [2] = "Era 2, kilometre detectors",
                   K = "KAGRA track", [3] = "Era 3, third generation"}

w("## Technologies")
for _, era in ipairs(T.ERAS) do
  w()
  w("### " .. ERA_TITLE[era.key])
  w()
  for _, t in ipairs(techs) do
    if t.era == era.key then
      local path = file_of(t.module)
      local title = names["technology-name." .. (t.locale_key or t.name)] or t.name
      item(t.status == "done", string.format("**%s %s** (%s) %s", t.id, title, t.status, link(path)), 0)
      effects_of(t, levels_of[t.module])
      for _, line in ipairs(t.done) do item(true, line) end
      for _, line in ipairs(t.todo) do item(false, line) end
      for _, m in ipairs(markers_in[path] or {}) do item(false, m.note .. " " .. link(m.path, m.line)) end
    end
  end
end

w()
w("## Parts")
w()
for _, p in ipairs(Parts.list) do
  local path = file_of(p.module)
  local title = names["item-name." .. p.name] or p.name
  item(p.status == "working", string.format("**%s** `%s` (%s) %s", title, p.name, p.status, link(path)), 0)
  item(true, "Can be crafted" .. ((p.kind == "building" or p.kind == "machine") and " and built" or ""))
  for _, line in ipairs(p.done) do item(true, line) end
  for _, line in ipairs(p.todo) do item(false, line) end
  for _, m in ipairs(markers_in[path] or {}) do item(false, m.note .. " " .. link(m.path, m.line)) end
end

w()
w("## In the code")
w()
for _, m in ipairs(markers) do
  item(false, string.format("**%s** %s %s", m.kind, m.note, link(m.path, m.line)), 0)
end

w()
w("## Art")
w()
w("### Technology icons")
w()
for _, era in ipairs(T.ERAS) do
  for _, t in ipairs(techs) do
    if t.era == era.key then
      local title = names["technology-name." .. (t.locale_key or t.name)] or t.name
      item(not icon_todo[file_of(t.module)], string.format("%s %s", t.id, title), 0)
    end
  end
end
w()
w("### Parts")
w()
for _, p in ipairs(Parts.list) do
  item(p.graphics ~= nil, names["item-name." .. p.name] or p.name, 0)
end
if #art_markers > 0 then
  w()
  w("### Elsewhere")
  w()
  for _, m in ipairs(art_markers) do item(false, m.note .. " " .. link(m.path, m.line), 0) end
end

------------------------------------------------------------------------------
-- TODO.md header, now that the items are counted
------------------------------------------------------------------------------

local body = out
out = {}
w("# TODO")
w()
w("<!-- Generated by `just todo` from tech/, parts/ and the TODO markers in the code. Do not edit it by hand. Edit the file an item names, then run `just todo`. -->")
w()
w(string.format("The mod is %.1f%% complete. %s", percent, summary))
w(string.format("This list has %d %s and %d %s.", ticks, YES, crosses, NO))
w()
w("A technology that is done or a part that works counts 1 towards the percentage, one that is partly done counts a half, and art does not count.")
w("The ticked items under a technology are what its file sets, which the game reads, and the tasks in its `done` list.")
w("To finish a task, move its line from the `todo` list to the `done` list of the file it names, or delete its `TODO(...)` comment, and run `just todo`.")
w("[AGENTS.md](AGENTS.md) describes the workflow.")
w()
for _, line in ipairs(body) do w(line) end
local todo_md = table.concat(out, "\n") .. "\n"

------------------------------------------------------------------------------
-- README.md
------------------------------------------------------------------------------

local START, STOP = "<!-- progress -->", "<!-- /progress -->"
local readme = assert(read("README.md"), "no README.md")
local a, b = readme:find(START, 1, true)
local c = readme:find(STOP, 1, true)
assert(a and c and c > b, "README.md needs the markers " .. START .. " and " .. STOP)
local filled = math.floor(percent / 5 + 0.5)
local bar = string.rep("█", filled) .. string.rep("░", 20 - filled)
local progress = string.format("\n**%.1f%% complete** `%s`\n\n%s [TODO.md](TODO.md) lists everything, with %d %s and %d %s.\n",
  percent, bar, summary, ticks, YES, crosses, NO)
local new_readme = readme:sub(1, b) .. progress .. readme:sub(c)

------------------------------------------------------------------------------
-- Write or check
------------------------------------------------------------------------------

if #wrong > 0 then
  print("wrong status: " .. table.concat(wrong, ", "))
  os.exit(1)
end
if mode == "check" then
  local stale = {}
  if read("TODO.md") ~= todo_md then stale[#stale + 1] = "TODO.md" end
  if readme ~= new_readme then stale[#stale + 1] = "README.md" end
  if #stale > 0 then
    print("out of date: " .. table.concat(stale, ", ") .. ". Run `just todo`.")
    os.exit(1)
  end
  print(string.format("TODO.md and README.md are up to date (%.1f%% complete)", percent))
else
  local fh = assert(io.open(root .. "/TODO.md", "wb"))
  fh:write(todo_md)
  fh:close()
  fh = assert(io.open(root .. "/README.md", "wb"))
  fh:write(new_readme)
  fh:close()
  print(string.format("wrote TODO.md and README.md: %.1f%% complete, %d %s and %d %s", percent, ticks, YES, crosses, NO))
end
