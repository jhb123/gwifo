--[[
Pulsar timing arrays (3.8; Hellings & Downs 1983; Agazie et al. 2023). A gravitational-wave
background at nanohertz frequencies shifts the arrival times of pulses from millisecond
pulsars, in a pattern that depends on how far apart on the sky the pulsars are. Radio
telescopes spread far apart time many pulsars for years to find it.

In the game a force that has researched 3.8 times pulsars with its radars. Each working
radar adds a second of timing each second, once the force has at least RADARS of them
spread over SPREAD tiles or more. When the timing reaches SECONDS, the force finds the
Hellings-Downs pattern: its labs gain BONUS productivity, once. Game choices, all.
]]

local TechRuntime = require("scripts.tech_runtime")

local P = {}

P.TECH = "gw-pulsar-timing-arrays"
P.RADARS = 4
P.SPREAD = 500
P.SECONDS = 4 * 30 * 60
P.BONUS = 0.1
P.EVERY = 10   -- seconds between counts

-- A force's working radars: how many, and how far apart the furthest two are.
local function radars(force)
  local n, spread, pts = 0, 0, {}
  for _, surface in pairs(game.surfaces) do
    for _, r in pairs(surface.find_entities_filtered{type = "radar", force = force}) do
      if r.status == defines.entity_status.working then
        n = n + 1
        pts[#pts + 1] = {surface.index, r.position.x, r.position.y}
      end
    end
  end
  -- The span of the array: the diagonal of the box round the radars on each surface.
  local box = {}
  for _, p in ipairs(pts) do
    local b = box[p[1]] or {p[2], p[3], p[2], p[3]}
    b[1], b[2], b[3], b[4] = math.min(b[1], p[2]), math.min(b[2], p[3]), math.max(b[3], p[2]), math.max(b[4], p[3])
    box[p[1]] = b
  end
  for _, b in pairs(box) do spread = math.max(spread, math.sqrt((b[3] - b[1]) ^ 2 + (b[4] - b[2]) ^ 2)) end
  return n, spread
end

-- Count the timing, every EVERY seconds.
function P.update(tick)
  if tick % (P.EVERY * 60) ~= 0 then return end
  for _, force in pairs(game.forces) do
    local t = force.technologies[P.TECH]
    local stats = t and t.researched and TechRuntime.stats(force)
    if stats and not stats.pta_found then
      local n, spread = radars(force)
      stats.pta_radars, stats.pta_spread = n, spread
      if n >= P.RADARS and spread >= P.SPREAD then
        stats.pta_seconds = (stats.pta_seconds or 0) + n * P.EVERY
        if stats.pta_seconds >= P.SECONDS then
          stats.pta_found = true
          force.laboratory_productivity_bonus = force.laboratory_productivity_bonus + P.BONUS
          force.print({"gw.pta-found", string.format("%.0f", 100 * P.BONUS)})
        end
      end
    end
  end
end

return P
