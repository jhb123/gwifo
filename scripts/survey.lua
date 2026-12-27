--[[
The seismic survey: an overlay, in the world and on the map, that colours the ground by how much
of its range a detector would keep with a chamber there. A player turns it on from the shortcut
bar, and holding a vertex chamber turns it on for as long as the chamber is held, for that class
of detector.

A script cannot read where the cursor is, so the answer is written on the ground: each cell has
its own number, and a caption that the game keeps at the cursor says what the numbers mean.

storage.surveys[player_index] is a player's survey:
  manual, held    why it is on: the shortcut, or the class of the chamber in hand
  class, surface  what it is worked out for
  cells           ["x,y"] = {fill, chart, text}: what is drawn
  sweep           {x, y, next}: the middle cell, and the next of ORDER to work out
  blocks, ref     what the sweep hears, and the detector it asks for (scripts/siting.lua)
A sweep works out a few cells a tick, from the player outwards, and starts again when the player
moves on or its numbers are old.

Trains are heard only as they pass, so while any survey is on, storage.survey_trains keeps where
the moving carriages have been. The longer the survey listens, the better it knows the railway.
]]

local G = require("scripts.ground")
local Env = require("scripts.environment")
local Siting = require("scripts.siting")
local S = require("scripts.detector.state")
local Detectors = require("shared.detectors")
local BANDS = require("shared.survey_bands")
local W = require("scripts.gui.widgets")

local M = {}

M.SHORTCUT, M.WINDOW, M.CLOSE = "gw-survey", "gw_survey", "gw_survey_close"
M.CELL = 16           -- tiles
M.RADIUS = 16         -- cells from the middle to the edge
local FOLLOW = 3      -- cells the player walks before the survey follows
local FRESH = 300     -- ticks from one sweep's start to the next
local REACH = 1000    -- tiles; the ground hides what is further away
local BIN = 8         -- tiles; sources this close together are summed
-- How much is done a tick for all players together, in blocks times cells, and the most cells.
local WORK, MOST_CELLS = 2000, 8
-- Seconds of trains remembered before the oldest start to fade.
local MEMORY = 600
-- The arm length asked about, in tiles, for a force with no detector of the class.
local ARMS = {km = 200, prototype = 10}

-- Cells round the middle, the nearest first.
local ORDER = {}
for x = -M.RADIUS, M.RADIUS do
  for y = -M.RADIUS, M.RADIUS do ORDER[#ORDER + 1] = {x = x, y = y, r = x * x + y * y} end
end
table.sort(ORDER, function(a, b)
  if a.r ~= b.r then return a.r < b.r end
  if a.x ~= b.x then return a.x < b.x end
  return a.y < b.y
end)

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

------------------------------------------------------------------------------
-- What the ground hears
------------------------------------------------------------------------------

local function init()
  storage.surveys = storage.surveys or {}
  storage.survey_trains = storage.survey_trains or {states = {}, surfaces = {}}
end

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

local function gather(surface_index, x, y)
  local out = Env.survey_sources(surface_index, x, y, REACH, BIN)
  local log = storage.survey_trains.surfaces[surface_index]
  if log and log.seconds > 0 then
    for _, h in pairs(log.heard) do
      if math.abs(h.x - x) <= REACH and math.abs(h.y - y) <= REACH then
        out[#out + 1] = {x = h.x, y = h.y, w = h.w / log.seconds, key = h.key}
      end
    end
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
  for _, object in pairs(cell) do if object.valid then object.destroy() end end
end

local function erase_all(u)
  for _, cell in pairs(u.cells) do erase(cell) end
  u.cells = {}
  if u.caption and u.caption.valid then u.caption.destroy() end
  u.caption = nil
end

local function draw(player, u, cx, cy, share)
  local id, band = cx .. "," .. cy, band_of(share)
  local number = string.format("%d%%", math.floor(100 * share + 0.5))
  local cell = u.cells[id]
  if cell and cell.fill.valid and cell.chart.valid and cell.text.valid then
    cell.fill.color, cell.chart.color, cell.text.text = tint(band, IN_WORLD), tint(band, ON_MAP), number
    return
  end
  if cell then erase(cell) end
  local a, b = {cx * M.CELL, cy * M.CELL}, {(cx + 1) * M.CELL, (cy + 1) * M.CELL}
  local function fill(mode, alpha)
    return rendering.draw_rectangle{surface = u.surface, left_top = a, right_bottom = b, filled = true, players = {player},
                                    color = tint(band, alpha), draw_on_ground = true, render_mode = mode}
  end
  u.cells[id] = {
    fill = fill("game", IN_WORLD), chart = fill("chart", ON_MAP),
    text = rendering.draw_text{surface = u.surface, target = {(cx + 0.5) * M.CELL, (cy + 0.5) * M.CELL}, text = number,
                               color = {1, 1, 1, 0.9}, scale = 3, alignment = "center", vertical_alignment = "middle",
                               players = {player}},
  }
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
  local trains = frame.add{type = "label", name = "trains", tooltip = {"gw.survey-trains-tip"}}
  trains.style.top_margin = 4
  local scale = player.display_scale
  frame.location = {math.floor(12 * scale), math.floor(player.display_resolution.height / 2 - 160 * scale)}
end

local function sync_window(player, u)
  local frame = player.gui.screen[M.WINDOW]
  local log = storage.survey_trains.surfaces[u.surface]
  if frame and log then
    frame.trains.caption = W.with_info({"gw.survey-trains", string.format("%d", math.max(1, math.floor(log.seconds / 60)))})
  end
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
    player.set_shortcut_toggled(M.SHORTCUT, false)
    local frame = player.gui.screen[M.WINDOW]
    if frame then frame.destroy() end
  end
end
M.stop = stop

-- Make a player's survey match why it is on. manual: nil leaves it as it was.
local function settle(player, manual)
  init()
  local u = storage.surveys[player.index]
  if manual == nil then manual = u ~= nil and u.manual or false end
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
  player.set_shortcut_toggled(M.SHORTCUT, manual)
  if held and not u.caption then
    u.caption = rendering.draw_text{surface = u.surface, target = {type = "cursor", offset = {0, 3.2}}, text = {"gw.survey-cursor"},
                                    color = {1, 1, 1}, scale = 1.2, alignment = "center", players = {player}}
  elseif not held and u.caption then
    u.caption.destroy()
    u.caption = nil
  end
end

function M.toggle(player)
  init()
  local u = storage.surveys[player.index]
  if not (u and u.manual) and not class_for(player.force) then
    player.create_local_flying_text{text = {"gw.survey-locked"}, create_at_cursor = true}
    return
  end
  settle(player, not (u and u.manual))
end

function M.on_cursor(player)
  local u = storage.surveys and storage.surveys[player.index]
  if not u and not held_class(player) then return end
  settle(player)
end

-- The window's close button. With a chamber in hand the survey itself stays.
function M.on_click(event)
  if not (event.element.valid and event.element.name == M.CLOSE) then return false end
  local player = game.get_player(event.player_index)
  settle(player, false)
  local frame = player.gui.screen[M.WINDOW]
  if frame then frame.destroy() end
  return true
end

function M.stop_all()
  for index in pairs(storage.surveys or {}) do stop(index) end
end

------------------------------------------------------------------------------
-- The sweep
------------------------------------------------------------------------------

local function begin_sweep(player, u, cx, cy)
  u.sweep = {x = cx, y = cy, next = 1}
  local x, y = (cx + 0.5) * M.CELL, (cy + 0.5) * M.CELL
  local old = u.heard
  if not old or game.tick - old.tick >= FRESH or math.abs(old.x - x) + math.abs(old.y - y) > REACH / 5 then
    u.heard = {tick = game.tick, x = x, y = y}
    u.blocks = Siting.blocks(gather(u.surface, x, y))
    u.ref = reference(player.force, Detectors.classes[u.class])
  end
  for id, cell in pairs(u.cells) do
    local ax, ay = id:match("^(-?%d+),(-?%d+)$")
    if math.abs(ax - cx) > M.RADIUS or math.abs(ay - cy) > M.RADIUS then
      erase(cell)
      u.cells[id] = nil
    end
  end
end

local function step(player, u, share_of_work)
  local cx, cy = math.floor(player.position.x / M.CELL), math.floor(player.position.y / M.CELL)
  local s = u.sweep
  if not s then
    if Env.rounds() < u.wait then return end   -- until each machine has been listened to
    begin_sweep(player, u, cx, cy)
  elseif math.max(math.abs(cx - s.x), math.abs(cy - s.y)) > FOLLOW
      or s.next > #ORDER and game.tick - u.heard.tick >= FRESH then
    begin_sweep(player, u, cx, cy)
  end
  s = u.sweep
  local cells = math.max(1, math.min(MOST_CELLS, math.floor(share_of_work / (#u.blocks + 200))))
  for _ = 1, cells do
    local at = ORDER[s.next]
    if not at then return end
    s.next = s.next + 1
    local x, y = s.x + at.x, s.y + at.y
    draw(player, u, x, y, Siting.share_kept(u.ref, u.blocks, (x + 0.5) * M.CELL, (y + 0.5) * M.CELL, profile))
  end
end

function M.on_tick()
  local surveys = storage.surveys
  if not surveys or next(surveys) == nil then return end
  local on, surfaces = 0, {}
  for index, u in pairs(surveys) do
    local player = game.get_player(index)
    if not (player and player.connected) then
      stop(index)
    else
      if u.surface ~= player.surface_index then settle(player) end
      u = surveys[index]
      if u then on, surfaces[u.surface] = on + 1, true end
    end
  end
  if game.tick % 60 == 0 then
    for index in pairs(surfaces) do hear_trains(game.get_surface(index)) end
    for index, u in pairs(surveys) do sync_window(game.get_player(index), u) end
  end
  for index, u in pairs(surveys) do step(game.get_player(index), u, WORK / on) end
end

-- For tests, which may have no player: the share of its range a class of detector keeps at each of
-- some positions, after listening for trains for another second if `listen` is set.
function M.at(surface_index, force, class, positions, listen)
  init()
  if listen then hear_trains(game.get_surface(surface_index)) end
  local ref, first = reference(force, Detectors.classes[class]), positions[1]
  local blocks, out = Siting.blocks(gather(surface_index, first.x, first.y)), {}
  for i, at in ipairs(positions) do out[i] = Siting.share_kept(ref, blocks, at.x, at.y, profile) end
  return out, #blocks
end

return M
