--[[
The seismic survey: an overlay, in the world and on the map, that colours the ground round a
force's geophones by how much of its range a detector would keep with a chamber there. Ground that
no geophone hears stays blank. It is an option of the map view, which shows while the map is open,
and holding a vertex chamber turns it on for as long as the chamber is held, for that class of
detector.

The game lets no mod add to its own map options, so a button of the mod's stands at the top left
while a player has the map open. storage.survey_on[player_index] is whether the option is on.

A script cannot read where the cursor is, so the answer is the colour of the ground. The window
says what each colour stands for, and a caption that the game keeps at the cursor what they show.

storage.surveys[player_index] is a player's survey:
  manual, held    why it is on: the map option, or the class of the chamber in hand
  class, surface  what it is worked out for
  cells           ["x,y"] = {fill, chart, share}: what is drawn, and the share of its range it stands for
  sweep           {cells, next, x, y}: the cells to work out, the next of them, and where the
                  player looked from
  heard, blocks   when the machines were last listened to, and what was heard
  ref             the detector it asks for (scripts/siting.lua)
  any, version    whether a geophone hears this ground, and the state of the geophones it knows
A sweep works out a few cells a tick, from the player outwards, and starts again when a geophone
comes or goes, when the player moves on, or when what it heard is old.

storage.geophones = {list = {[unit_number] = entity}, version}: every geophone, for all forces.

Trains are heard only as they pass, so while any survey is on, storage.survey_trains keeps where
the moving carriages have been. The longer the survey listens, the better it knows the railway.
]]

local G = require("scripts.ground")
local Env = require("scripts.environment")
local Siting = require("scripts.siting")
local S = require("scripts.detector.state")
local Detectors = require("shared.detectors")
local BANDS = require("shared.survey_bands")
local Parts = require("shared.parts")
local W = require("scripts.gui.widgets")

local M = {}

M.WINDOW, M.CLOSE = "gw_survey", "gw_survey_close"
M.OPTION, M.TOGGLE = "gw_survey_option", "gw_survey_toggle"   -- the map option's frame and button
local LOOK = 10       -- ticks between looks at who has the map open
M.CELL = 16           -- tiles
M.GEOPHONE = "gw-seismometer"
M.RADIUS = Parts.by_name[M.GEOPHONE].radius   -- tiles that a geophone hears round it
local FOLLOW = 128    -- tiles the player moves before an unfinished sweep starts again from there
local FRESH = 300     -- ticks from one sweep's start to the next
local BIN = 8         -- tiles; sources this close together are summed
-- How much is done a tick for all players together, in blocks times cells, and the most cells.
local WORK, MOST_CELLS = 2000, 8
-- Seconds of trains remembered before the oldest start to fade.
local MEMORY = 600
-- The arm length asked about, in tiles, for a force with no detector of the class.
local ARMS = {km = 200, prototype = 10}

-- Not in storage: each is a pure function of its key.
local profiles = {}
local function profile(key, b)
  local rows = profiles[key]
  if not rows then rows = {}; profiles[key] = rows end
  if not rows[b] then
    local train = storage.survey_trains.states[key]
    rows[b] = Siting.profile(Env.survey_psd(key, train), b)
  end
  return rows[b]
end

local function init()
  storage.surveys = storage.surveys or {}
  storage.survey_on = storage.survey_on or {}
  storage.survey_trains = storage.survey_trains or {states = {}, surfaces = {}}
  if not storage.geophones then
    storage.geophones = {list = {}, version = 0}
    for _, surface in pairs(game.surfaces) do
      for _, e in pairs(surface.find_entities_filtered{name = M.GEOPHONE}) do storage.geophones.list[e.unit_number] = e end
    end
  end
end

------------------------------------------------------------------------------
-- The geophones
------------------------------------------------------------------------------

function M.on_built(entity)
  if entity.name ~= M.GEOPHONE then return end
  init()
  storage.geophones.list[entity.unit_number] = entity
  storage.geophones.version = storage.geophones.version + 1
end

-- Forget the geophones that are gone, however they went.
local function check_geophones()
  local g = storage.geophones
  for unit, e in pairs(g.list) do
    if not e.valid then
      g.list[unit] = nil
      g.version = g.version + 1
    end
  end
end

-- The positions of a force's geophones on a surface.
local function geophones(force, surface_index)
  local out = {}
  for _, e in pairs(storage.geophones.list) do
    if e.valid and e.surface_index == surface_index and e.force == force then out[#out + 1] = e.position end
  end
  return out
end

-- The cells whose middle is within a geophone's reach, the nearest to `from` first, and the same
-- cells by id.
local function covered(force, surface_index, from)
  local cells, by_id = {}, {}
  for _, p in ipairs(geophones(force, surface_index)) do
    for cx = math.floor((p.x - M.RADIUS) / M.CELL), math.floor((p.x + M.RADIUS) / M.CELL) do
      for cy = math.floor((p.y - M.RADIUS) / M.CELL), math.floor((p.y + M.RADIUS) / M.CELL) do
        local x, y, id = (cx + 0.5) * M.CELL, (cy + 0.5) * M.CELL, cx .. "," .. cy
        if not by_id[id] and (x - p.x) ^ 2 + (y - p.y) ^ 2 <= M.RADIUS ^ 2 then
          by_id[id] = true
          cells[#cells + 1] = {x = cx, y = cy, r = (x - from.x) ^ 2 + (y - from.y) ^ 2}
        end
      end
    end
  end
  table.sort(cells, function(a, b)
    if a.r ~= b.r then return a.r < b.r end
    if a.x ~= b.x then return a.x < b.x end
    return a.y < b.y
  end)
  return cells, by_id
end

------------------------------------------------------------------------------
-- What the ground hears
------------------------------------------------------------------------------

local function hear_trains(surface)
  local all = storage.survey_trains
  local log = all.surfaces[surface.index]
  if not log then log = {seconds = 0, heard = {}}; all.surfaces[surface.index] = log end
  if log.seconds >= MEMORY then
    -- Halve what is known, so that a line no longer used fades.
    log.seconds = log.seconds / 2
    for id, h in pairs(log.heard) do
      h.w = h.w / 2
      if h.w < 0.2 then log.heard[id] = nil end
    end
  end
  log.seconds = log.seconds + 1
  Env.each_moving_carriage(surface, function(key, state, x, y)
    all.states[key] = all.states[key] or state
    local bx, by = math.floor(x / BIN), math.floor(y / BIN)
    local id = key .. "@" .. bx .. "," .. by
    local h = log.heard[id]
    if not h then h = {x = (bx + 0.5) * BIN, y = (by + 0.5) * BIN, w = 0, key = key}; log.heard[id] = h end
    h.w = h.w + 1
  end)
end

local function gather(surface_index)
  local out = Env.survey_sources(surface_index, BIN)
  local log = storage.survey_trains.surfaces[surface_index]
  if log and log.seconds > 0 then
    for _, h in pairs(log.heard) do out[#out + 1] = {x = h.x, y = h.y, w = h.w / log.seconds, key = h.key} end
  end
  return out
end

------------------------------------------------------------------------------
-- The detector it asks for
------------------------------------------------------------------------------

-- The arm length to ask about, in the noise model's unit: that of the force's longest detector.
local function arm_length(force, class)
  local longest = 0
  for _, v in pairs(storage.vertices) do
    if v.entity.valid and v.entity.force == force and S.class_of(v) == class and v.last and v.last.config then
      longest = math.max(longest, v.last.config.length)
    end
  end
  return longest > 0 and longest or ARMS[class.key] * class.metres_per_tile / Detectors.classes.km.metres_per_tile
end

local function reference(force, class)
  local p = S.params_for(force, class)
  return Siting.reference(p, {length = arm_length(force, class), stages = p.max_stages, pressure = 1e-9,
                              mismatch = 0, laser_fraction = 1})
end

-- The class a survey is for when no chamber is in hand: the largest the force can build.
local function class_for(force)
  for _, key in ipairs({"km", "prototype"}) do
    for _, name in ipairs(Detectors.classes[key].vertices) do
      local recipe = force.recipes[name]
      if recipe and recipe.enabled then return key end
    end
  end
  return nil
end

-- The class of the vertex chamber in a player's hand, or of its ghost.
local function held_class(player)
  local stack, item = player.cursor_stack, nil
  if stack and stack.valid_for_read then item = stack.prototype
  elseif player.cursor_ghost then
    local name = player.cursor_ghost.name
    item = type(name) == "string" and prototypes.item[name] or name
  end
  local entity = item and item.place_result
  return entity and Detectors.by_vertex[entity.name] or nil
end

------------------------------------------------------------------------------
-- Drawing
------------------------------------------------------------------------------

-- How strong the colours are.
local IN_WORLD, ON_MAP = 0.3, 0.4

local function band_of(share)
  for i, band in ipairs(BANDS) do if share >= band.least then return i end end
  return #BANDS
end

local function tint(band, alpha)
  local c = BANDS[band].colour
  return {c[1] * alpha, c[2] * alpha, c[3] * alpha, alpha}
end

local function erase(cell)
  for _, object in pairs({cell.fill, cell.chart}) do if object.valid then object.destroy() end end
end

local function erase_all(u)
  for _, cell in pairs(u.cells) do erase(cell) end
  u.cells = {}
  if u.caption and u.caption.valid then u.caption.destroy() end
  u.caption = nil
end

local function draw(player, u, cx, cy, share)
  local id, band = cx .. "," .. cy, band_of(share)
  local cell = u.cells[id]
  if cell and cell.fill.valid and cell.chart.valid then
    cell.fill.color, cell.chart.color, cell.share = tint(band, IN_WORLD), tint(band, ON_MAP), share
    return
  end
  if cell then erase(cell) end
  local a, b = {cx * M.CELL, cy * M.CELL}, {(cx + 1) * M.CELL, (cy + 1) * M.CELL}
  local function fill(mode, alpha)
    return rendering.draw_rectangle{surface = u.surface, left_top = a, right_bottom = b, filled = true, players = {player},
                                    color = tint(band, alpha), draw_on_ground = true, render_mode = mode}
  end
  u.cells[id] = {fill = fill("game", IN_WORLD), chart = fill("chart", ON_MAP), share = share}
end

local function open_window(player, u)
  local old = player.gui.screen[M.WINDOW]
  if old then old.destroy() end
  local frame = player.gui.screen.add{type = "frame", name = M.WINDOW, direction = "vertical"}
  W.title_bar(frame, {"gw.survey-title"}, M.CLOSE)
  local about = frame.add{type = "label", caption = W.with_info({"gw.survey-about-" .. u.class}), tooltip = {"gw.survey-tip"}}
  about.style.single_line, about.style.maximal_width = false, 250
  for i, band in ipairs(BANDS) do
    local row = frame.add{type = "flow", direction = "horizontal"}
    row.style.vertical_align = "center"
    local swatch = row.add{type = "sprite", sprite = "gw-gui-survey-" .. i, style = "gw_stretched_image"}
    swatch.style.width, swatch.style.height = 28, 14
    local least = string.format("%d", 100 * band.least)
    row.add{type = "label", caption = band.least > 0 and {"gw.survey-band", least}
      or {"gw.survey-band-last", string.format("%d", 100 * BANDS[i - 1].least)}}
  end
  local none = frame.add{type = "label", name = "none", caption = {"gw.survey-none", M.RADIUS}}
  none.style.single_line, none.style.maximal_width, none.style.top_margin = false, 250, 4
  none.style.font_color = {1, 0.75, 0.3}
  local trains = frame.add{type = "label", name = "trains", tooltip = {"gw.survey-trains-tip"}}
  trains.style.top_margin = 4
  local scale = player.display_scale
  frame.location = {math.floor(12 * scale), math.floor(player.display_resolution.height / 2 - 160 * scale)}
end

local function sync_window(player, u)
  local frame = player.gui.screen[M.WINDOW]
  if not frame then return end
  local log = storage.survey_trains.surfaces[u.surface]
  frame.none.visible, frame.trains.visible = not u.any, u.any and log ~= nil
  if log then
    frame.trains.caption = W.with_info({"gw.survey-trains", string.format("%d", math.max(1, math.floor(log.seconds / 60)))})
  end
end

-- Say in the window, and at the cursor with a chamber in hand, whether any geophone hears this ground.
local function sync_text(player, u)
  u.any = #geophones(player.force, u.surface) > 0
  sync_window(player, u)
  if u.held and not u.caption then
    u.caption = rendering.draw_text{surface = u.surface, target = {type = "cursor", offset = {0, 3.2}}, text = "",
                                    color = {1, 1, 1}, scale = 1.2, alignment = "center", players = {player}}
  elseif not u.held and u.caption then
    u.caption.destroy()
    u.caption = nil
  end
  if u.caption then u.caption.text = {u.any and "gw.survey-cursor" or "gw.survey-cursor-none"} end
end

------------------------------------------------------------------------------
-- Turning it on and off
------------------------------------------------------------------------------

local function stop(player_index)
  local u = storage.surveys and storage.surveys[player_index]
  if not u then return end
  erase_all(u)
  storage.surveys[player_index] = nil
  Env.set_listening(next(storage.surveys) ~= nil)
  local player = game.get_player(player_index)
  if player then
    local frame = player.gui.screen[M.WINDOW]
    if frame then frame.destroy() end
  end
end
M.stop = stop

local function map_open(player)
  return player.controller_type == defines.controllers.remote or player.render_mode ~= defines.render_mode.game
end

-- Show the map option while it can be used, and hide it otherwise. In the game's top area it stands
-- at the top left of the map, beside the list of surfaces when there is one.
local function sync_option(player)
  local top, old = player.gui.top, player.gui.screen[M.OPTION]
  if old then old.destroy() end   -- where it stood before
  local frame = top[M.OPTION]
  if not (map_open(player) and not player.surface.platform and class_for(player.force)) then
    if frame then frame.destroy() end
    return
  end
  if not frame then
    frame = top.add{type = "frame", name = M.OPTION, style = "slot_window_frame"}
    frame.add{type = "sprite-button", name = M.TOGGLE, style = "slot_button", sprite = "gw-survey-option",
              tooltip = {"gw.survey-option-tip"}}
  end
  frame[M.TOGGLE].toggled = storage.survey_on[player.index] == true
end

-- Make a player's survey match why it is on: the map option, while the map is open, or a chamber
-- in hand.
local function settle(player)
  init()
  local u = storage.surveys[player.index]
  local manual = storage.survey_on[player.index] == true and map_open(player)
  local held = held_class(player)
  if player.surface.platform then manual, held = false, nil end   -- no ground to shake
  local class = held or (manual and class_for(player.force)) or nil
  if not class then return stop(player.index) end
  if not u or u.class ~= class or u.surface ~= player.surface_index then
    if u then erase_all(u) end
    u = {class = class, surface = player.surface_index, cells = {}, wait = Env.rounds() + 2}
    storage.surveys[player.index] = u
    Env.set_listening(true)
    open_window(player, u)
  end
  u.manual, u.held = manual, held
  sync_text(player, u)
end

-- Turn the map option on or off, from its button or its key.
function M.toggle(player)
  init()
  local refusal = not class_for(player.force) and "gw.survey-locked" or not map_open(player) and "gw.survey-map-only"
  if refusal then
    player.create_local_flying_text{text = {refusal}, create_at_cursor = true}
    return
  end
  storage.survey_on[player.index] = not storage.survey_on[player.index] or nil
  settle(player)
  sync_option(player)
end

function M.on_cursor(player)
  local u = storage.surveys and storage.surveys[player.index]
  if not u and not held_class(player) then return end
  settle(player)
end

-- The map option, and the window's close button, which turns the option off if it is what shows the
-- survey. With a chamber in hand the survey itself stays.
function M.on_click(event)
  local name = event.element.valid and event.element.name
  if name ~= M.CLOSE and name ~= M.TOGGLE then return false end
  local player = game.get_player(event.player_index)
  if name == M.TOGGLE then
    M.toggle(player)
    return true
  end
  local u = storage.surveys and storage.surveys[player.index]
  if u and u.manual then storage.survey_on[player.index] = nil end
  settle(player)
  sync_option(player)
  local frame = player.gui.screen[M.WINDOW]
  if frame then frame.destroy() end
  return true
end

-- For a new version of the mod: the geophones are found afresh.
function M.stop_all()
  for index in pairs(storage.surveys or {}) do stop(index) end
  storage.geophones = nil
end

------------------------------------------------------------------------------
-- The sweep
------------------------------------------------------------------------------

local function begin_sweep(player, u)
  local from, keep = player.position, nil
  u.version = storage.geophones.version
  u.sweep = {x = from.x, y = from.y, next = 1}
  u.sweep.cells, keep = covered(player.force, u.surface, from)
  if not u.heard or game.tick - u.heard >= FRESH then
    u.heard = game.tick
    u.blocks = Siting.blocks(gather(u.surface))
    u.ref = reference(player.force, Detectors.classes[u.class])
  end
  for id, cell in pairs(u.cells) do
    if not keep[id] then
      erase(cell)
      u.cells[id] = nil
    end
  end
  sync_text(player, u)
end

local function step(player, u, share_of_work)
  local s = u.sweep
  if not s then
    if Env.rounds() < u.wait then return end   -- until each machine has been listened to
    begin_sweep(player, u)
  elseif u.version ~= storage.geophones.version
      or s.next > #s.cells and game.tick - u.heard >= FRESH
      or s.next <= #s.cells and math.abs(player.position.x - s.x) + math.abs(player.position.y - s.y) > FOLLOW then
    begin_sweep(player, u)
  end
  s = u.sweep
  local cells = math.max(1, math.min(MOST_CELLS, math.floor(share_of_work / (#u.blocks + 200))))
  for _ = 1, cells do
    local at = s.cells[s.next]
    if not at then return end
    s.next = s.next + 1
    draw(player, u, at.x, at.y, Siting.share_kept(u.ref, u.blocks, (at.x + 0.5) * M.CELL, (at.y + 0.5) * M.CELL, profile))
  end
end

function M.on_tick()
  if game.tick % LOOK == 0 then
    init()
    for _, player in pairs(game.connected_players) do
      sync_option(player)
      if storage.survey_on[player.index] then settle(player) end
    end
  end
  local surveys = storage.surveys
  if not surveys or next(surveys) == nil then return end
  if game.tick % LOOK == 0 then check_geophones() end
  local on, surfaces = 0, {}
  for index, u in pairs(surveys) do
    local player = game.get_player(index)
    if not (player and player.connected) then
      stop(index)
    else
      if u.surface ~= player.surface_index then settle(player) end
      u = surveys[index]
      if u then
        on = on + 1
        if u.any then surfaces[u.surface] = true end
      end
    end
  end
  if game.tick % 60 == 0 then
    for index in pairs(surfaces) do hear_trains(game.get_surface(index)) end
    for index, u in pairs(surveys) do sync_window(game.get_player(index), u) end
  end
  for index, u in pairs(surveys) do step(game.get_player(index), u, WORK / on) end
end

-- For tests, which may have no player: the share of its range a class of detector keeps at each of
-- some positions, whether or not a geophone hears them, after listening for trains for another second if `listen` is set.
function M.at(surface_index, force, class, positions, listen)
  init()
  if listen then hear_trains(game.get_surface(surface_index)) end
  local ref = reference(force, Detectors.classes[class])
  local blocks, out = Siting.blocks(gather(surface_index)), {}
  for i, at in ipairs(positions) do out[i] = Siting.share_kept(ref, blocks, at.x, at.y, profile) end
  return out, #blocks
end

return M
