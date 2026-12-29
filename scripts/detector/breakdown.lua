--[[
What the factory costs a detector: for each kind of machine, train or blast that shakes its
test masses, its share of the ground noise, where the loudest of its kind is, and the range the
detector would gain if all of that kind fell silent. The Environment view of a vertex chamber's
window shows it (scripts/gui/environment_view.lua).

It adds up the noise again for each kind and walks every source, so it runs only while a player looks at it,
and then once in PERIOD ticks for each detector.
]]

local N = require("scripts.noise")
local Env = require("scripts.environment")
local S = require("scripts.detector.state")

local B = {}

B.PERIOD = 120
-- The most kinds whose range is worked out, the loudest first.
B.MAX_KINDS = 12

--[[
A detector's breakdown, or nil if it has no noise curve:
  tick     when it was worked out
  v_rms    ground velocity below 10 Hz, m/s
  range    the detector's range in Mpc, by itself and not as part of a xylophone
  quiet    its range with the whole factory silent
  rows     {label = "kind|name", share, count, gain (Mpc), target = entity or nil, x, y,
            distance (tiles), station = localised name}, the costliest first
]]
function B.get(v)
  local ev = v.last
  if not (ev and ev.curve and ev.env) then return nil end
  local old = v.breakdown
  if old and game.tick - old.tick < B.PERIOD then return old end
  local parts = Env.breakdown(v.unit, S.DT)
  if not parts then return nil end
  local range_with = N.range_by_env(ev.curve, ev.p, ev.config)
  local range = range_with(parts.total)
  local out = {tick = game.tick, v_rms = parts.total.v_rms, range = range, quiet = range_with(nil), rows = {}}
  for i, part in ipairs(parts.list) do
    if i > B.MAX_KINDS then break end
    local at = part.loudest or {}
    local arm = at.station and at.station > 1 and ev.arms[at.station - 1]
    out.rows[i] = {
      label = part.label, share = part.share, count = part.count,
      gain = math.max(0, range_with(parts.without(part.label)) - range),
      target = at.entity, x = at.x, y = at.y, distance = at.distance,
      station = at.station and S.chamber_name(v.entity, ev.arms, arm and arm.end_station or v.entity),
    }
  end
  table.sort(out.rows, function(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    if a.share ~= b.share then return a.share > b.share end
    return a.label < b.label
  end)
  v.breakdown = out
  return out
end

return B
