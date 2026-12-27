--[[
The event catalogue: what a force has detected, after the LIGO-Virgo-KAGRA collaborations' GWTC.
scripts/gui/catalogue.lua shows it.

A good network makes a detection every second, so the catalogue keeps the last RECENT of them, and
for good those worth remembering: the first, the loudest of each kind, and those with an object in
a mass gap.

storage.catalogue[force index] = {
  total    how many there have been
  counts   [source] = how many
  recent   [n] = event, for the last RECENT values of n
  first    the force's first detection, if it was made since the game had a catalogue
  loudest  [source] = event
  gaps     the first GAPS events in a mass gap, in order
}
An event is {n, tick, name, source, snr (the network's), masses, mass_gap, heard = {{name, snr}},
the loudest first}. It keeps the detectors' names of the time, as they may be renamed or gone.
Detections made up by /gw-event are not in it.
]]

local M = {}

M.RECENT, M.GAPS = 500, 100
local DAY = 25000   -- ticks

-- An event is named as the real ones are, by its date and time: GW014_0341 came on the fourteenth
-- day at 03:41. A day has 1440 minutes in 25000 ticks, and detectors are updated each 60, so no
-- two of a force's events share a name.
function M.name_at(tick)
  local minutes = math.floor((tick % DAY) * 1440 / DAY)
  return string.format("GW%03d_%02d%02d", math.floor(tick / DAY) + 1, math.floor(minutes / 60), minutes % 60)
end

function M.of(force)
  return storage.catalogue and storage.catalogue[force.index]
end

-- Add a detection. heard: {{name, snr}} for each detector that heard it. first: whether it is the
-- force's first ever.
function M.add(force, detection, heard, first)
  storage.catalogue = storage.catalogue or {}
  local cat = storage.catalogue[force.index]
  if not cat then
    cat = {total = 0, counts = {}, recent = {}, loudest = {}, gaps = {}}
    storage.catalogue[force.index] = cat
  end
  table.sort(heard, function(a, b)
    if a.snr ~= b.snr then return a.snr > b.snr end
    return a.name < b.name
  end)
  local source = detection.source
  cat.total = cat.total + 1
  cat.counts[source] = (cat.counts[source] or 0) + 1
  local event = {n = cat.total, tick = game.tick, name = M.name_at(game.tick), source = source, snr = detection.snr,
                 masses = detection.masses, mass_gap = detection.mass_gap, heard = heard}
  cat.recent[event.n] = event
  cat.recent[event.n - M.RECENT] = nil
  if first then cat.first = event end
  local loudest = cat.loudest[source]
  if not loudest or event.snr > loudest.snr then cat.loudest[source] = event end
  if event.mass_gap and #cat.gaps < M.GAPS then cat.gaps[#cat.gaps + 1] = event end
end

-- The events worth remembering, the newest first.
function M.highlights(cat)
  local out, seen = {}, {}
  local function add(event)
    if event and not seen[event.n] then
      seen[event.n] = true
      out[#out + 1] = event
    end
  end
  add(cat.first)
  for _, event in pairs(cat.loudest) do add(event) end
  for _, event in ipairs(cat.gaps) do add(event) end
  table.sort(out, function(a, b) return a.n > b.n end)
  return out
end

return M
