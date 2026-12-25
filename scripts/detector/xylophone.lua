--[[
The xylophone (3.4; Hild et al. 2010): two detectors on one site split the band, one warm at
high power for high frequencies and one cold at low power for low frequencies, and their
noise curves combine. Two locked kilometre detectors of a force that has researched 3.4,
with main chambers within REACH tiles, at least one of them with test masses below COLD,
observe as one: each gets the range of the combined curve, whose noise at each frequency is
that of the two together, 1 / sqrt(1/a^2 + 1/b^2).
]]

local N = require("scripts.noise")
local Strain = require("shared.strain_data")
local S = require("scripts.detector.state")

local X = {}

X.TECH = "gw-xylophone"
X.REACH = 40
X.COLD = 200

local function cold(ev) return ev.cryo and ev.cryo.temperature < X.COLD end

local function combine(a, b)
  local total = {}
  for i = 1, #a.total do total[i] = 1 / math.sqrt(a.total[i] ^ -2 + b.total[i] ^ -2) end
  return {freqs = a.freqs, total = total}
end

-- Pair up the xylophones among the detectors, once their lock is settled.
function X.update(vertices)
  local by_force = {}
  for _, v in pairs(vertices) do
    if v.entity.valid and v.last then
      v.last.xylophone = nil
      if v.locked and v.last.curve and S.class_of(v) == S.KM then
        local force = v.entity.force
        local t = force.technologies[X.TECH]
        if t and t.researched then
          by_force[force.index] = by_force[force.index] or {}
          table.insert(by_force[force.index], v)
        end
      end
    end
  end
  for _, list in pairs(by_force) do
    for i, a in ipairs(list) do
      for j = i + 1, #list do
        local b = list[j]
        local pa, pb = a.entity.position, b.entity.position
        if not a.last.xylophone and not b.last.xylophone and a.entity.surface == b.entity.surface
            and (pa.x - pb.x) ^ 2 + (pa.y - pb.y) ^ 2 <= X.REACH ^ 2 and (cold(a.last) or cold(b.last)) then
          local range = N.range(combine(a.last.curve, b.last.curve))
          for _, pair in ipairs({{a, b}, {b, a}}) do
            local ev = pair[1].last
            ev.xylophone = {name = pair[2].name, unit = pair[2].unit, alone = ev.range}
            ev.range = range
            ev.rate = Strain.detection_rate(range)
            ev.basic_rate = Strain.basic_rate(range)
          end
        end
      end
    end
  end
end

return X
