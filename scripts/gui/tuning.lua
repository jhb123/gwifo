--[[
The dials under the status panel: choices that research opens on a detector, rather than
better numbers (mechanics.md, "Noise curve and sensitivity").

  sr_freq, sr_q    the Mizuno limit (1.20): where a detuned signal-recycling mirror puts the
                   peak of the sensitivity, and how much narrower it makes the band
  squeeze_angle    the two-photon formalism (1.30): which quadrature the squeezer squeezes,
                   while there is no filter cavity to rotate it
  readout_angle    balanced homodyne readout (2.32): how far from the phase quadrature the
                   readout looks

Each detector keeps its settings in v.tuning, which scripts/detector/evaluate.lua copies into
the configuration that scripts/noise.lua reads. Angles are kept in radians.
]]

local M = {}

local FLOW = "gw_dials"
local PREFIX = "gw_dial_"

-- Each dial: its slider's range in the units it shows, and how to turn that into the value
-- the noise model reads.
local DEG = math.pi / 180
M.DIALS = {
  {key = "sr_freq", min = 0, max = 500, step = 5, default = 0, scale = 1, format = "%.0f Hz"},
  {key = "sr_q", min = 1, max = 10, step = 0.5, default = 1, scale = 1, format = "×%.1f"},
  {key = "squeeze_angle", min = 0, max = 90, step = 5, default = 0, scale = DEG, format = "%.0f°"},
  {key = "readout_angle", min = 0, max = 60, step = 1, default = 0, scale = DEG, format = "%.0f°"},
}
local BY_KEY = {}
for _, d in ipairs(M.DIALS) do BY_KEY[d.key] = d end

-- Which dials a detector's evaluation opens, by key.
function M.available(ev)
  local p = ev and ev.p
  if not p then return {} end
  local open = {}
  if p.sr_detuning then open.sr_freq, open.sr_q = true, true end
  if p.squeeze_angle and p.squeeze_db > 0 and not p.squeeze_fd then open.squeeze_angle = true end
  if p.readout == "bhd" then open.readout_angle = true end
  return open
end

local function signature(open)
  local keys = {}
  for _, d in ipairs(M.DIALS) do if open[d.key] then keys[#keys + 1] = d.key end end
  return table.concat(keys, ",")
end

local function shown(d, value) return string.format(d.format, value / d.scale) end

-- Build or keep the dials of detector v under the panel `outer`.
function M.sync(outer, v, ev)
  local open = M.available(ev)
  local sig = signature(open)
  local flow = outer[FLOW]
  if flow and flow.tags.sig == sig and flow.tags.unit == v.unit then return end
  if flow then flow.destroy() end
  if sig == "" then return end
  flow = outer.add{type = "flow", name = FLOW, direction = "vertical", tags = {sig = sig, unit = v.unit}}
  flow.add{type = "line"}
  local title = flow.add{type = "label", caption = {"gw.dial-title"}}
  title.style.font = "default-bold"
  v.tuning = v.tuning or {}
  for _, d in ipairs(M.DIALS) do
    if open[d.key] then
      local value = v.tuning[d.key] or d.default * d.scale
      local row = flow.add{type = "flow", direction = "horizontal"}
      row.style.vertical_align = "center"
      local label = row.add{type = "label", caption = {"gw.dial-" .. d.key}, tooltip = {"gw.dial-" .. d.key .. "-tip"}}
      label.style.width = 220
      row.add{type = "slider", name = PREFIX .. d.key, minimum_value = d.min, maximum_value = d.max,
              value_step = d.step, value = value / d.scale, tags = {unit = v.unit, key = d.key}}
      row.add{type = "label", name = PREFIX .. d.key .. "_value", caption = shown(d, value)}
    end
  end
end

-- A slider moved. Returns true if it was one of the dials.
function M.on_value_changed(element)
  if not (element.valid and element.name:sub(1, #PREFIX) == PREFIX) then return false end
  local key, unit = element.tags.key, element.tags.unit
  local d = BY_KEY[key]
  local v = d and storage.vertices[unit]
  if not v then return false end
  v.tuning = v.tuning or {}
  v.tuning[key] = element.slider_value * d.scale
  local readout = element.parent[PREFIX .. key .. "_value"]
  if readout then readout.caption = shown(d, v.tuning[key]) end
  return true
end

return M
