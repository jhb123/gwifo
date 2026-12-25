--[[
Weber bars at run time (parts/weber_bar.lua, techtree.md 0.6 to 0.8).

A bar is a crafting machine whose fixed recipe writes basic strain data. Once a second
this module decides whether each bar may run, and adds the extra data a distant partner
earns:

  0.6  Each bar hears the ground through the environment model (scripts/environment.lua)
       as a detector with one station. Above LIMIT at its resonance, the factory's noise
       swamps a wave's ring, and the bar stops with a red status that names the loudest
       machine. Ground motion near 1660 Hz dies out within tens of tiles, so the bar's
       isolation is distance from the factory.
  0.7  With Coincidence between distant bars researched, each bar that is running gains
       extra data from its best running partner on the same force: the partner's
       separation credit (shared/network.lua) for each unit it writes, so a partner
       1000 tiles away doubles its output and one beside it adds a quarter.
  0.8  With Independent bars researched, once era 1 is open, the bars run one second in
       five (TRICKLE): their events were never confirmed.
]]

local Env = require("scripts.environment")
local Stats = require("scripts.stats")
local W = require("shared.network")

local B = {}

B.NAME = "gw-weber-bar"
B.DATA = "gw-basic-strain-data"
B.FREQ = 1660        -- Hz, the resonance of Weber's aluminium bars
B.LIMIT = 1e-15      -- m/sqrt(Hz) of ground motion at the resonance (game choice): a running
                     -- lab, drill or boiler stops a bar from 12 tiles, an assembler from 8
B.TRICKLE = 0.2      -- the share of seconds a bar runs once 0.8 applies (game choice)
B.COINCIDENCE = "gw-bar-coincidence"
B.INDEPENDENT = "gw-independent-bars"
B.ERA1 = "gw-interferometric-detection"

function B.init()
  storage.weber_bars = storage.weber_bars or {}
end

function B.register(entity)
  if not (entity and entity.valid and entity.name == B.NAME) then return end
  local unit = entity.unit_number
  if storage.weber_bars[unit] then return end
  local p = entity.position
  storage.weber_bars[unit] = {entity = entity, unit = unit, x = p.x, y = p.y, surface = entity.surface.index,
                              finished = entity.products_finished, credit = 0, phase = 0}
  Env.set_vertex(unit, entity.surface.index, {{x = p.x, y = p.y, arms = {{x = 1, y = 0}}}})
end

function B.scan_all()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = B.NAME}) do B.register(e) end
  end
end

local function researched(force, name)
  local tech = force.technologies[name]
  return tech and tech.researched
end

local function label_of(group)
  if not group then return {"gw.weber-unknown-source"} end
  local proto = prototypes.entity[group.name]
  return proto and proto.localised_name or group.name
end

-- Whether the bar may run this second, and the status it shows.
local function decide(bar, force)
  local e = bar.entity
  local noise, group = Env.band(bar.unit, B.FREQ)
  bar.noise = noise
  if noise > B.LIMIT then
    return false, {diode = defines.entity_status_diode.red,
                   label = {"gw.weber-too-noisy", label_of(group), string.format("%.1g", noise)}}
  end
  if researched(force, B.INDEPENDENT) and researched(force, B.ERA1) then
    bar.phase = (bar.phase or 0) + B.TRICKLE
    if bar.phase < 1 then
      return false, {diode = defines.entity_status_diode.yellow, label = {"gw.weber-trickle"}}
    end
    bar.phase = bar.phase - 1
  end
  return true, nil
end

-- The best partner of each running bar: the highest separation credit among the other
-- running bars of its force.
local function partners(running)
  local best = {}
  for unit, bar in pairs(running) do
    local force = bar.entity.force
    local credit, distance = 0, nil
    for other_unit, other in pairs(running) do
      if other_unit ~= unit and other.entity.force == force then
        local d = other.surface == bar.surface and math.sqrt((other.x - bar.x) ^ 2 + (other.y - bar.y) ^ 2) or nil
        local c = d and W.separation_credit(d) or 1
        if c > credit then credit, distance = c, d end
      end
    end
    if credit > 0 then best[unit] = {credit = credit, distance = distance} end
  end
  return best
end

local function add_data(bar, amount)
  bar.credit = (bar.credit or 0) + amount
  local whole = math.floor(bar.credit)
  if whole < 1 then return end
  local inserted = bar.entity.get_output_inventory().insert{name = B.DATA, count = whole}
  Stats.add(bar.entity.force.index, "strain", B.DATA, inserted)
  bar.credit = bar.credit - whole
  if inserted > 0 then
    bar.entity.force.get_item_production_statistics(bar.entity.surface).on_flow(B.DATA, inserted)
  end
end

function B.update()
  local bars = storage.weber_bars
  local running = {}
  for unit, bar in pairs(bars) do
    local e = bar.entity
    if not e.valid then
      Env.remove_vertex(unit)
      bars[unit] = nil
    else
      local run, status = decide(bar, e.force)
      e.disabled_by_script = not run
      e.custom_status = status
      -- A bar listens while it has power, even in a second it does not record.
      if run and e.status == defines.entity_status.working then running[unit] = bar end
    end
  end

  local best = partners(running)
  for unit, bar in pairs(bars) do
    local e = bar.entity
    local made = e.products_finished - (bar.finished or 0)
    bar.finished = e.products_finished
    local partner = best[unit]
    bar.partner = partner
    if partner and researched(e.force, B.COINCIDENCE) then
      if made > 0 then add_data(bar, made * partner.credit) end
      if not e.custom_status then
        e.custom_status = {diode = defines.entity_status_diode.green,
                           label = partner.distance
                             and {"gw.weber-coincidence", math.floor(partner.distance + 0.5),
                                  string.format("%d", math.floor(partner.credit * 100 + 0.5))}
                             or {"gw.weber-coincidence-far"}}
      end
    end
  end
end

return B
