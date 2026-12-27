--[[
Noise curve plot.

Factorio's GUI has no chart widget, so the plot is drawn with the rendering API
on a hidden surface, and the status panel shows it through a camera element.
Each vertex chamber gets its own plot region on that surface.
]]

local N = require("scripts.noise")

local P = {}

local SURFACE = "gw-noise-plots"
local W, H = 10, 6          -- plot area in tiles
-- Margins round the plot area, in tiles: room for the title, tick labels, and axis titles.
local LEFT, RIGHT, TOP, BOTTOM = 2.4, 0.5, 0.8, 1.6
local SLOT_SPACING = 32     -- tiles between plot regions
P.CAMERA_WIDTH, P.CAMERA_HEIGHT = 592, 386   -- the shape of the area with its margins
P.CAMERA_ZOOM = math.min(P.CAMERA_WIDTH / ((LEFT + W + RIGHT) * 32),
                         P.CAMERA_HEIGHT / ((TOP + H + BOTTOM) * 32))

-- A camera's scale for a player: 1 at full size, smaller to fit within height and width GUI
-- pixels. A camera that does not fit is squashed by the frame round it while its zoom stays,
-- which cuts off the axis titles at its edges, so it shrinks instead, down to a third, where
-- the labels can still be read.
function P.fit(full_w, full_h, height, width)
  return math.max(0.33, math.min(1, height / full_h, (width or full_w) / full_w))
end

-- Where the plot's axes lie in a camera of that size and zoom: the left, top, width and height
-- of the box between them, in GUI pixels.
function P.axes_in_camera(cam_w, cam_h, zoom)
  local k = zoom * 32
  return cam_w / 2 - k * (W + RIGHT - LEFT) / 2, cam_h / 2 - k * (H + BOTTOM - TOP) / 2, k * W, k * H
end

-- The camera's size and zoom for a player, as large as CAMERA_WIDTH by CAMERA_HEIGHT and no
-- larger than height by width GUI pixels. Sizes are in GUI pixels, which the display scale
-- enlarges, and the game scales a camera's zoom with them, so the zoom is the same at any
-- display scale. A camera zooms in no further than 3, and this never asks for more than
-- CAMERA_ZOOM.
function P.camera_size(height, width)
  local k = P.fit(P.CAMERA_WIDTH, P.CAMERA_HEIGHT, height, width)
  return math.floor(P.CAMERA_WIDTH * k), math.floor(P.CAMERA_HEIGHT * k), P.CAMERA_ZOOM * k
end

-- How much of the screen, in GUI pixels, a player has: {width, height}.
function P.screen(player)
  local s = player.display_scale
  return {player.display_resolution.width / s, player.display_resolution.height / s}
end

-- Fixed axes, the same for every detector, so that curves compare at a glance: 1 Hz to
-- 5 kHz, and strain from 1e-26 to 1e-14 /sqrt(Hz), which holds the first prototype at its best
-- (about 1e-16) and Cosmic Explorer's floor (about 1.5e-25) with room for the seismic wall.
P.F_LO, P.F_HI = 1, 5e3
P.Y_LO, P.Y_HI = -26, -14   -- decades of strain
local LOG_FMIN = math.log(P.F_LO, 10)
local LOG_SPAN = math.log(P.F_HI, 10) - LOG_FMIN
local DECADES = P.Y_HI - P.Y_LO

local function surface()
  local s = storage.plot_surface
  if s and s.valid then return s end
  s = game.get_surface(SURFACE)
  if not s then
    s = game.create_surface(SURFACE)
    s.generate_with_lab_tiles = true -- plain lab floor, no terrain, trees, or enemies
  end
  s.always_day = true
  s.show_clouds = false
  for _, force in pairs(game.forces) do force.set_surface_hidden(s, true) end
  storage.plot_surface = s
  return s
end

local function slot_origin(unit)
  storage.plot_slots = storage.plot_slots or {}
  storage.plot_next_slot = storage.plot_next_slot or 0
  local slot = storage.plot_slots[unit]
  if not slot then
    slot = storage.plot_next_slot
    storage.plot_next_slot = slot + 1
    storage.plot_slots[unit] = slot
    local s = surface()
    s.request_to_generate_chunks({x = slot * SLOT_SPACING + W / 2, y = H / 2}, 1)
    s.force_generate_chunk_requests()
  end
  return {x = slot * SLOT_SPACING, y = 0}
end

-- The hidden surface and a region of it, for other plots (scripts/gui/observatory.lua).
-- A key is a vertex's unit number, or any other number that is not one.
P.surface = surface
P.slot_origin = slot_origin
P.SLOT_SPACING = SLOT_SPACING

-- Where the camera for a vertex should look, and on which surface.
function P.camera_target(unit)
  local o = slot_origin(unit)
  return surface().index, {x = o.x + (W + RIGHT - LEFT) / 2, y = o.y + (H + BOTTOM - TOP) / 2}
end

function P.clear(unit)
  local objects = storage.plot_objects and storage.plot_objects[unit]
  if objects then
    for _, obj in pairs(objects) do
      if obj.valid then obj.destroy() end
    end
    storage.plot_objects[unit] = nil
  end
end

local function log10(x) return math.log(x, 10) end

-- A range in the unit that suits it: pc, kpc, Mpc or Gpc.
function P.fmt_range(mpc)
  if mpc >= 1000 then return string.format("%.2f Gpc", mpc / 1000) end
  if mpc >= 1 then return string.format("%.0f Mpc", mpc) end
  if mpc >= 1e-3 then return string.format("%.0f kpc", mpc * 1000) end
  if mpc >= 1e-4 then return string.format("%.1f kpc", mpc * 1000) end
  return string.format("%.2g pc", mpc * 1e6)
end

-- The index of the last frequency on the axis.
function P.last_point(freqs)
  local n = #freqs
  while n > 1 and freqs[n] > P.F_HI * (1 + 1e-6) do n = n - 1 end
  return n
end

--[[
Which lines pass through each cell of a grid laid over the axes, for the names that hovering on
the plot shows (scripts/gui/status_panel.lua). Returns a list, row by row from the top left, of
the names of the lines in each cell joined by commas, or "": the keys of noise.lua's terms,
"sql", "total" and, for the dashed curve, "before". A line counts for a cell it passes within
HOVER_REACH of a cell's height of, so that a thin line is easy to hit. right, bottom: how much
of the axes' width and height the grid covers, which whole pixels leave a little short of 1.
]]
P.HOVER_REACH = 0.4
function P.lines_by_cell(curve, hidden, before, columns, rows, right, bottom)
  local cells = {}
  for i = 1, columns * rows do cells[i] = "" end
  local last = P.last_point(curve.freqs)
  local function column(f) return (log10(f) - LOG_FMIN) / LOG_SPAN / right * columns end
  local function row(h) return (P.Y_HI - log10(h * N.STRAIN_SCALE)) / DECADES / bottom * rows end
  local function mark(name, values)
    local lo, hi = {}, {}
    for i = 1, last - 1 do
      if values[i] > 0 and values[i + 1] > 0 then
        local x1, x2 = column(curve.freqs[i]), column(curve.freqs[i + 1])
        local y1, y2 = row(values[i]), row(values[i + 1])
        for c = math.max(0, math.floor(x1)), math.min(columns - 1, math.floor(x2)) do
          -- The piece of the segment inside this column.
          local a = y1 + (y2 - y1) * math.max(0, (c - x1) / (x2 - x1))
          local b = y1 + (y2 - y1) * math.min(1, (c + 1 - x1) / (x2 - x1))
          lo[c] = math.min(lo[c] or a, a, b)
          hi[c] = math.max(hi[c] or a, a, b)
        end
      end
    end
    for c, top in pairs(lo) do
      for r = math.max(0, math.floor(top - P.HOVER_REACH)), math.min(rows - 1, math.floor(hi[c] + P.HOVER_REACH)) do
        local i = r * columns + c + 1
        cells[i] = cells[i] == "" and name or cells[i] .. "," .. name
      end
    end
  end
  mark("total", curve.total)
  for _, k in ipairs(N.TERMS) do
    if not (hidden and hidden[k]) then mark(k, curve.terms[k]) end
  end
  if curve.sql and not (hidden and hidden.sql) then mark("sql", curve.sql) end
  if before and before.total and game.tick - before.tick < P.BEFORE_TICKS then mark("before", before.total) end
  return cells
end

-- How long the curve from before a part went in or came out stays on the plot: ten minutes.
P.BEFORE_TICKS = 10 * 60 * 60

-- Draw (or redraw) the plot for one vertex from a curve made by noise.curve. hidden: a set
-- of terms to leave out (they still count in the total), or nil. before: the total curve and
-- range from before the detector's parts last changed, {total, range, tick}, or nil, drawn
-- dashed beneath the rest for P.BEFORE_TICKS, so that a part's effect can be seen. title: the
-- plot's title, or nil for the live noise budget's. unit is a vertex's unit number, or any
-- other key of a plot of its own.
function P.draw(unit, curve, hidden, before, title)
  P.clear(unit)
  local s = surface()
  local o = slot_origin(unit)
  local objects = {}
  storage.plot_objects = storage.plot_objects or {}
  storage.plot_objects[unit] = objects

  local function add(obj) objects[#objects + 1] = obj end
  local scale = N.STRAIN_SCALE

  local ylo, yhi = P.Y_LO, P.Y_HI

  -- The curve's grid runs a little past both ends of the axis: the first point is drawn at the
  -- edge, and those above the last are left out.
  local function px(f) return o.x + W * math.max(0, math.min(1, (log10(f) - LOG_FMIN) / LOG_SPAN)) end
  local last = P.last_point(curve.freqs)
  local function py(v) return o.y + H * (yhi - log10(v)) / DECADES end

  add(rendering.draw_rectangle{
    surface = s, filled = true, color = {0.07, 0.07, 0.09},
    left_top = {o.x - LEFT, o.y - TOP}, right_bottom = {o.x + W + RIGHT, o.y + H + BOTTOM},
  })

  -- Grid and labels.
  local grid = {0.25, 0.25, 0.28}
  for _, tick in ipairs({{10, "10"}, {100, "100"}, {1000, "1k"}}) do
    add(rendering.draw_line{surface = s, color = grid, width = 1,
      from = {px(tick[1]), o.y}, to = {px(tick[1]), o.y + H}})
  end
  for _, tick in ipairs({{1, "1"}, {10, "10"}, {100, "100"}, {1000, "1k"}, {5000, "5k"}}) do
    add(rendering.draw_text{surface = s, color = {0.7, 0.7, 0.7}, scale = 0.8, alignment = "center",
      text = tick[2], target = {px(tick[1]), o.y + H + 0.1}})
  end
  -- A line at each decade, and a label at every second one, which is all that fits.
  for d = ylo + 1, yhi - 1 do
    local y = py(10 ^ d)
    add(rendering.draw_line{surface = s, color = grid, width = 1,
      from = {o.x, y}, to = {o.x + W, y}})
  end
  for d = ylo, yhi, 2 do
    add(rendering.draw_text{surface = s, color = {0.7, 0.7, 0.7}, scale = 0.8, alignment = "right",
      text = "1e" .. d, target = {o.x - 0.1, py(10 ^ d) - 0.3}})
  end
  add(rendering.draw_rectangle{surface = s, color = {0.5, 0.5, 0.55}, width = 1, filled = false,
    left_top = {o.x, o.y}, right_bottom = {o.x + W, o.y + H}})
  local label = {0.85, 0.85, 0.85}
  add(rendering.draw_text{surface = s, color = label, scale = 0.9, alignment = "center",
    text = title or {"gw.plot-live"}, target = {o.x + W / 2, o.y - 0.7}})
  add(rendering.draw_text{surface = s, color = label, scale = 0.85, alignment = "center",
    text = "Frequency [Hz]", target = {o.x + W / 2, o.y + H + 0.75}})
  add(rendering.draw_text{surface = s, color = label, scale = 0.85, alignment = "center",
    orientation = 0.75, -- reads bottom to top
    text = "Strain noise [1/√Hz]", target = {o.x - LEFT + 0.15, o.y + H / 2}})

  -- One polyline per term, clipped to the plot area. Total last, on top.
  local top, bottom = o.y, o.y + H
  local function polyline(values, color, width)
    for i = 1, last - 1 do
      local v1, v2 = values[i] * scale, values[i + 1] * scale
      if v1 > 0 and v2 > 0 then
        local y1, y2 = py(v1), py(v2)
        if not ((y1 < top and y2 < top) or (y1 > bottom and y2 > bottom)) then
          add(rendering.draw_line{
            surface = s, color = color, width = width,
            from = {px(curve.freqs[i]), math.max(top, math.min(bottom, y1))},
            to = {px(curve.freqs[i + 1]), math.max(top, math.min(bottom, y2))},
          })
        end
      end
    end
  end
  if before and before.total and game.tick - before.tick < P.BEFORE_TICKS then
    local grey = {0.6, 0.6, 0.65}
    for i = 1, last - 1, 2 do
      local v1, v2 = before.total[i] * scale, before.total[i + 1] * scale
      local y1, y2 = py(v1), py(v2)
      if v1 > 0 and v2 > 0 and not ((y1 < top and y2 < top) or (y1 > bottom and y2 > bottom)) then
        add(rendering.draw_line{surface = s, color = grey, width = 3,
          from = {px(curve.freqs[i]), math.max(top, math.min(bottom, y1))},
          to = {px(curve.freqs[i + 1]), math.max(top, math.min(bottom, y2))}})
      end
    end
    add(rendering.draw_text{surface = s, color = grey, scale = 0.8, alignment = "right",
      text = {"gw.plot-before", P.fmt_range(before.range or 0)},
      target = {o.x + W - 0.15, o.y + 0.1}})
  end
  for _, k in ipairs(N.TERMS) do
    if not (hidden and hidden[k]) then polyline(curve.terms[k], N.COLORS[k], 2) end
  end
  -- The standard quantum limit (1.29), dashed: a detector reaches it, and with a filter
  -- cavity (2.27) or a chosen readout angle (2.32) passes below it.
  if curve.sql and not (hidden and hidden.sql) then
    local n = last
    local v1, v2 = curve.sql[1] * scale, curve.sql[n] * scale
    local y1, y2 = py(v1), py(v2)
    local x1, x2 = px(curve.freqs[1]), px(curve.freqs[n])
    -- A straight line on log axes: clip it to the plot area.
    local function at(y) return x1 + (x2 - x1) * (y - y1) / (y2 - y1) end
    -- It falls from left to right: y grows downwards.
    if y1 < top then x1, y1 = at(top), top end
    if y2 > bottom then x2, y2 = at(bottom), bottom end
    if x1 < x2 then
      add(rendering.draw_line{surface = s, color = N.COLORS.sql, width = 2, dash_length = 0.25, gap_length = 0.15,
        from = {x1, y1}, to = {x2, y2}})
    end
  end
  polyline(curve.total, N.COLORS.total, 3)
end

------------------------------------------------------------------------------
-- Pressure profile along the arms
------------------------------------------------------------------------------

local PROFILE_DY = H + TOP + BOTTOM + 1     -- below the noise plot, in the same slot
local GAS_COLOURS = {h2 = {0.4, 0.75, 1.0}, h2o = {0.3, 0.9, 0.6}, n2 = {0.9, 0.55, 0.9}, total = {1, 1, 1}}
P.GAS_COLOURS = GAS_COLOURS

function P.profile_camera_target(unit)
  local o = slot_origin(unit)
  return surface().index, {x = o.x + (W + RIGHT - LEFT) / 2, y = o.y + PROFILE_DY + (H + BOTTOM - TOP) / 2}
end

--[[
Draw the pressure along the vacuum envelope. profile: {x = {distance from the vertex, one
arm negative}, unit = "km" or "m", h2, h2o, n2, total = {Torr per cell}, pumps = {x of each pump},
limit = Torr, the lock requirement}.
]]
function P.draw_profile(unit, profile)
  storage.profile_objects = storage.profile_objects or {}
  for _, obj in pairs(storage.profile_objects[unit] or {}) do if obj.valid then obj.destroy() end end
  local s = surface()
  local o = slot_origin(unit)
  o = {x = o.x, y = o.y + PROFILE_DY}
  local objects = {}
  storage.profile_objects[unit] = objects
  local function add(obj) objects[#objects + 1] = obj end
  local xs = profile.x
  if #xs < 2 then return end

  local xlo, xhi = xs[1], xs[#xs]
  if xhi - xlo < 1e-6 then xhi = xlo + 1 end
  local vmin, vmax = math.huge, 0
  for _, k in ipairs({"h2", "h2o", "n2", "total"}) do
    for _, v in ipairs(profile[k]) do
      if v > 0 then vmin = math.min(vmin, v); vmax = math.max(vmax, v) end
    end
  end
  vmax = math.max(vmax, profile.limit or 0)
  local yhi = math.ceil(log10(math.max(vmax, 1e-15)))
  local ylo = math.max(math.floor(log10(math.max(vmin, 1e-15))), yhi - 12)
  if yhi - ylo < 2 then ylo = yhi - 2 end
  local span = yhi - ylo
  local function px(x) return o.x + W * (x - xlo) / (xhi - xlo) end
  -- For the markers that pump and tube panels draw on this plot.
  storage.profile_axes = storage.profile_axes or {}
  storage.profile_axes[unit] = {xlo = xlo, xhi = xhi, x = o.x, y = o.y}
  local function py(v) return o.y + H * (yhi - log10(math.max(v, 10 ^ ylo))) / span end

  add(rendering.draw_rectangle{surface = s, filled = true, color = {0.07, 0.07, 0.09},
    left_top = {o.x - LEFT, o.y - TOP}, right_bottom = {o.x + W + RIGHT, o.y + H + BOTTOM}})
  local grid = {0.25, 0.25, 0.28}
  local step = math.max(1, math.ceil(span / 6))
  for d = ylo, yhi, step do
    local y = py(10 ^ d)
    add(rendering.draw_line{surface = s, color = grid, width = 1, from = {o.x, y}, to = {o.x + W, y}})
    add(rendering.draw_text{surface = s, color = {0.7, 0.7, 0.7}, scale = 0.8, alignment = "right",
      text = "1e" .. d, target = {o.x - 0.1, y - 0.3}})
  end
  for _, x in ipairs({xlo, 0, xhi}) do
    if x >= xlo and x <= xhi then
      add(rendering.draw_line{surface = s, color = grid, width = 1, from = {px(x), o.y}, to = {px(x), o.y + H}})
      add(rendering.draw_text{surface = s, color = {0.7, 0.7, 0.7}, scale = 0.8, alignment = "center",
        text = string.format("%.3g", math.abs(x)), target = {px(x), o.y + H + 0.1}})
    end
  end
  -- Pump chambers, as ticks along the bottom.
  for _, x in ipairs(profile.pumps or {}) do
    add(rendering.draw_line{surface = s, color = {0.55, 0.55, 0.6}, width = 2,
      from = {px(x), o.y + H - 0.25}, to = {px(x), o.y + H}})
  end
  if profile.limit then
    local y = py(profile.limit)
    add(rendering.draw_line{surface = s, color = {1, 0.35, 0.3}, width = 1, dash_length = 0.2, gap_length = 0.15,
      from = {o.x, y}, to = {o.x + W, y}})
  end
  add(rendering.draw_rectangle{surface = s, color = {0.5, 0.5, 0.55}, width = 1, filled = false,
    left_top = {o.x, o.y}, right_bottom = {o.x + W, o.y + H}})
  local label = {0.85, 0.85, 0.85}
  add(rendering.draw_text{surface = s, color = label, scale = 0.9, alignment = "center",
    text = "Pressure along the arms", target = {o.x + W / 2, o.y - 0.7}})
  add(rendering.draw_text{surface = s, color = label, scale = 0.85, alignment = "center",
    text = "Distance from the vertex [" .. (profile.unit or "km") .. "]", target = {o.x + W / 2, o.y + H + 0.75}})
  add(rendering.draw_text{surface = s, color = label, scale = 0.85, alignment = "center", orientation = 0.75,
    text = "Pressure [Torr]", target = {o.x - LEFT + 0.15, o.y + H / 2}})
  for _, k in ipairs({"h2", "h2o", "n2", "total"}) do
    local v = profile[k]
    for i = 1, #xs - 1 do
      if v[i] > 0 or v[i + 1] > 0 then
        add(rendering.draw_line{surface = s, color = GAS_COLOURS[k], width = k == "total" and 3 or 2,
          from = {px(xs[i]), py(v[i])}, to = {px(xs[i + 1]), py(v[i + 1])}})
      end
    end
  end
end

P.MARK_COLOUR = {1, 0.75, 0.2}

-- A vertical line on a vertex's pressure profile at x, seen only by one player:
-- where the pump chamber or tube section that player has open sits. Replaces that
-- player's previous marker.
function P.draw_profile_mark(unit, player, x)
  storage.profile_marks = storage.profile_marks or {}
  local old = storage.profile_marks[player.index]
  if old and old.valid then old.destroy() end
  storage.profile_marks[player.index] = nil
  local a = storage.profile_axes and storage.profile_axes[unit]
  if not (a and x) then return end
  local px = a.x + W * (x - a.xlo) / (a.xhi - a.xlo)
  storage.profile_marks[player.index] = rendering.draw_line{surface = surface(), color = P.MARK_COLOUR,
    width = 2, from = {px, a.y}, to = {px, a.y + H}, players = {player}}
end

function P.clear_profile_mark(player)
  local old = storage.profile_marks and storage.profile_marks[player.index]
  if old and old.valid then old.destroy() end
  if storage.profile_marks then storage.profile_marks[player.index] = nil end
end

function P.clear_profile(unit)
  local objects = storage.profile_objects and storage.profile_objects[unit]
  for _, obj in pairs(objects or {}) do if obj.valid then obj.destroy() end end
  if storage.profile_objects then storage.profile_objects[unit] = nil end
end

return P
