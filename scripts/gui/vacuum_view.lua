--[[
The Vacuum view of a vertex chamber's status pane, in the place of its graph: the pressure in each
arm and the worst chamber, the gas there is most of, and whether and when it will be low enough
for the detector to lock. The numbers come from scripts/detector/vacuum_outlook.lua. The vacuum
panel of a tube or a pump (scripts/gui/vacuum_panel.lua) shows one arm in full.
]]

local Vac = require("scripts.vacuum")
local Outlook = require("scripts.detector.vacuum_outlook")
local W = require("scripts.gui.widgets")

local M = {}

local GOOD, WARN, BAD, MUTED = {0.45, 1, 0.5}, {1, 0.75, 0.3}, {1, 0.45, 0.35}, {0.65, 0.65, 0.65}
local COLUMNS = {"name", "pressure", "gas", "outlook", "map"}
local WIDTHS = {name = 112, pressure = 92, gas = 80, outlook = 210, map = 44}
local STATUSES = {"pumping", "waiting", "regenerating", "no-power"}
-- Two arms at most are sealed, and the chambers make a third row.
local ROWS = 3

function M.build(pane, width, height)
  local view = pane.add{type = "scroll-pane", name = "gw_vacuum", direction = "vertical"}
  view.style.width, view.style.height = width, height
  view.add{type = "label", name = "gw_vac_limit", caption = W.with_info({"gw.vacv-limit", string.format("%.0e", Vac.LOCK_COLUMN)}),
           tooltip = {"gw.vacv-limit-tip"}}
  view.add{type = "label", name = "gw_vac_none", caption = {"gw.vacv-none"}}.style.font_color = MUTED
  local t = view.add{type = "table", name = "gw_vac_rows", column_count = #COLUMNS}
  t.style.horizontal_spacing = 6
  for _, c in ipairs(COLUMNS) do
    local tip = (c == "gas" or c == "outlook") and {"gw.vacv-col-" .. c .. "-tip"} or nil
    local caption = c ~= "map" and {"gw.vacv-col-" .. c} or ""
    local l = t.add{type = "label", style = "bold_label", caption = tip and W.with_info(caption) or caption, tooltip = tip}
    l.style.width = WIDTHS[c]
  end
  for i = 1, ROWS do
    for _, c in ipairs(COLUMNS) do
      if c == "map" then
        W.small_button(t.add{type = "button", name = "map_" .. i, caption = {"gw.envv-map"}, tooltip = {"gw.vacv-map-tip"}}, WIDTHS.map)
      else
        local l = t.add{type = "label", name = c .. "_" .. i}
        l.style.width = WIDTHS[c]
        l.style.single_line = false
      end
    end
  end
  local row = view.add{type = "flow", name = "gw_vac_pumps", direction = "horizontal"}
  row.style.vertical_align, row.style.top_margin = "center", 8
  row.add{type = "label", name = "count"}
  W.small_button(row.add{type = "button", name = "gw_vac_idle", caption = {"gw.envv-map"}, tooltip = {"gw.vacv-idle-tip"}}, WIDTHS.map)
end

local function duration(seconds)
  if seconds < 90 then return {"gw.vacv-seconds", string.format("%.0f", seconds)} end
  if seconds < 5400 then return {"gw.vacv-minutes", string.format("%.0f", seconds / 60)} end
  return {"gw.vacv-hours", string.format("%.1f", seconds / 3600)}
end

-- An outlook in words, and its colour.
function M.words(o)
  if o.state == "holds" then
    -- A margin past a hundred is as good as any.
    return {"gw.vacv-holds", o.margin >= 100 and ">100" or string.format("%.1f", o.margin)}, GOOD
  elseif o.state == "rises" then return {"gw.vacv-rises", duration(o.seconds)}, WARN
  elseif o.state == "ready" then return {"gw.vacv-ready", duration(o.seconds)}, WARN
  elseif o.state == "never" then return {"gw.vacv-never", string.format("%.1e", o.pressure), duration(o.seconds)}, BAD
  end
  return {"gw.vacv-unknown"}, MUTED
end

-- What is left of a vacuum problem, "gw.problem-vacuum" or "gw.problem-chamber-vacuum", in words, or
-- nil.
function M.of_problem(v, message)
  local chamber = message[1]:find("^gw%.problem%-chamber%-vacuum") ~= nil
  if not chamber and not message[1]:find("^gw%.problem%-vacuum") then return nil end
  local summary = Outlook.summary(v)
  for _, row in ipairs(summary and summary.rows or {}) do
    if chamber and row.key == "chambers" or not chamber and row.dir == message[2] then
      if row.outlook.state == "ready" or row.outlook.state == "never" then return (M.words(row.outlook)) end
    end
  end
end

function M.sync(view, v)
  local s = Outlook.summary(v)
  local t, pumps = view.gw_vac_rows, view.gw_vac_pumps
  view.gw_vac_none.visible = s == nil
  view.gw_vac_limit.visible, t.visible, pumps.visible = s ~= nil, s ~= nil, s ~= nil
  if not s then return end
  for i = 1, ROWS do
    local row = s.rows[i]
    for _, c in ipairs(COLUMNS) do t[c .. "_" .. i].visible = row ~= nil end
    if row then
      local words, colour = M.words(row.outlook)
      local trouble = row.outlook.state == "never" or row.outlook.state == "rises"
      t["name_" .. i].caption = row.name
      t["pressure_" .. i].caption = {"gw.vacv-torr", string.format("%.1e", row.total)}
      t["gas_" .. i].caption = {"gw.gas-" .. row.gas}
      t["outlook_" .. i].caption = trouble and W.with_info(words) or words
      t["outlook_" .. i].tooltip = trouble and {"gw.vacv-fix-" .. row.gas} or ""
      t["outlook_" .. i].style.font_color = colour
      t["map_" .. i].tags = {gw_look = row.at}
    end
  end
  local out = {""}
  for _, status in ipairs(STATUSES) do
    if s.pumps[status] then
      if #out > 1 then out[#out + 1] = ", " end
      out[#out + 1] = {"gw.vacv-pumps-" .. status, s.pumps[status]}
    end
  end
  pumps.count.caption = #out > 1 and {"gw.vacv-pumps", out} or {"gw.vacv-no-pumps"}
  pumps.gw_vac_idle.visible = s.idle ~= nil
  pumps.gw_vac_idle.tags = {gw_look = s.idle}
end

return M
