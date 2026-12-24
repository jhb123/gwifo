-- What is left to do: every technology and part that is not finished, with its todo list,
-- and the TODO(art) markers in the code. Run with `just status`, or `just status todo`
-- (or partial, placeholder) for one status, or `just status 1.13` for one technology.
-- Plain Lua; no game needed.
package.path = arg[1] .. "/?.lua;" .. package.path
local T = require("shared.techtree")
local Parts = require("shared.parts")
local want = arg[2]

local function file_of(t) return (t.module or ""):gsub("%.", "/") .. ".lua" end

local function show(t)
  print(string.format("%-6s %-44s %-8s %s", t.id, t.name, t.status, file_of(t)))
  for _, line in ipairs(t.todo or {}) do print("         - " .. line) end
end

-- One technology by id (each level of a levelled one) or name.
local one = want and (T.by_id[want] or {T.by_name[want] or T.by_name["gw-" .. want]})
if one and #one > 0 then
  for _, t in ipairs(one) do show(t) end
  return
end

local counts, seen = {}, {}
for _, t in ipairs(T.all) do
  -- Levels share a file: show each once.
  local key = t.module or t.name
  if not seen[key] then
    seen[key] = true
    counts[t.status] = (counts[t.status] or 0) + 1
    if (want and t.status == want) or (not want and t.status ~= "done") then show(t) end
  end
end

print("")
for _, part in ipairs(Parts.list) do
  counts["part " .. part.status] = (counts["part " .. part.status] or 0) + 1
  if (want and part.status == want) or (not want and part.status ~= "working") then
    print(string.format("%-6s %-44s %-8s %s", "part", part.name, part.status, part.module:gsub("%.", "/") .. ".lua"))
    for _, line in ipairs(part.todo) do print("         - " .. line) end
  end
end

local keys = {}
for k in pairs(counts) do keys[#keys + 1] = k end
table.sort(keys)
local summary = {}
for _, k in ipairs(keys) do summary[#summary + 1] = counts[k] .. " " .. k end
print("\n" .. table.concat(summary, ", "))
