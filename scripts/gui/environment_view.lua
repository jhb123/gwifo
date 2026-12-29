--[[
The Environment view of a vertex chamber's status pane, in the place of its graph: which kinds
of machine, train or blast shake the test masses, how much range each costs, and where the
loudest of each stands, with a button to look at it on the map. The numbers come from
scripts/detector/breakdown.lua.
]]

local Plot = require("scripts.plot")
local Breakdown = require("scripts.detector.breakdown")
local W = require("scripts.gui.widgets")

local M = {}

local MUTED, GOOD = {0.65, 0.65, 0.65}, {0.45, 1, 0.5}
-- The columns, with their widths in GUI pixels.
local COLUMNS = {"source", "share", "where", "gain", "map"}
local WIDTHS = {source = 168, share = 56, where = 204, gain = 76, map = 44}
-- A gain below this share of the range is not worth a number.
local SMALL = 0.001
-- How long the ring round a source on the map lasts, in ticks.
local RING_TICKS = 900

-- A contributor's label, "kind|name", as a localised name.
function M.source_name(label)
  local kind, name = label:match("^([^|]+)|(.*)$")
  if kind == "blast" then return {"gw.pem-" .. name} end
  if kind == "launch" then return {"gw.pem-launch"} end
  if name and prototypes.entity[name] then return prototypes.entity[name].localised_name end
  return label
end

function M.build(pane, width, height)
  local view = pane.add{type = "scroll-pane", name = "gw_environment", direction = "vertical"}
  view.style.width, view.style.height = width, height
  view.add{type = "label", name = "gw_summary", tooltip = {"gw.envv-summary-tip"}}
  view.add{type = "label", name = "gw_quiet", caption = {"gw.pem-quiet"}}.style.font_color = MUTED
  local t = view.add{type = "table", name = "gw_sources", column_count = #COLUMNS}
  t.style.horizontal_spacing = 6
end

local function cells(row, range)
  local name = {"", M.source_name(row.label)}
  if row.count > 1 then name[#name + 1] = " ×" .. row.count end
  return {
    source = name,
    share = row.share < 0.01 and "<1%" or string.format("%.0f%%", 100 * row.share),
    where = row.station and {"gw.envv-place", string.format("%.0f", row.distance), row.station} or "",
    gain = row.gain > SMALL * range and "+" .. Plot.fmt_range(row.gain) or "-",
  }
end

-- Bring the view up to date: in place, unless the kinds or their order have changed.
function M.sync(view, v)
  local b = Breakdown.get(v)
  local t = view.gw_sources
  view.gw_summary.visible, t.visible = b ~= nil and #b.rows > 0, b ~= nil and #b.rows > 0
  view.gw_quiet.visible = b ~= nil and #b.rows == 0
  if not b or #b.rows == 0 then return end
  view.gw_summary.caption = W.with_info({"gw.envv-summary", string.format("%.2g", b.v_rms * 1e6),
    Plot.fmt_range(b.range), Plot.fmt_range(b.quiet)})
  local labels = {}
  for _, row in ipairs(b.rows) do labels[#labels + 1] = row.label end
  local signature = table.concat(labels, ",")
  if t.tags.signature ~= signature then
    t.clear()
    t.tags = {signature = signature}
    for _, c in ipairs(COLUMNS) do
      local l = t.add{type = "label", style = "bold_label", caption = c ~= "map" and W.with_info({"gw.envv-" .. c}) or "",
                      tooltip = c ~= "map" and {"gw.envv-" .. c .. "-tip"} or nil}
      l.style.width = WIDTHS[c]
    end
    for _, row in ipairs(b.rows) do
      for _, c in ipairs(COLUMNS) do
        if c == "map" then
          local button = t.add{type = "button", name = "gw_map_" .. row.label, caption = {"gw.envv-map"},
                               tooltip = {"gw.envv-map-tip"}, tags = {gw_show = row.label}}
          W.small_button(button, WIDTHS.map)
        else
          local l = t.add{type = "label", name = c .. "_" .. row.label}
          l.style.width = WIDTHS[c]
          l.style.single_line = false
        end
      end
    end
  end
  for _, row in ipairs(b.rows) do
    for c, caption in pairs(cells(row, b.range)) do
      local l = t[c .. "_" .. row.label]
      l.caption = caption
      if c == "gain" then l.style.font_color = caption ~= "-" and GOOD or MUTED end
    end
    t["gw_map_" .. row.label].enabled = row.x ~= nil
  end
end

-- Show a player a place on the map, with a ring round it.
function M.look(player, surface, at)
  rendering.draw_circle{surface = surface, target = at, radius = 4, width = 6, color = {1, 0.75, 0.3},
                        players = {player}, time_to_live = RING_TICKS}
  player.set_controller{type = defines.controllers.remote, position = at, surface = surface}
end

-- Show a player the loudest source of a kind on the map.
function M.show(player, v, label)
  for _, row in ipairs(v.breakdown and v.breakdown.rows or {}) do
    if row.label == label and row.x then
      local at = {x = row.x, y = row.y}
      if row.target and row.target.valid then at = row.target.position end
      M.look(player, v.entity.surface, at)
      return true
    end
  end
  return false
end

return M
