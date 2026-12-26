--[[
The observatory's statistics window, laid out like the game's production statistics: a
graph over time of the strain data written, the detections by source, or each detector's
range, with buttons for the time scale and a list of the series beside it, each with a
checkbox to show or hide it. The shortcut bar's button and ALT + G open it
(prototypes/inputs.lua). The data is in scripts/stats.lua.

The game's GUI has no chart widget, so the graph is drawn with the rendering API on the
plots' hidden surface (scripts/plot.lua), in a region of its own for each player, and shown
through a camera element. It is redrawn every second while the window is open.
]]

local Stats = require("scripts.stats")
local Plot = require("scripts.plot")
local Strain = require("shared.strain_data")

local M = {}

local WINDOW = "gw_observatory"
M.WINDOW = WINDOW
M.SHORTCUT = "gw-observatory"
local PREFIX = "gw_obs_"

-- The graph's area and margins, in tiles on the hidden surface.
local GW, GH = 12, 6
local LEFT, RIGHT, TOP, BOTTOM = 1.9, 0.6, 0.5, 1.2
local CAMERA_WIDTH, CAMERA_HEIGHT = 640, 360
local ZOOM = math.min(CAMERA_WIDTH / ((LEFT + GW + RIGHT) * 32), CAMERA_HEIGHT / ((TOP + GH + BOTTOM) * 32))
local LIST_WIDTH = 300
local CHROME = 170   -- the title bar, the buttons and the padding, in GUI pixels

M.TABS = {"strain", "detections", "range"}

local STRAIN_COLOURS = {
  [Strain.BASIC] = {0.55, 0.8, 1.0}, [Strain.INTERMEDIATE] = {0.3, 1.0, 0.6},
  [Strain.COSMOLOGICAL] = {0.85, 0.45, 1.0},
}
local SOURCE_ORDER = {bbh = 1, bns = 2, nsbh = 3, burst = 4}
local SOURCE_COLOURS = {bbh = {0.95, 0.55, 0.2}, bns = {0.35, 0.75, 1.0}, nsbh = {0.75, 0.5, 1.0},
                        burst = {0.95, 0.9, 0.35}}
local PALETTE = {
  {0.95, 0.55, 0.2}, {0.35, 0.75, 1.0}, {0.45, 0.95, 0.45}, {0.95, 0.4, 0.6}, {0.95, 0.9, 0.35},
  {0.7, 0.5, 1.0}, {0.4, 0.95, 0.9}, {1.0, 0.7, 0.7},
}

local function ui(player)
  storage.observatory_ui = storage.observatory_ui or {}
  local u = storage.observatory_ui[player.index]
  if not u then
    u = {tab = "strain", scale = 2, hidden = {}}
    storage.observatory_ui[player.index] = u
  end
  return u
end

-- A series' name in the list, and its colour.
local function describe(kind, name, i)
  if kind == "strain" then
    local proto = prototypes.item[name]
    return proto and proto.localised_name or name, STRAIN_COLOURS[name] or PALETTE[(i - 1) % #PALETTE + 1]
  elseif kind == "detections" then
    return {"gw.source-" .. name}, SOURCE_COLOURS[name] or PALETTE[(i - 1) % #PALETTE + 1]
  end
  local v = storage.vertices and storage.vertices[name]
  local label = v and v.name or {"gw.obs-detector", tostring(name)}
  if not v then label = {"gw.obs-removed", label} end
  return label, PALETTE[(i - 1) % #PALETTE + 1]
end

-- The series of a tab, in a steady order: {kind, name, series}.
local function ordered(force_index, kind)
  local out = {}
  for name, s in pairs(Stats.list(force_index, kind)) do out[#out + 1] = {name = name, s = s} end
  table.sort(out, function(a, b)
    if kind == "detections" then
      return (SOURCE_ORDER[a.name] or 99) < (SOURCE_ORDER[b.name] or 99)
    elseif kind == "strain" then
      return tostring(a.name) < tostring(b.name)
    end
    return a.name < b.name
  end)
  return out
end

local function fmt_time(t)
  if t >= 3600 then return string.format("%gh", t / 3600) end
  if t >= 60 then return string.format("%gm", t / 60) end
  return string.format("%gs", t)
end

-- A round step for about four grid lines up to top.
local function nice_step(top)
  local raw = top / 4
  local mag = 10 ^ math.floor(math.log(raw, 10))
  for _, m in ipairs({1, 2, 5, 10}) do
    if raw <= m * mag then return m * mag end
  end
  return 10 * mag
end

-- A graph is kept by key: a player's index, or for tests any other positive number.
local function clear_graph(key)
  local objs = storage.observatory_objects and storage.observatory_objects[key]
  for _, o in pairs(objs or {}) do if o.valid then o.destroy() end end
  if storage.observatory_objects then storage.observatory_objects[key] = nil end
end

-- The graph's region on the hidden surface: keyed by the negative of its key, which is no
-- vertex's unit number.
local function origin(key) return Plot.slot_origin(-key) end

-- Draw the graph of a force's tab at a scale (u = {tab, scale, hidden}), and return its rows
-- for the list, {name, label, colour, value}, and how many segments of data it drew.
local function draw_graph(key, force_index, u)
  clear_graph(key)
  local s = Plot.surface()
  local o = origin(key)
  local objs = {}
  storage.observatory_objects = storage.observatory_objects or {}
  storage.observatory_objects[key] = objs
  local function add(obj) objs[#objs + 1] = obj end

  local kind, sc = u.tab, Stats.SCALES[u.scale]
  local flow = Stats.KINDS[kind] == "flow"
  local hidden = u.hidden[kind] or {}
  local rows, lines = {}, {}
  local top = 0
  for i, e in ipairs(ordered(force_index, kind)) do
    local label, colour = describe(kind, e.name, i)
    local values = Stats.values(e.s, u.scale)
    local shown, sum, last = {}, 0, nil
    -- Buckets not yet filled are nil, so this walks them all by number.
    for k = 1, sc.count do
      local val = values[k]
      if val then
        -- A flow is drawn per minute, as the game's production statistics are.
        local y = flow and val * 60 / sc.seconds or val
        shown[k] = y
        sum = sum + val
        last = val
      end
    end
    local value = flow and sum or (last or 0)
    rows[#rows + 1] = {name = e.name, label = label, colour = colour, value = value}
    if not hidden[e.name] then
      lines[#lines + 1] = {values = shown, colour = colour}
      for _, y in pairs(shown) do top = math.max(top, y) end
    end
  end

  add(rendering.draw_rectangle{surface = s, filled = true, color = {0.07, 0.07, 0.09},
    left_top = {o.x - LEFT, o.y - TOP}, right_bottom = {o.x + GW + RIGHT, o.y + GH + BOTTOM}})
  if top <= 0 then top = flow and 1 or 10 end
  local step = nice_step(top)
  local ymax = math.ceil(top / step) * step
  local grid, text = {0.25, 0.25, 0.28}, {0.7, 0.7, 0.7}
  for k = 0, math.floor(ymax / step + 0.5) do
    local y = o.y + GH * (1 - k * step / ymax)
    add(rendering.draw_line{surface = s, color = grid, width = 1, from = {o.x, y}, to = {o.x + GW, y}})
    add(rendering.draw_text{surface = s, color = text, scale = 0.8, alignment = "right",
      text = string.format("%.3g", k * step), target = {o.x - 0.1, y - 0.3}})
  end
  local span = sc.seconds * sc.count
  for k = 0, 4 do
    local x = o.x + GW * k / 4
    add(rendering.draw_line{surface = s, color = grid, width = 1, from = {x, o.y}, to = {x, o.y + GH}})
    local ago = span * (4 - k) / 4
    add(rendering.draw_text{surface = s, color = text, scale = 0.8, alignment = "center",
      text = ago == 0 and "0" or "-" .. fmt_time(ago), target = {x, o.y + GH + 0.1}})
  end
  add(rendering.draw_rectangle{surface = s, color = {0.5, 0.5, 0.55}, width = 1, filled = false,
    left_top = {o.x, o.y}, right_bottom = {o.x + GW, o.y + GH}})
  local unit = flow and {"gw.obs-per-minute"} or {"gw.obs-mpc"}
  add(rendering.draw_text{surface = s, color = {0.85, 0.85, 0.85}, scale = 0.85, alignment = "left",
    text = unit, target = {o.x - LEFT + 0.1, o.y - TOP + 0.02}})

  local n = sc.count
  local segments = 0
  for _, l in ipairs(lines) do
    local prev
    for k = 1, n do
      local y = l.values[k]
      if y then
        local p = {o.x + GW * (k - 0.5) / n, o.y + GH * (1 - y / ymax)}
        if prev then
          add(rendering.draw_line{surface = s, color = l.colour, width = 2, from = prev, to = p})
          segments = segments + 1
        end
        prev = p
      else
        prev = nil
      end
    end
  end
  return rows, segments
end
M.draw_graph = draw_graph

local function camera_target(player)
  local o = origin(player.index)
  return {x = o.x + (GW + RIGHT - LEFT) / 2, y = o.y + (GH + BOTTOM - TOP) / 2}
end

-- Rebuild the window's body: the buttons, the graph and the list.
local function build_body(player, frame)
  local u = ui(player)
  local body = frame[PREFIX .. "body"]
  body.clear()

  local tabs = body.add{type = "flow", direction = "horizontal"}
  for _, kind in ipairs(M.TABS) do
    local b = tabs.add{type = "button", name = PREFIX .. "tab_" .. kind, caption = {"gw.obs-tab-" .. kind}}
    b.toggled = u.tab == kind
  end
  local scales = body.add{type = "flow", direction = "horizontal"}
  for i, sc in ipairs(Stats.SCALES) do
    local b = scales.add{type = "button", name = PREFIX .. "scale_" .. i, caption = sc.name,
                         style = "mini_button"}
    b.style.width = 48
    b.toggled = u.scale == i
  end

  local rows = draw_graph(player.index, player.force.index, u)
  local row = body.add{type = "flow", direction = "horizontal"}
  row.style.horizontal_spacing = 12
  local height = Plot.screen(player)[2] - CHROME
  local k = Plot.fit(CAMERA_WIDTH, CAMERA_HEIGHT, height, Plot.screen(player)[1] - LIST_WIDTH - 12 - 60)
  local s = Plot.surface()
  local cam = row.add{type = "camera", surface_index = s.index, position = camera_target(player), zoom = ZOOM * k}
  cam.style.width = math.floor(CAMERA_WIDTH * k)
  cam.style.height = math.floor(CAMERA_HEIGHT * k)

  local list = row.add{type = "scroll-pane", direction = "vertical", horizontal_scroll_policy = "never"}
  list.style.width = LIST_WIDTH
  list.style.maximal_height = math.floor(CAMERA_HEIGHT * k)
  if #rows == 0 then
    local l = list.add{type = "label", caption = {"gw.obs-empty-" .. u.tab}}
    l.style.single_line = false
    l.style.maximal_width = LIST_WIDTH - 20
    return
  end
  local flow = Stats.KINDS[u.tab] == "flow"
  local head = list.add{type = "label", caption = {flow and "gw.obs-head-flow" or "gw.obs-head-gauge",
                                                   Stats.SCALES[u.scale].name}}
  head.style.font = "default-bold"
  local t = list.add{type = "table", column_count = 3}
  local hidden = u.hidden[u.tab] or {}
  for _, r in ipairs(rows) do
    t.add{type = "checkbox", name = PREFIX .. "series_" .. tostring(r.name), state = not hidden[r.name],
          tags = {kind = u.tab, series = r.name}}
    local l = t.add{type = "label", caption = r.label}
    l.style.font_color = r.colour
    l.style.width = LIST_WIDTH - 110
    local v = t.add{type = "label", caption = flow and string.format("%d", r.value) or string.format("%.3g", r.value)}
    v.style.width = 60
    v.style.horizontal_align = "right"
  end
end

function M.open(player)
  local screen = player.gui.screen
  if screen[WINDOW] then screen[WINDOW].destroy() end
  local frame = screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = {"gw.obs-title"}, style = "frame_title", ignored_by_interaction = true}
  local drag = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  drag.style.horizontally_stretchable = true
  drag.style.height = 24
  bar.add{type = "sprite-button", name = PREFIX .. "close", style = "frame_action_button", sprite = "utility/close"}
  local inner = frame.add{type = "frame", name = PREFIX .. "body", direction = "vertical",
                          style = "inside_shallow_frame_with_padding"}
  inner.style.vertical_spacing = 8
  build_body(player, frame)
  frame.force_auto_center()
  player.opened = frame
  player.set_shortcut_toggled(M.SHORTCUT, true)
end

function M.close(player)
  local frame = player.gui.screen[WINDOW]
  if frame then frame.destroy() end
  clear_graph(player.index)
  player.set_shortcut_toggled(M.SHORTCUT, false)
end

function M.toggle(player)
  if player.gui.screen[WINDOW] then M.close(player) else M.open(player) end
end

-- Redraw the window of every player who has it open.
function M.refresh()
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.screen[WINDOW]
    if frame then build_body(player, frame) end
  end
end

-- A click in the window: the close button, a tab, or a time scale. Returns true if it was one.
function M.on_click(event)
  local e = event.element
  if not (e and e.valid and e.name:sub(1, #PREFIX) == PREFIX) then return false end
  local player = game.get_player(event.player_index)
  local name = e.name:sub(#PREFIX + 1)
  if name == "close" then
    M.close(player)
    return true
  end
  local u = ui(player)
  local tab = name:match("^tab_(.+)$")
  local scale = tonumber(name:match("^scale_(%d+)$"))
  if tab then u.tab = tab elseif scale then u.scale = scale else return false end
  local frame = player.gui.screen[WINDOW]
  if frame then build_body(player, frame) end
  return true
end

-- A series' checkbox: show or hide it.
function M.on_checked(event)
  local e = event.element
  if not (e and e.valid and e.name:sub(1, #PREFIX + 7) == PREFIX .. "series_") then return false end
  local player = game.get_player(event.player_index)
  local u = ui(player)
  local kind, series = e.tags.kind, e.tags.series
  u.hidden[kind] = u.hidden[kind] or {}
  u.hidden[kind][series] = not e.state or nil
  local frame = player.gui.screen[WINDOW]
  if frame then build_body(player, frame) end
  return true
end

return M
