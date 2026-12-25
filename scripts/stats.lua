--[[
The observatory's statistics, kept as the game keeps its production statistics: for each
force, a set of series, and for each series a ring of buckets at each of several time scales,
from a minute to 250 hours. scripts/gui/observatory.lua draws them.

A series is a flow, counted as it happens (strain data written, detections), or a gauge,
read once a second (a detector's range). A flow's bucket holds what happened in it; a
gauge's bucket holds its mean over the bucket.

Series are grouped by kind: "strain" by item name, "detections" by source key, and
"range" by the vertex chamber's unit number.
]]

local S = {}

-- Each scale: its name, the seconds in one bucket, and how many buckets it keeps.
S.SCALES = {
  {name = "1m", seconds = 1, count = 60},
  {name = "10m", seconds = 5, count = 120},
  {name = "1h", seconds = 30, count = 120},
  {name = "10h", seconds = 300, count = 120},
  {name = "50h", seconds = 1500, count = 120},
  {name = "250h", seconds = 7500, count = 120},
}
S.KINDS = {strain = "flow", detections = "flow", range = "gauge"}

local function root()
  storage.observatory_stats = storage.observatory_stats or {}
  return storage.observatory_stats
end

-- The series of a force's kind and name, made if it is new.
local function series(force_index, kind, name)
  local r = root()
  r[force_index] = r[force_index] or {}
  local f = r[force_index]
  f[kind] = f[kind] or {}
  local s = f[kind][name]
  if not s then
    s = {pending = 0, total = 0, scales = {}}
    for i, sc in ipairs(S.SCALES) do
      s.scales[i] = {buf = {}, head = 0, acc = 0, n = 0}
    end
    f[kind][name] = s
  end
  return s
end

-- A flow: amount more of name happened just now.
function S.add(force_index, kind, name, amount)
  if not amount or amount <= 0 then return end
  local s = series(force_index, kind, name)
  s.pending = s.pending + amount
  s.total = s.total + amount
end

-- A gauge: name reads value this second.
function S.set(force_index, kind, name, value)
  series(force_index, kind, name).pending = value or 0
end

-- Once a second: each series' reading for the second goes into every scale, and each
-- scale whose bucket is full pushes it. A flow's reading starts again from nothing; a
-- gauge keeps its reading until it is set again, unless clear says otherwise.
function S.tick(tick)
  local second = math.floor(tick / 60)
  for _, f in pairs(root()) do
    for kind, list in pairs(f) do
      local flow = S.KINDS[kind] == "flow"
      for _, s in pairs(list) do
        local value = s.pending
        if flow then s.pending = 0 end
        for i, sc in ipairs(S.SCALES) do
          local b = s.scales[i]
          b.acc = b.acc + value
          b.n = b.n + 1
          if (second + 1) % sc.seconds == 0 then
            b.head = b.head % sc.count + 1
            b.buf[b.head] = flow and b.acc or b.acc / b.n
            b.acc, b.n = 0, 0
          end
        end
      end
    end
  end
end

-- A gauge whose source is gone, such as a removed detector, reads nothing from now on.
function S.clear(kind, name)
  for _, f in pairs(root()) do
    local s = f[kind] and f[kind][name]
    if s then s.pending = 0 end
  end
end

-- The buckets of one series at scale i, oldest first, with nil for those not yet filled.
function S.values(s, i)
  local sc, b = S.SCALES[i], s.scales[i]
  local out = {}
  for k = 1, sc.count do
    out[k] = b.buf[(b.head + k - 1) % sc.count + 1]
  end
  return out
end

-- The series of one of a force's kinds: {name = series}.
function S.list(force_index, kind)
  local f = root()[force_index]
  return f and f[kind] or {}
end

-- The detectors' ranges, once a second: a locked detector's range, or nothing.
function S.sample_ranges(vertices)
  for id, v in pairs(vertices) do
    if v.entity.valid then
      S.set(v.entity.force.index, "range", id, v.locked and v.last and v.last.range or 0)
    end
  end
end

return S
