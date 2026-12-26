--[[
The detector network window, beside the observatory's statistics as the game's electric
network statistics are beside its production statistics. The shortcut bar's button and
ALT + N open it (prototypes/inputs.lua).

It lists every detector the player's force has built, each with its name, which the player
can change, whether it holds lock, its range and its network bonus (mechanics.md, "The
detector array"). Beside the list, a map of the detectors on the player's surface draws a
line between each pair of partners, thicker for a larger credit. The map is drawn with the
rendering API on the plots' hidden surface (scripts/plot.lua) and shown through a camera.

The list is built once and its labels are changed in place each second, so that a player
typing a name keeps the field. It is built again only when a detector is added or removed.
]]

local Plot = require("scripts.plot")
local S = require("scripts.detector.state")

local M = {}

local WINDOW = "gw_network"
M.WINDOW = WINDOW
M.SHORTCUT = "gw-network"
local PREFIX = "gw_net_"

-- The map's area and margins, in tiles on the hidden surface.
local MW, MH = 12, 8
local MARGIN = 0.6
local CAMERA_WIDTH, CAMERA_HEIGHT = 480, 320
local ZOOM = math.min(CAMERA_WIDTH / ((MW + 2 * MARGIN) * 32), CAMERA_HEIGHT / ((MH + 2 * MARGIN) * 32))
local LIST_WIDTH = 520
local CHROME = 130   -- the title bar, the summary line and the padding, in GUI pixels

local LOCKED, UNLOCKED = {0.35, 0.95, 0.45}, {0.95, 0.4, 0.3}

-- The force's detectors, in the order they were built.
local function detectors(force)
  local out = {}
  for unit, v in pairs(storage.vertices or {}) do
    if v.entity.valid and v.entity.force == force then out[#out + 1] = v end
  end
  table.sort(out, function(a, b) return a.unit < b.unit end)
  return out
end

-- The map's region on the hidden surface, keyed by a number that is no vertex's unit number
-- and no other window's (scripts/gui/observatory.lua uses the negatives of player indices).
local function origin(key) return Plot.slot_origin(-1000 - key) end

local function clear_map(key)
  local objs = storage.network_map_objects and storage.network_map_objects[key]
  for _, o in pairs(objs or {}) do if o.valid then o.destroy() end end
  if storage.network_map_objects then storage.network_map_objects[key] = nil end
end

-- Draw the map of a force's detectors on a surface, and return how many links it drew.
function M.draw_map(key, force, surface_index)
  clear_map(key)
  local s = Plot.surface()
  local o = origin(key)
  local objs = {}
  storage.network_map_objects = storage.network_map_objects or {}
  storage.network_map_objects[key] = objs
  local function add(obj) objs[#objs + 1] = obj end

  add(rendering.draw_rectangle{surface = s, filled = true, color = {0.07, 0.07, 0.09},
    left_top = {o.x - MARGIN, o.y - MARGIN}, right_bottom = {o.x + MW + MARGIN, o.y + MH + MARGIN}})

  local here = {}
  for _, v in ipairs(detectors(force)) do
    if v.entity.surface.index == surface_index then here[#here + 1] = v end
  end
  if #here == 0 then return 0 end

  -- Fit the detectors' bounding box into the map, the same scale both ways.
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, v in ipairs(here) do
    local p = v.entity.position
    x0, y0, x1, y1 = math.min(x0, p.x), math.min(y0, p.y), math.max(x1, p.x), math.max(y1, p.y)
  end
  local span = math.max(x1 - x0, (y1 - y0) * MW / MH, 50)
  local k = (MW - 2) / span
  local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
  local function at(p) return {o.x + MW / 2 + (p.x - cx) * k, o.y + MH / 2 + (p.y - cy) * k} end

  -- A line between each pair of partners, once, thicker for a larger credit.
  local links, seen = 0, {}
  for _, v in ipairs(here) do
    for _, partner in ipairs(v.network and v.network.partners or {}) do
      local e = partner.entity
      if e and e.valid and e.surface.index == surface_index then
        local a, b = math.min(v.unit, e.unit_number), math.max(v.unit, e.unit_number)
        local pair = a .. "-" .. b
        if not seen[pair] then
          seen[pair] = true
          links = links + 1
          add(rendering.draw_line{surface = s, color = {0.4, 0.6, 1.0, 0.8}, width = 1 + 4 * partner.credit,
            from = at(v.entity.position), to = at(e.position)})
        end
      end
    end
  end
  for _, v in ipairs(here) do
    local p = at(v.entity.position)
    add(rendering.draw_circle{surface = s, color = v.locked and LOCKED or UNLOCKED, filled = true,
      radius = 0.18, target = p})
    add(rendering.draw_text{surface = s, color = {0.85, 0.85, 0.85}, scale = 0.7, alignment = "left",
      text = v.name or "?", target = {p[1] + 0.25, p[2] - 0.25}})
  end
  -- The map's scale: how many tiles one tile of the map stands for.
  add(rendering.draw_text{surface = s, color = {0.6, 0.6, 0.6}, scale = 0.65, alignment = "right",
    text = {"gw.netw-scale", string.format("%.0f", 1 / k)}, target = {o.x + MW + MARGIN - 0.1, o.y + MH + MARGIN - 0.5}})
  return links
end

local function camera_target(key)
  local o = origin(key)
  return {x = o.x + MW / 2, y = o.y + MH / 2}
end

-- The values in a detector's row: its kind, state, range and bonus.
local function row_values(v)
  local ev = v.last
  local state
  if v.locked then
    state = {"gw.netw-locked"}
  elseif ev and #ev.problems > 0 then
    state = {"gw.netw-problems", #ev.problems}
  else
    state = {"gw.netw-unlocked"}
  end
  local range = ev and ev.curve and Plot.fmt_range(ev.range) or "-"
  local bonus = v.network and string.format("+%.0f%%", 100 * v.network.bonus) or "-"
  local partners = v.network and #v.network.partners or 0
  return {kind = {"gw-class." .. (v.class or "km")}, state = state, range = range, bonus = bonus,
          partners = tostring(partners)}
end

local COLUMNS = {"kind", "state", "range", "bonus", "partners"}
local WIDTHS = {kind = 80, state = 110, range = 70, bonus = 50, partners = 50}

local function signature(list)
  local units = {}
  for _, v in ipairs(list) do units[#units + 1] = v.unit end
  return table.concat(units, ",")
end

-- Build the list of detectors, with a name field for each.
local function list_pane(body) return body[PREFIX .. "row"][PREFIX .. "list"] end

local function build_list(player, body, list)
  local pane = list_pane(body)
  pane.clear()
  if #list == 0 then
    local l = pane.add{type = "label", caption = {"gw.netw-empty"}}
    l.style.single_line = false
    l.style.maximal_width = LIST_WIDTH - 20
    return
  end
  local t = pane.add{type = "table", name = PREFIX .. "table", column_count = 1 + #COLUMNS}
  t.style.horizontal_spacing = 8
  t.add{type = "label", caption = {"gw.detector-name"}, style = "bold_label"}
  for _, c in ipairs(COLUMNS) do
    local l = t.add{type = "label", caption = {"gw.netw-col-" .. c}, style = "bold_label"}
    l.style.width = WIDTHS[c]
  end
  for _, v in ipairs(list) do
    local field = t.add{type = "textfield", name = PREFIX .. "name_" .. v.unit, text = v.name or "",
                        tags = {unit = v.unit, rename = true}, lose_focus_on_confirm = true}
    field.style.width = 160
    field.tooltip = {"gw.detector-name-tooltip"}
    local values = row_values(v)
    for _, c in ipairs(COLUMNS) do
      local l = t.add{type = "label", name = PREFIX .. c .. "_" .. v.unit, caption = values[c]}
      l.style.width = WIDTHS[c]
      if c == "state" then l.style.font_color = v.locked and LOCKED or UNLOCKED end
    end
  end
end

-- Change the labels in place, or build the list again if the detectors have changed.
local function refresh_body(player, frame)
  local body = frame[PREFIX .. "body"]
  local list = detectors(player.force)
  local sig = signature(list)
  storage.network_ui = storage.network_ui or {}
  local u = storage.network_ui[player.index] or {}
  storage.network_ui[player.index] = u
  if u.signature ~= sig or (not list_pane(body)[PREFIX .. "table"] and #list > 0) then
    build_list(player, body, list)
    u.signature = sig
  else
    local t = list_pane(body)[PREFIX .. "table"]
    for _, v in ipairs(list) do
      local values = row_values(v)
      for _, c in ipairs(COLUMNS) do
        local l = t and t[PREFIX .. c .. "_" .. v.unit]
        if l then
          l.caption = values[c]
          if c == "state" then l.style.font_color = v.locked and LOCKED or UNLOCKED end
        end
      end
    end
  end
  local locked, best = 0, 0
  for _, v in ipairs(list) do
    if v.locked then locked = locked + 1 end
    if v.network then best = math.max(best, v.network.bonus) end
  end
  body[PREFIX .. "summary"].caption = {"gw.netw-summary", #list, locked, string.format("%.0f", 100 * best)}
  M.draw_map(player.index, player.force, player.surface.index)
end

function M.open(player)
  local screen = player.gui.screen
  if screen[WINDOW] then screen[WINDOW].destroy() end
  local frame = screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = {"gw.netw-title"}, style = "frame_title", ignored_by_interaction = true}
  local drag = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  drag.style.horizontally_stretchable = true
  drag.style.height = 24
  bar.add{type = "sprite-button", name = PREFIX .. "close", style = "frame_action_button", sprite = "utility/close"}
  local body = frame.add{type = "frame", name = PREFIX .. "body", direction = "vertical",
                         style = "inside_shallow_frame_with_padding"}
  body.style.vertical_spacing = 8
  body.add{type = "label", name = PREFIX .. "summary"}

  local row = body.add{type = "flow", name = PREFIX .. "row", direction = "horizontal"}
  row.style.horizontal_spacing = 12
  local screen_size = Plot.screen(player)
  local k = Plot.fit(CAMERA_WIDTH, CAMERA_HEIGHT, screen_size[2] - CHROME, screen_size[1] - LIST_WIDTH - 12 - 60)
  M.draw_map(player.index, player.force, player.surface.index)
  local cam = row.add{type = "camera", surface_index = Plot.surface().index, position = camera_target(player.index),
                      zoom = ZOOM * k}
  cam.style.width = math.floor(CAMERA_WIDTH * k)
  cam.style.height = math.floor(CAMERA_HEIGHT * k)
  local pane = row.add{type = "scroll-pane", name = PREFIX .. "list", direction = "vertical",
                       horizontal_scroll_policy = "never"}
  pane.style.width = LIST_WIDTH
  pane.style.maximal_height = math.floor(CAMERA_HEIGHT * k)
  storage.network_ui = storage.network_ui or {}
  storage.network_ui[player.index] = {}
  refresh_body(player, frame)
  frame.force_auto_center()
  player.opened = frame
  player.set_shortcut_toggled(M.SHORTCUT, true)
end

function M.close(player)
  local frame = player.gui.screen[WINDOW]
  if frame then frame.destroy() end
  clear_map(player.index)
  player.set_shortcut_toggled(M.SHORTCUT, false)
end

function M.toggle(player)
  if player.gui.screen[WINDOW] then M.close(player) else M.open(player) end
end

-- Update the window of every player who has it open.
function M.refresh()
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.screen[WINDOW]
    if frame then refresh_body(player, frame) end
  end
end

-- A click in the window: the close button. Returns true if it was one.
function M.on_click(event)
  local e = event.element
  if not (e and e.valid and e.name == PREFIX .. "close") then return false end
  M.close(game.get_player(event.player_index))
  return true
end

return M
