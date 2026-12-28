--[[
The status pane of a vertex chamber's window (scripts/gui/facility.lua): whether the detector
holds lock and what stops it, its noise budget, live or as it was when
lock was last lost, or in its place what the factory costs it or how its vacuum is, and its key figures. Each caption is short, and hovering on it explains it.

The plot is a camera on the hidden plot surface (scripts/plot.lua). A grid of invisible cells
lies over it, and each cell's tooltip names the lines that pass through it.
]]

local N = require("scripts.noise")
local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Strain = require("shared.strain_data")
local Network = require("shared.network")
local S = require("scripts.detector.state")
local W = require("scripts.gui.widgets")
local EnvironmentView = require("scripts.gui.environment_view")
local VacuumView = require("scripts.gui.vacuum_view")
local Outlook = require("scripts.detector.vacuum_outlook")
local gps = S.gps

local M = {}

local fmt_range = Plot.fmt_range

local GOOD, WARN, BAD, MUTED = {0.45, 1, 0.5}, {1, 0.75, 0.3}, {1, 0.45, 0.35}, {0.65, 0.65, 0.65}
local BEFORE_COLOUR = {0.6, 0.6, 0.65}

local source_name = EnvironmentView.source_name

-- Physical environment monitoring, as LIGO calls it: what in the factory the
-- detector hears, and where. Returns the panel's captions, title first.
local function pem_rows(v, ev)
  local env = ev.env
  if not env then return nil end
  local rows = {{"gw.pem-title", string.format("%.2g", env.v_rms * 1e6)}}
  if #env.top == 0 then
    rows[2] = {"gw.pem-quiet"}
    return rows
  end
  for _, t in ipairs(env.top) do
    local kind, name = t.label:match("^([^|]+)|(.*)$")
    local where = ""
    if kind and kind ~= "blast" and kind ~= "launch" and kind ~= "train" then
      local e = Env.loudest(v.unit, kind, name)
      if e then where = gps(e) end
    end
    rows[#rows + 1] = {"gw.pem-line", source_name(t.label), string.format("%.0f", 100 * t.share), where}
  end
  return rows
end

-- The detector's network bonus, and how it comes about (mechanics.md, "The detector
-- array"): each partner's credit is its separation times its sensitivity, the network's size
-- is 1 plus the credits of the best partners, and each doubling of the size adds
-- DOUBLING_BONUS. A detector out of lock has no network, and so no bonus.
local function network_rows(v)
  local net = v.network
  local bonus = net and net.bonus or 0
  local rows = {{"gw.net-bonus", string.format("%.0f", 100 * bonus)}}
  if not net or #net.partners == 0 then return rows end
  rows[#rows + 1] = {"gw.net-size", string.format("%.2f", net.size),
                     string.format("%.0f", 100 * Network.DOUBLING_BONUS)}
  if net.triangle then rows[#rows + 1] = {"gw.net-triangle"} end
  if v.last and v.last.xylophone then rows[#rows + 1] = {"gw.net-xylophone", v.last.xylophone.name or "?"} end
  for k, p in ipairs(net.partners) do
    if k >= Network.MAX_SIZE then break end
    local name
    if p.virgo then
      name = {"gw.net-virgo"}
    else
      local other = p.entity and p.entity.valid and storage.vertices[p.entity.unit_number]
      name = other and other.name or "?"
    end
    local where = p.distance and {"gw.net-distance", string.format("%.0f", p.distance)} or {"gw.net-far"}
    rows[#rows + 1] = {"gw.net-partner", name, where, string.format("%.0f", 100 * p.separation),
                       string.format("%.0f", 100 * p.sensitivity), string.format("%.2f", p.credit)}
  end
  return rows
end

local function fmt_p(x) return string.format("%.1e", x) end

-- The longest name a player may give a detector.
M.NAME_LENGTH = 40

-- The player has typed in a detector's name field, here or in the network window
-- (scripts/gui/network_panel.lua). An empty name gives the detector back the name it was
-- given when it was built.
function M.rename(v, text)
  v.auto_name = v.auto_name or v.name
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  if #text > M.NAME_LENGTH then text = text:sub(1, M.NAME_LENGTH) end
  v.name = text ~= "" and text or v.auto_name
end

function M.on_text_changed(event)
  local field = event.element
  if not (field and field.valid and field.tags.rename) then return end
  local v = storage.vertices[field.tags.unit]
  if v then M.rename(v, field.text) end
end

function M.on_confirmed(event)
  local field = event.element
  if not (field and field.valid and field.tags.rename) then return end
  local v = storage.vertices[field.tags.unit]
  if v then field.text = v.name or "" end
end

------------------------------------------------------------------------------
-- What the pane says
------------------------------------------------------------------------------

local function lock_caption(v, ev)
  if #ev.problems == 0 and v.locked then return {"gw.status-locked"}, GOOD end
  local left = math.ceil((v.relock_until - game.tick) / 60)
  if left > 0 and #ev.problems <= 1 then return {"gw.status-relocking", left}, WARN end
  return {"gw.status-unlocked"}, BAD
end

-- The notices the pane shows: faults in what the detector has. The rest ask for parts that
-- research has unlocked, and the slots' tooltips give those (scripts/gui/slots.lua).
local SHOWN_NOTICES = {["gw.notice-point-absorbers"] = true, ["gw.notice-cryostat"] = true, ["gw.notice-cryocooler"] = true}

-- What stops the detector locking, with the time a vacuum problem has left, then what holds it back.
local function problem_rows(v, ev)
  local rows = {}
  local function add(list, colour)
    for _, message in ipairs(list or {}) do
      if message[1] ~= "gw.problem-relocking" then
        local short, left = W.short(message), VacuumView.of_problem(v, message)
        if left then short = {"gw.vacv-left", short, left} end
        rows[#rows + 1] = {key = message[1], cells = {W.with_info(short)}, tip = message, colour = colour}
      end
    end
  end
  add(ev.problems, BAD)
  if ev.curve and ev.curve.optics.pi_unstable then add({{"gw.pi-warning"}}, WARN) end
  local faults = {}
  for _, n in ipairs(ev.notices or {}) do if SHOWN_NOTICES[n[1]] then faults[#faults + 1] = n end end
  add(faults, WARN)
  return rows
end
M.problem_rows = problem_rows

local function fmt_watts(w)
  if w >= 1e6 then return string.format("%.3g MW", w / 1e6) end
  if w >= 1e3 then return string.format("%.3g kW", w / 1e3) end
  return string.format("%.3g W", w)
end

-- The key figures: a caption that explains itself on hover, and a value.
local function figure_rows(v, ev)
  local rows = {}
  local function add(key, value, tip, colour)
    rows[#rows + 1] = {key = key, cells = {W.with_info({"gw.fig-" .. key}), value}, tip = tip, colour = colour}
  end
  if ev.curve then
    local o = ev.curve.optics
    add("range", fmt_range(ev.range), {"gw.fig-range-tip", tostring(Strain.DETECTION_RANGE)})
    local hidden = ev.hidden and ev.hidden[ev.limit]
    add("limit", {"gw.fig-limit-value", {hidden and "gw.term-hidden" or "gw.term-" .. ev.limit},
                  string.format("%.0f", ev.limit_freq)}, {"gw.fig-limit-tip"})
    if ev.rate > 0 then
      add("data", {"gw.fig-data-detections", string.format("%.1f", ev.rate * 60)}, {"gw.fig-data-detections-tip"})
    else
      local rate = (ev.basic_rate or 0) * (1 + (v.network and v.network.bonus or 0)) * 60
      add("data", {"gw.fig-data-basic", string.format("%.1f", rate)},
          {"gw.fig-data-basic-tip", tostring(Strain.DETECTION_RANGE)})
    end
    add("power", fmt_watts(o.arm_power), W.lines({{"gw.fig-power-tip"},
      {"gw.optics-line", string.format("%.3g", o.arm_power), string.format("%.3g", o.gain), ev.stages, ev.p.max_stages},
      {"gw.light-line", string.format("%.3g", o.bs_power), string.format("%.3g", ev.p.laser_watts * ev.config.laser_fraction),
       string.format("%.3g", ev.p.recycling)}}))
    local pem = pem_rows(v, ev)
    if pem then add("ground", {"gw.fig-ground-value", string.format("%.2g", ev.env.v_rms * 1e6)}, W.lines(pem)) end
  end
  add("network", string.format("+%.0f%%", 100 * (v.network and v.network.bonus or 0)), W.lines(network_rows(v)))
  local site = ev.site
  if site and site.tiles > 0 then
    add("site", {site.kagra and "gw.fig-site-kagra" or "gw.fig-site-tunnel", site.tiles},
        {"gw.site-line", site.tiles, site.pumps, site.need,
         {site.all and "gw.site-all" or (site.stations and "gw.site-stations" or "gw.site-part")}})
  end
  if ev.cryo then
    local tip = {{"gw.cryo-line", string.format("%.0f", ev.cryo.temperature), string.format("%.2g", ev.cryo.absorbed or 0)}}
    if ev.cryo.capped then tip[2] = {"gw.cryo-capped", string.format("%.0f", 100 * ev.cryo.capped)} end
    add("temperature", string.format("%.0f K", ev.cryo.temperature), W.lines(tip), ev.cryo.capped and WARN or nil)
  end
  local index = v.entity.force.index
  add("detections", tostring(v.detections or 0), {"gw.total-line", storage.detections_by_force[index] or 0,
      storage.coincidences_by_force and storage.coincidences_by_force[index] or 0, v.detections or 0})
  return rows
end
M.figure_rows = figure_rows

------------------------------------------------------------------------------
-- The pane
------------------------------------------------------------------------------

M.MODE, M.LEGEND = "gw_plot_mode", "gw_plot_legend"
-- The buttons of the views: the noise budget, what the factory adds to it, and the vacuum.
M.NOISE, M.ENVIRONMENT, M.VACUUM = "gw_view_noise", "gw_view_environment", "gw_view_vacuum"

function M.legend_shown(u) return u.legend and u.view == "noise" end
-- The side of a cell of the hover grid, in GUI pixels.
local CELL = 13
-- What the pane's other lines take of the screen's height, in GUI pixels, with the window's
-- title bar and margins. The problems scroll in what is left.
local CHROME, OTHER_LINES, PROBLEMS_HEIGHT = 110, 290, 96

-- A vertex's plot of its last lock loss has a slot of its own on the plot surface.
function M.loss_key(unit) return "loss-" .. unit end

local function ago(tick)
  local seconds = math.floor((game.tick - tick) / 60)
  if seconds < 60 then return {"gw.ago-seconds", seconds} end
  if seconds < 3600 then return {"gw.ago-minutes", math.floor(seconds / 60)} end
  return {"gw.ago-hours", string.format("%.1f", seconds / 3600)}
end

-- What the graph shows for a player, u = {mode = "live" or "loss"}: the key of its plot, its
-- curve, the hidden terms and the dashed curve.
local function shown(v, u)
  if u.mode == "loss" and v.loss then return M.loss_key(v.unit), v.loss.curve, v.loss.hidden, nil end
  local ev = v.last
  return v.unit, ev and ev.curve, ev and ev.hidden, v.before
end
M.shown = shown

function M.draw(v, u)
  local key, curve, hidden, before = shown(v, u)
  if not curve then return end
  local title
  if key ~= v.unit then title = {"gw.plot-loss", fmt_range(v.loss.range)} end
  Plot.draw(key, curve, hidden, before, title)
end

-- The names of the lines in a cell, each in its colour.
local function cell_tooltip(names)
  if names == "" then return "" end
  local lines = {}
  for name in names:gmatch("[^,]+") do
    lines[#lines + 1] = name == "before" and W.coloured(BEFORE_COLOUR, {"gw.term-before"})
      or W.coloured(N.COLORS[name], {"gw.term-" .. name})
  end
  return W.lines(lines)
end

-- Give the grid's cells the names of the lines under them, writing only those that changed.
local function sync_hover(camera, u, curve, hidden, before)
  local grid = camera.gw_hover
  local t = grid.tags
  local cells = Plot.lines_by_cell(curve, hidden, before, t.columns, t.rows, t.right, t.bottom)
  local old, children = u.cells or {}, nil
  for i, names in ipairs(cells) do
    if old[i] ~= names then
      children = children or grid.children
      children[i].tooltip = cell_tooltip(names)
    end
  end
  u.cells = cells
end

-- Build the pane into `pane`, no wider than width GUI pixels. sync fills it in.
function M.build(player, pane, u, width)
  local head = pane.add{type = "flow", name = "gw_head", direction = "horizontal"}
  head.style.vertical_align = "center"
  local lock = head.add{type = "label", name = "gw_lock"}
  lock.style.font = "default-large-bold"
  local last = head.add{type = "label", name = "gw_last_loss"}
  last.style.font_color = MUTED
  last.style.left_margin = 4
  local cam_w, cam_h, zoom = Plot.camera_size(Plot.screen(player)[2] - CHROME - OTHER_LINES, width)

  local bar = pane.add{type = "flow", name = "gw_views", direction = "horizontal"}
  bar.style.vertical_align = "center"
  bar.style.top_margin = 4
  bar.add{type = "button", name = M.NOISE, caption = {"gw.view-noise"}, tooltip = {"gw.view-noise-tip"}}
  bar.add{type = "button", name = M.ENVIRONMENT, caption = {"gw.view-environment"}, tooltip = {"gw.view-environment-tip"}}
  bar.add{type = "button", name = M.VACUUM, caption = {"gw.view-vacuum"}, tooltip = {"gw.view-vacuum-tip"}}
  local gap = bar.add{type = "empty-widget"}
  gap.style.horizontally_stretchable = true
  -- One button for the graph's two modes, which names the one it changes to.
  bar.add{type = "button", name = M.MODE}
  bar.add{type = "button", name = M.LEGEND, caption = {"gw.graph-legend"}, tooltip = {"gw.graph-legend-tip"}}
  W.small_button(bar[M.NOISE], 60)
  W.small_button(bar[M.ENVIRONMENT], 60)
  W.small_button(bar[M.VACUUM], 60)
  W.small_button(bar[M.MODE], 106)
  W.small_button(bar[M.LEGEND], 60)

  local surface_index, position = Plot.camera_target(u.unit)
  local camera = pane.add{type = "camera", name = "gw_plot", surface_index = surface_index, position = position, zoom = zoom}
  camera.style.width, camera.style.height = cam_w, cam_h
  local x, y, w, h = Plot.axes_in_camera(cam_w, cam_h, zoom)
  local columns, rows = math.floor(w / CELL), math.floor(h / CELL)
  local grid = camera.add{type = "table", name = "gw_hover", column_count = columns,
    tags = {columns = columns, rows = rows, right = columns * CELL / w, bottom = rows * CELL / h}}
  grid.style.horizontal_spacing, grid.style.vertical_spacing = 0, 0
  -- Padding, as the game ignores the margins of what is inside a camera.
  grid.style.left_padding, grid.style.top_padding = math.floor(x + 0.5), math.floor(y + 0.5)
  for _ = 1, columns * rows do grid.add{type = "empty-widget"}.style.size = CELL end
  u.cells = nil
  EnvironmentView.build(pane, cam_w, cam_h)
  VacuumView.build(pane, cam_w, cam_h)

  local waiting = pane.add{type = "label", name = "gw_no_curve", caption = W.with_info({"gw.no-curve"}), tooltip = {"gw.no-curve-tip"}}
  waiting.style.font_color = MUTED
  local figures = pane.add{type = "table", name = "gw_figures", column_count = 4}
  figures.style.horizontal_spacing = 16
  local problems = pane.add{type = "scroll-pane", name = "gw_problems", direction = "vertical", horizontal_scroll_policy = "never"}
  problems.style.maximal_height = PROBLEMS_HEIGHT
  problems.style.width = cam_w
  problems.add{type = "table", name = "gw_list", column_count = 1}
end

-- Bring the pane up to date, in place. The plot itself is drawn by M.draw.
function M.sync(pane, v, u)
  local ev = v.last
  local head, bar = pane.gw_head, pane.gw_views
  if not ev then
    head.gw_lock.caption = {"gw.status-waiting"}
    head.gw_last_loss.visible = false
    bar.visible = false
    pane.gw_plot.visible, pane.gw_environment.visible, pane.gw_vacuum.visible = false, false, false
    return
  end
  local caption, colour = lock_caption(v, ev)
  head.gw_lock.caption = caption
  head.gw_lock.style.font_color = colour
  if u.mode == "loss" and not v.loss then u.mode = "live" end
  local environment, vacuum = u.view == "environment", u.view == "vacuum"
  local noise = not environment and not vacuum
  bar.visible = true
  bar[M.NOISE].toggled, bar[M.ENVIRONMENT].toggled, bar[M.VACUUM].toggled = noise, environment, vacuum
  local mode, loss = bar[M.MODE], u.mode == "loss"
  mode.visible, bar[M.LEGEND].visible = noise, noise
  mode.caption = {loss and "gw.graph-live" or "gw.graph-loss"}
  mode.enabled = v.loss ~= nil
  mode.tooltip = {loss and "gw.graph-live-tip" or (v.loss and "gw.graph-loss-tip" or "gw.graph-no-loss-tip")}
  bar[M.LEGEND].toggled = u.legend == true

  local last = head.gw_last_loss
  last.visible = true
  last.caption = v.loss and {"gw.last-loss", ago(v.loss.tick)} or {"gw.last-loss-none"}
  last.tooltip = v.loss and W.lines(v.loss.reasons) or {"gw.graph-no-loss-tip"}

  local key, curve, hidden, before = shown(v, u)
  pane.gw_plot.visible = curve ~= nil and noise
  pane.gw_environment.visible = curve ~= nil and environment
  pane.gw_vacuum.visible = vacuum
  if vacuum then VacuumView.sync(pane.gw_vacuum, v) end
  if environment and curve then EnvironmentView.sync(pane.gw_environment, v) end
  pane.gw_no_curve.visible = curve == nil and not vacuum
  if curve and noise then
    local _, position = Plot.camera_target(key)
    pane.gw_plot.position = position
    sync_hover(pane.gw_plot, u, curve, hidden, before)
  end
  W.sync_rows(pane.gw_figures, figure_rows(v, ev), 190)
  local problems = problem_rows(v, ev)
  pane.gw_problems.visible = #problems > 0
  W.sync_rows(pane.gw_problems.gw_list, problems, pane.gw_problems.style.maximal_width - 24)
end

------------------------------------------------------------------------------
-- The floating legend
------------------------------------------------------------------------------

M.LEGEND_WINDOW = "gw_legend"
local LEGEND_WIDTH = 270
-- What the legend's window takes of the screen's width, in GUI pixels.
M.LEGEND_SPACE = 240

function M.close_legend(player, u)
  local frame = player.gui.screen[M.LEGEND_WINDOW]
  if not frame then return end
  -- Keep its place only if the player has moved it.
  local at, placed = frame.location, u.legend_placed
  if not placed or at.x ~= placed.x or at.y ~= placed.y then u.legend_moved = at end
  frame.destroy()
end

-- Show or update the legend: every line on the graph, by its colour. It opens where the player
-- last moved it, or else at `default`, a screen location.
function M.sync_legend(player, v, u, default)
  local _, curve, hidden, before = shown(v, u)
  if not (M.legend_shown(u) and curve) then return M.close_legend(player, u) end
  local rows = {}
  local function add(name, colour)
    rows[#rows + 1] = {key = name, cells = {W.coloured(colour, "■"), {"gw.term-" .. name}}}
  end
  add("total", N.COLORS.total)
  for _, k in ipairs(N.TERMS) do if not (hidden and hidden[k]) then add(k, N.COLORS[k]) end end
  if not (hidden and hidden.sql) then add("sql", N.COLORS.sql) end
  if before and game.tick - before.tick < Plot.BEFORE_TICKS then add("before", BEFORE_COLOUR) end
  if hidden and next(hidden) then
    rows[#rows + 1] = {key = "hidden", cells = {"", W.with_info({"gw.hidden-short"})}, tip = {"gw.hidden-terms"}, colour = MUTED}
  end
  local frame = player.gui.screen[M.LEGEND_WINDOW]
  if not frame then
    frame = player.gui.screen.add{type = "frame", name = M.LEGEND_WINDOW, direction = "vertical"}
    W.title_bar(frame, {"gw.graph-legend"}, M.LEGEND_WINDOW .. "_close")
    local body = frame.add{type = "frame", name = "body", direction = "vertical", style = "inside_shallow_frame_with_padding"}
    body.add{type = "table", name = "rows", column_count = 2}
    frame.location = u.legend_moved or default
    u.legend_placed = not u.legend_moved and default or nil
    frame.bring_to_front()
  end
  W.sync_rows(frame.body.rows, rows, LEGEND_WIDTH - 60)
end

M.pem_rows = pem_rows
M.network_rows = network_rows
M.pump_status = Outlook.pump_status
M.fmt_p = fmt_p
return M
