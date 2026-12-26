--[[
The status panel beside the vertex chamber's inventory: lock, noise curve, range, the
factory's noise, and the network bonus.
]]

local N = require("scripts.noise")
local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Vac = require("scripts.vacuum")
local Strain = require("shared.strain_data")
local Network = require("shared.network")
local Tuning = require("scripts.gui.tuning")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local is_vertex = S.is_vertex
local CRAB_THRESHOLD = N.CRAB_THRESHOLD

local M = {}

local PANEL = "gw_status_panel"

local fmt_range = Plot.fmt_range

-- A contributor's label, "kind|name", as a localised name.
local function source_name(label)
  local kind, name = label:match("^([^|]+)|(.*)$")
  if kind == "blast" then return {"gw.pem-" .. name} end
  if kind == "launch" then return {"gw.pem-launch"} end
  if name and prototypes.entity[name] then return prototypes.entity[name].localised_name end
  return label
end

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

local function add_pem(frame, line, v, ev)
  local rows = pem_rows(v, ev)
  if not rows then return end
  frame.add{type = "line"}
  for i, caption in ipairs(rows) do line(frame, caption, i == 1 and "default-bold" or nil) end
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

local function add_network(frame, line, v)
  for _, caption in ipairs(network_rows(v)) do line(frame, caption) end
end

local function fmt_p(x) return string.format("%.1e", x) end

-- What a pump chamber is doing: "pumping", "waiting" (for the arm to be roughed
-- below its starting pressure), "regenerating", or "no-power".
local function pump_status(pm)
  local def = Vac.PUMPS[pm.ps.name]
  if pm.ps.regen and pm.ps.regen > 0 then return "regenerating" end
  if not pm.powered and not def.passive then return "no-power" end
  if def.rough or pm.ps.running then return "pumping" end
  return "waiting"
end

-- The width of the text column beside the plot, in GUI pixels.
local INFO_WIDTH = 360
-- Room the frame's title bar, padding and the game's margins take, in GUI pixels.
local CHROME = 110
local LINE_HEIGHT = 20

-- The longest name a player may give a detector.
M.NAME_LENGTH = 40
local NAME_FIELD = "gw_detector_name"
M.NAME_FIELD = NAME_FIELD

-- The detector's name, in a field the player can edit. It is made once and kept, like the
-- dials, so that the panel's redraw each second does not take it away from a player typing.
local function name_row(outer, v)
  if outer.gw_name then return end
  local flow = outer.add{type = "flow", name = "gw_name", direction = "horizontal"}
  flow.style.vertical_align = "center"
  flow.add{type = "label", caption = {"gw.detector-name"}, style = "bold_label"}
  local field = flow.add{type = "textfield", name = NAME_FIELD, text = v.name or "",
                         tags = {unit = v.unit, rename = true}, lose_focus_on_confirm = true}
  field.style.width = 260
  field.tooltip = {"gw.detector-name-tooltip"}
end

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

local function build_panel(player, outer, v)
  -- Two columns: the plot with its legend, and the text beside it. The body of each is
  -- redrawn each second; the dials under the text stay, so that a slider being dragged is
  -- not rebuilt under the mouse.
  name_row(outer, v)
  local row = outer.gw_row or outer.add{type = "flow", name = "gw_row", direction = "horizontal"}
  row.style.horizontal_spacing = 12
  local left = row.gw_body or row.add{type = "flow", name = "gw_body", direction = "vertical"}
  local side = row.gw_side or row.add{type = "flow", name = "gw_side", direction = "vertical"}
  local info = side.gw_info or side.add{type = "scroll-pane", name = "gw_info", direction = "vertical",
                                        horizontal_scroll_policy = "never"}
  left.clear()
  info.clear()
  local ev = v.last
  if not ev then
    left.add{type = "label", caption = {"gw.status-waiting"}}
    return
  end
  local width = INFO_WIDTH
  local function line(parent, caption, font, color)
    local l = parent.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = width
    if font then l.style.font = font end
    if color then l.style.font_color = color end
    return l
  end

  -- Fit the panel to the screen's height: the plot shrinks to leave room for the lines
  -- above and below it, and the text scrolls.
  local height = Plot.screen(player)[2] - CHROME
  local dials = 0
  for _ in pairs(Tuning.available(ev)) do dials = dials + 1 end
  info.style.maximal_height = height - (dials > 0 and 40 + 30 * dials or 0)
  info.style.width = INFO_WIDTH + 16

  local legend_lines = math.ceil(#N.TERMS / 3) + 3
  -- The text column, the spacing between the columns and the frame's padding share the width.
  local cam_w, cam_h, zoom = Plot.camera_size(height - (2 + legend_lines) * LINE_HEIGHT,
    Plot.screen(player)[1] - INFO_WIDTH - 16 - 12 - 60)
  width = cam_w
  line(left, {#ev.problems == 0 and "gw.status-locked" or "gw.status-unlocked"}, "default-bold")
  if ev.curve then
    local surface_index, position = Plot.camera_target(v.unit)
    local cam = left.add{type = "camera", surface_index = surface_index, position = position, zoom = zoom}
    cam.style.width = cam_w
    cam.style.height = cam_h
    local legend = left.add{type = "table", column_count = 3}
    width = math.floor(cam_w / 3)
    for _, k in ipairs(N.TERMS) do
      if not (ev.hidden and ev.hidden[k]) then line(legend, {"gw.term-" .. k}, nil, N.COLORS[k]) end
    end
    width = cam_w
    line(left, {"gw.term-total"}, nil, N.COLORS.total)
    if not (ev.hidden and ev.hidden.sql) then line(left, {"gw.term-sql"}, nil, N.COLORS.sql) end
    if ev.hidden then line(left, {"gw.hidden-terms"}) end
  end

  width = INFO_WIDTH
  local frame = info
  for _, pr in pairs(ev.problems) do
    line(frame, {"", "[color=1,0.4,0.3]- [/color]", pr})
  end
  if ev.notices and #ev.notices > 0 then
    line(frame, {"gw.notice-title"}, "default-bold", {1, 0.75, 0.3})
    for _, n in ipairs(ev.notices) do
      line(frame, {"", "[color=1,0.75,0.3]- [/color]", n})
    end
  end

  if ev.curve then
    if #ev.problems > 0 or (ev.notices and #ev.notices > 0) then frame.add{type = "line"} end
    line(frame, {"gw.range-line", fmt_range(ev.range)}, "default-bold")
    line(frame, {"gw.limit-line", {ev.hidden and ev.hidden[ev.limit] and "gw.term-hidden" or "gw.term-" .. ev.limit}, string.format("%.0f", ev.limit_freq)})
    if #ev.problems == 0 then
      if ev.rate > 0 then
        line(frame, {"gw.rate-line", string.format("%.1f", ev.rate * 60)})
      else
        line(frame, {"gw.basic-line", string.format("%.1f", (ev.basic_rate or 0) * (1 + (v.network and v.network.bonus or 0)) * 60),
                     tostring(Strain.DETECTION_RANGE)})
      end
    end
    local o = ev.curve.optics
    -- The light on the beam splitter, and what power recycling (1.16) makes of the laser's.
    line(frame, {"gw.light-line", string.format("%.3g", o.bs_power),
                 string.format("%.3g", ev.p.laser_watts * ev.config.laser_fraction), string.format("%.3g", ev.p.recycling)})
    line(frame, {"gw.optics-line", string.format("%.3g", o.arm_power), string.format("%.3g", o.gain),
                 ev.stages, ev.p.max_stages})
    if o.pi_unstable then line(frame, {"gw.pi-warning"}, nil, {1, 0.6, 0.3}) end
    -- Underground (scripts/detector/underground.lua) and cold (scripts/detector/cryogenics.lua).
    local site = ev.site
    if site and site.tiles > 0 then
      line(frame, {"gw.site-line", site.tiles, site.pumps, site.need,
                   {site.all and "gw.site-all" or (site.stations and "gw.site-stations" or "gw.site-part")}})
    end
    if site and site.kagra then line(frame, {"gw.kagra-line"}, "default-bold", {0.6, 0.85, 1}) end
    if ev.cryo then
      line(frame, {"gw.cryo-line", string.format("%.0f", ev.cryo.temperature), string.format("%.2g", ev.cryo.absorbed or 0)})
      if ev.cryo.capped then line(frame, {"gw.cryo-capped", string.format("%.0f", 100 * ev.cryo.capped)}) end
    end
    if ev.p.pulsar then
      local pct = v.crab_detected and 100 or math.min(100, 100 * v.cw_integration / CRAB_THRESHOLD)
      line(frame, {"gw.pulsar-line", string.format("%.0f", pct)})
    end
    add_pem(frame, line, v, ev)
  end
  add_network(frame, line, v)

  frame.add{type = "line"}
  local index = v.entity.force.index
  line(frame, {"gw.total-line", storage.detections_by_force[index] or 0,
               storage.coincidences_by_force and storage.coincidences_by_force[index] or 0, v.detections or 0})
  Tuning.sync(side, v, ev)
end

local function open_panel(player, entity)
  local rel = player.gui.relative
  if rel[PANEL] then rel[PANEL].destroy() end
  local frame = rel.add{
    type = "frame",
    name = PANEL,
    direction = "vertical",
    caption = {"gw.panel-title"},
    anchor = {
      gui = defines.relative_gui_type.container_gui,
      position = defines.relative_gui_position.right,
      name = entity.name,
    },
  }
  local v = storage.vertices[entity.unit_number]
  if v then
    if v.last and v.last.curve then Plot.draw(v.unit, v.last.curve, v.last.hidden, v.before) end
    build_panel(player, frame, v)
  end
end


-- Redraw the status panel of every player who has a vertex chamber open.
function M.refresh()
  local drawn = {}
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.relative[PANEL]
    local opened = player.opened
    if frame and opened and opened.object_name == "LuaEntity" and is_vertex(opened) then
      local v = storage.vertices[opened.unit_number]
      if v then
        if not drawn[v.unit] and v.last and v.last.curve then
          Plot.draw(v.unit, v.last.curve, v.last.hidden, v.before)
          drawn[v.unit] = true
        end
        build_panel(player, frame, v)
      end
    end
  end
end

function M.close(player)
  local frame = player.gui.relative[PANEL]
  if frame then frame.destroy() end
end

M.PANEL = PANEL
M.open = open_panel
M.pem_rows = pem_rows
M.network_rows = network_rows
M.pump_status = pump_status
M.fmt_p = fmt_p
return M
