--[[
The vacuum panel, opened by clicking a pump chamber or a beam tube: the pressure there and
along the arm, the pump's state, and where it sits on the pressure profile.
]]

local Plot = require("scripts.plot")
local Vac = require("scripts.vacuum")
local Detectors = require("shared.detectors")
local Envelope = require("scripts.detector.envelope")
local Status = require("scripts.gui.status_panel")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local vacuum_profile = Envelope.vacuum_profile
local pump_status, fmt_p = Status.pump_status, Status.fmt_p

local M = {}

local VACUUM_PANEL = "gw_vacuum_panel"

-- Everything the vacuum panel shows for a pump chamber or beam tube, as plain data
-- (the tests read it through the vacuum_info remote).
local function vacuum_info(entity)
  local unit = entity.unit_number
  local info = {name = entity.name, is_pump = Vac.PUMPS[entity.name] ~= nil, sealed = false}
  local v, where
  for _, cand in pairs(storage.vertices) do
    local w = cand.vac and cand.vac.cell_of and cand.vac.cell_of[unit]
    if w and cand.last and cand.last.vacuum then v, where = cand, w break end
  end
  if not v then return info end
  local ev, cells = v.last, v.vac.cells
  local i0, i1 = where[1], where[2]
  local here = {h2 = 0, h2o = 0, n2 = 0}
  local k0, k1, age = math.huge, 0, 0
  for i = i0, i1 do
    local c = cells[i]
    for _, g in ipairs(Vac.SPECIES) do here[g] = here[g] + c.state[g] / (i1 - i0 + 1) end
    k0, k1 = math.min(k0, c.k0), math.max(k1, c.k1)
    age = math.max(age, c.state.age or 0)
  end
  local dir = cells[i0].dir
  if not dir then            -- a pump beside the main chamber: show it with the first arm
    for _, c in ipairs(cells) do dir = dir or c.dir end
  end
  local arm = ev.vacuum.arms[dir]
  if not arm then return info end
  info.sealed = true
  info.vertex = v.unit
  info.dir = dir
  info.here = here
  info.total = Vac.total(here)
  info.limit = Vac.LOCK_COLUMN
  info.arm_column = arm.column
  info.arm_length = arm.length
  info.k0, info.k1 = k0, k1
  local class = class_of(v)
  info.chamber = cells[i0].kind == "chamber" and (cells[i0].dir and "end" or "main") or nil
  info.unit = class.unit
  info.distance = (info.chamber == "main" and 0 or (k0 + k1) / 2 + class.reach - 1) * class.metres_per_tile
    / (class.unit == "km" and 1000 or 1)
  info.sealed_with_rubber = class.permeation_per_tile ~= nil
  -- On the profile, the first arm in the chain is drawn to the left of the vertex.
  for _, c in ipairs(cells) do
    if c.dir then
      info.profile_x = c.dir == dir and -info.distance or info.distance
      break
    end
  end
  info.age_h = age
  info.baked = (ev.p and ev.p.uhv and age >= Vac.BAKE_HOURS) or false
  -- The nearest other pump chambers either side, in tiles of tube between.
  for _, c in ipairs(cells) do
    if c.pump and c.pump ~= unit and c.dir == dir then
      if c.k1 < k0 then
        local gap = k0 - c.k1 - 1
        if not info.pump_in or gap < info.pump_in then info.pump_in = gap end
      elseif c.k0 > k1 then
        local gap = c.k0 - k1 - 1
        if not info.pump_out or gap < info.pump_out then info.pump_out = gap end
      end
    end
  end
  if info.is_pump then
    local pm = ev.vacuum.pumps[unit]
    if pm then
      local def = Vac.PUMPS[entity.name]
      info.status = pump_status(pm)
      info.start = def.start
      info.speed = pm.sp or {h2 = 0, h2o = 0, n2 = 0}
      info.regen_h = pm.ps.regen or 0
      if def.cap then
        info.load = {surf = def.cap.surf and pm.ps.surf / def.cap.surf,
                     h2 = def.cap.h2 and pm.ps.h2 / def.cap.h2}
      end
      info.kw = (entity.power_usage or 0) * 60 / 1000
      info.passive = def.passive or false
    end
  end
  return info
end

local function fmt_pct(x) return string.format("%.0f", 100 * math.min(1, math.max(0, x))) end

local function build_vacuum_panel(player, content, entity)
  content.clear()
  local function line(parent, caption, font, color)
    local l = parent.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = Plot.CAMERA_WIDTH
    if font then l.style.font = font end
    if color then l.style.font_color = color end
    return l
  end
  local info = vacuum_info(entity)
  if not info.sealed then
    line(content, {"gw.vp-not-sealed"}, "default-bold", {1, 0.45, 0.35})
    Plot.clear_profile_mark(player)
    return
  end
  local good, warn, bad = {0.45, 1, 0.45}, {1, 0.8, 0.3}, {1, 0.45, 0.35}

  -- State.
  if info.is_pump and info.status then
    local caption, colour
    if info.status == "pumping" then caption, colour = {"gw.pump-running"}, good
    elseif info.status == "waiting" then caption, colour = {"gw.pump-waiting", fmt_p(info.start)}, warn
    elseif info.status == "regenerating" then
      caption, colour = {"gw.pump-regenerating", string.format("%.1f", info.regen_h)}, warn
    else caption, colour = {"gw.pump-no-power"}, bad end
    line(content, caption, "default-bold", colour)
  end
  if info.total <= info.limit then
    line(content, {"gw.vp-below-limit", fmt_p(info.total)}, info.is_pump and nil or "default-bold", good)
  else
    line(content, {"gw.vp-above-limit", fmt_p(info.total), fmt_p(info.limit)}, info.is_pump and nil or "default-bold", bad)
  end
  if info.chamber then
    line(content, {"gw.vp-at-" .. info.chamber, DIR_NAMES[info.dir]})
  end
  local tiles = info.k0 == info.k1 and {"gw.vp-tile", info.k0} or {"gw.vp-tiles", info.k0, info.k1}
  if not info.chamber then line(content, {"gw.vp-where", DIR_NAMES[info.dir], tiles, info.arm_length, string.format("%.3g", info.distance), info.unit}) end

  -- Pressures here and along the arm, and the pump's speed, by gas.
  content.add{type = "line"}
  local cols = info.is_pump and 4 or 3
  local t = content.add{type = "table", column_count = cols}
  t.style.horizontal_spacing = 24
  local heads = {{"gw.vp-head-gas"}, {"gw.vp-head-here"}, {"gw.vp-head-arm"}}
  if info.is_pump then heads[4] = {"gw.vp-head-speed"} end
  for _, h in ipairs(heads) do line(t, h, "default-bold") end
  for _, g in ipairs({"h2", "h2o", "n2", "total"}) do
    line(t, {"gw.vp-gas-" .. g}, nil, Plot.GAS_COLOURS[g])
    if g == "total" then
      line(t, fmt_p(info.total))
      line(t, fmt_p(Vac.sum(info.arm_column)))
      if info.is_pump then line(t, "") end
    else
      line(t, fmt_p(info.here[g]))
      line(t, fmt_p(info.arm_column[g]))
      if info.is_pump then line(t, string.format("%.0f", info.speed and info.speed[g] or 0)) end
    end
  end

  -- The pump's load and power, the walls, and the neighbouring pumps.
  content.add{type = "line"}
  if info.is_pump then
    if info.load then
      local parts = {""}
      if info.load.surf then parts[#parts + 1] = {"gw.vp-load-surf", fmt_pct(info.load.surf)} end
      if info.load.h2 then parts[#parts + 1] = {"gw.vp-load-h2", fmt_pct(info.load.h2)} end
      line(content, {"gw.vp-load", parts})
    end
    line(content, {info.passive and "gw.vp-power-passive" or "gw.vp-power", string.format("%.0f", info.kw or 0)})
  end
  line(content, {"gw.vp-walls", string.format("%.0f", info.age_h),
                 info.baked and {"gw.vp-baked"} or info.sealed_with_rubber and {"gw.vp-rubber"} or {"gw.vp-unbaked"}})
  local function gap(n) return n and {"gw.vp-gap", n} or {"gw.vp-gap-none"} end
  if not info.sealed_with_rubber then line(content, {"gw.vp-neighbours", gap(info.pump_in), gap(info.pump_out)}) end

  -- Where it sits on the pressure profile.
  local v = storage.vertices[info.vertex]
  local prof = v and vacuum_profile(v)
  if prof and #prof.x > 1 then
    Plot.draw_profile(v.unit, prof)
    Plot.draw_profile_mark(v.unit, player, info.profile_x)
    local surface_index, position = Plot.profile_camera_target(v.unit)
    -- The profile shrinks to leave room on the screen for the panel's title and the lines
    -- above it (scripts/plot.lua, camera_size).
    local cam_w, cam_h, zoom = Plot.camera_size(Plot.screen(player)[2] - 110 - 20 * #content.children,
      Plot.screen(player)[1] - 60)
    local cam = content.add{type = "camera", surface_index = surface_index, position = position, zoom = zoom}
    cam.style.width = cam_w
    cam.style.height = cam_h
    local legend = content.add{type = "table", column_count = 5}
    for _, k in ipairs({"h2", "h2o", "n2", "total"}) do line(legend, {"gw.gas-" .. k}, nil, Plot.GAS_COLOURS[k]) end
    line(legend, {"gw.vp-mark"}, nil, Plot.MARK_COLOUR)
  end
end

local function close_vacuum_panel(player)
  local frame = player.gui.screen[VACUUM_PANEL]
  if frame then frame.destroy() end
  Plot.clear_profile_mark(player)
  if storage.vacuum_panels then storage.vacuum_panels[player.index] = nil end
end

local function open_vacuum_panel(player, entity)
  local screen = player.gui.screen
  local frame = screen[VACUUM_PANEL]
  local location = frame and frame.location
  if frame then frame.destroy() end
  frame = screen.add{type = "frame", name = VACUUM_PANEL, direction = "vertical"}
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = entity.localised_name, style = "frame_title", ignored_by_interaction = true}
  local filler = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  filler.style.horizontally_stretchable = true
  filler.style.height = 24
  bar.add{type = "sprite-button", name = VACUUM_PANEL .. "_close", style = "close_button",
          sprite = "utility/close", tooltip = {"gui.close-instruction"}}
  local content = frame.add{type = "frame", name = "content", direction = "vertical", style = "inside_shallow_frame_with_padding"}
  if location then frame.location = location else frame.auto_center = true end
  storage.vacuum_panels = storage.vacuum_panels or {}
  storage.vacuum_panels[player.index] = entity
  build_vacuum_panel(player, content, entity)
  player.opened = frame
end

local function refresh_vacuum_panels()
  for index, entity in pairs(storage.vacuum_panels or {}) do
    local player = game.get_player(index)
    local frame = player and player.gui.screen[VACUUM_PANEL]
    if not (player and frame) then
      if storage.vacuum_panels then storage.vacuum_panels[index] = nil end
    elseif not entity.valid then
      close_vacuum_panel(player)
    else
      build_vacuum_panel(player, frame.content, entity)
    end
  end
end

local function vacuum_panel_target(entity)
  return entity and entity.valid and (Detectors.by_tube[entity.name] ~= nil or Vac.PUMPS[entity.name] ~= nil)
end

M.PANEL = VACUUM_PANEL
M.info = vacuum_info
M.open = open_vacuum_panel
M.close = close_vacuum_panel
M.refresh = refresh_vacuum_panels
M.is_target = vacuum_panel_target
return M
