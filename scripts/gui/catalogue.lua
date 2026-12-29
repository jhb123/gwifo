--[[
The catalogue tab of the detector network window (scripts/gui/network_panel.lua): the events that
the force has detected (scripts/catalogue.lua), the newest first, a page at a time, or only those
worth remembering. The rows are made once and change in place. A player who has turned back to
older events keeps their place as new ones come in.
]]

local Catalogue = require("scripts.catalogue")
local Observatory = require("scripts.gui.observatory")
local W = require("scripts.gui.widgets")

local M = {}

local PREFIX = "gw_cat_"
local ROWS = 14
local COLUMNS = {"name", "source", "snr", "masses", "heard", "ago", "note"}
local WIDTHS = {name = 100, source = 215, snr = 50, masses = 90, heard = 290, ago = 80, note = 190}
-- How many detectors a row names before it only counts the rest.
local NAMED = 2
local MUTED, GOLD = {0.65, 0.65, 0.65}, {1, 0.8, 0.35}

local function ui(player)
  storage.catalogue_ui = storage.catalogue_ui or {}
  local u = storage.catalogue_ui[player.index]
  if not u then
    u = {view = "recent", skip = 0, total = 0}
    storage.catalogue_ui[player.index] = u
  end
  return u
end

function M.build(player, content)
  local top = content.add{type = "flow", name = PREFIX .. "top", direction = "horizontal"}
  top.style.vertical_align = "center"
  for _, view in ipairs({"recent", "highlights"}) do
    local b = top.add{type = "button", name = PREFIX .. view, caption = {"gw.cat-" .. view}, tooltip = {"gw.cat-" .. view .. "-tip"},
                      tags = {gw_cat_view = view}}
    W.small_button(b, 80)
  end
  local summary = top.add{type = "label", name = PREFIX .. "summary"}
  summary.style.left_margin = 8
  local gap = top.add{type = "empty-widget"}
  gap.style.horizontally_stretchable = true
  top.add{type = "label", name = PREFIX .. "page"}
  W.small_button(top.add{type = "button", name = PREFIX .. "newer", caption = {"gw.cat-newer"}, tags = {gw_cat_turn = -1}}, 60)
  W.small_button(top.add{type = "button", name = PREFIX .. "older", caption = {"gw.cat-older"}, tags = {gw_cat_turn = 1}}, 60)

  content.add{type = "label", name = PREFIX .. "empty", caption = {"gw.cat-empty"}}.style.font_color = MUTED
  local t = content.add{type = "table", name = PREFIX .. "table", column_count = #COLUMNS}
  t.style.horizontal_spacing = 8
  for _, c in ipairs(COLUMNS) do
    local tip = (c == "name" or c == "snr" or c == "masses") and {"gw.cat-col-" .. c .. "-tip"} or nil
    local caption = {"gw.cat-col-" .. c}
    local l = t.add{type = "label", style = "bold_label", caption = tip and W.with_info(caption) or caption, tooltip = tip}
    l.style.width = WIDTHS[c]
  end
  for i = 1, ROWS do
    for _, c in ipairs(COLUMNS) do
      local l = t.add{type = "label", name = c .. "_" .. i}
      l.style.width = WIDTHS[c]
      if c == "ago" then l.style.font_color = MUTED elseif c == "note" then l.style.font_color = GOLD end
    end
  end
end

local function ago(tick)
  local s = math.floor((game.tick - tick) / 60)
  if s < 60 then return {"gw.cat-seconds-ago", s} end
  if s < 3600 then return {"gw.cat-minutes-ago", math.floor(s / 60)} end
  return {"gw.cat-hours-ago", string.format("%.1f", s / 3600)}
end

-- An SNR runs from 6 to tens of thousands: its tenths matter only while it is small.
local function fmt_snr(snr) return string.format(snr < 100 and "%.1f" or "%.0f", snr) end

-- Who heard an event, in short and in full.
local function heard_by(event)
  local brief, full = {}, {{"gw.cat-heard-tip"}}
  for i, h in ipairs(event.heard) do
    local one = string.format("%s (%s)", h.name, fmt_snr(h.snr))
    if i <= NAMED then brief[i] = one end
    -- Names are plain text, so one string holds any number of them.
    full[2] = (full[2] and full[2] .. "\n" or "") .. one
  end
  local text = table.concat(brief, ", ")
  if #event.heard > NAMED then return {"gw.cat-heard-more", text, #event.heard - NAMED}, W.lines(full) end
  return text, W.lines(full)
end

local function note(cat, event)
  local notes = {}
  if cat.first and cat.first.n == event.n then notes[#notes + 1] = {"gw.cat-first"} end
  local loudest = cat.loudest[event.source]
  if loudest and loudest.n == event.n then notes[#notes + 1] = {"gw.cat-loudest"} end
  if event.mass_gap then notes[#notes + 1] = {"gw.cat-gap-" .. event.mass_gap} end
  local out = {""}
  for i, text in ipairs(notes) do
    if i > 1 then out[#out + 1] = ", " end
    out[#out + 1] = text
  end
  return out, #notes > 0 and W.lines(notes) or ""
end

-- The events of the page a player is at, and how many there are in all.
local function page(cat, u)
  local out = {}
  if u.view == "highlights" then
    local all = Catalogue.highlights(cat)
    u.skip = math.max(0, math.min(u.skip, math.floor((#all - 1) / ROWS) * ROWS))
    for i = 1, ROWS do out[i] = all[u.skip + i] end
    return out, #all
  end
  -- Keep an older page where it is as events are added before it.
  if u.skip > 0 then u.skip = u.skip + cat.total - u.total end
  u.total = cat.total
  local kept = math.min(cat.total, Catalogue.RECENT)
  u.skip = math.max(0, math.min(u.skip, kept - ROWS))
  for i = 1, ROWS do out[i] = cat.recent[cat.total - u.skip - i + 1] end
  return out, kept
end

function M.refresh(player, content)
  local u, cat = ui(player), Catalogue.of(player.force)
  local top, t = content[PREFIX .. "top"], content[PREFIX .. "table"]
  for _, view in ipairs({"recent", "highlights"}) do top[PREFIX .. view].toggled = u.view == view end
  local any = cat ~= nil and cat.total > 0
  content[PREFIX .. "empty"].visible, t.visible = not any, any
  top[PREFIX .. "summary"].visible, top[PREFIX .. "page"].visible = any, any
  if not any then
    top[PREFIX .. "newer"].enabled, top[PREFIX .. "older"].enabled = false, false
    return
  end
  local events, all = page(cat, u)
  local counts = cat.counts
  top[PREFIX .. "summary"].caption = {"gw.cat-summary", cat.total, counts.bbh or 0, counts.bns or 0, counts.nsbh or 0, counts.burst or 0}
  top[PREFIX .. "page"].caption = {"gw.cat-page", u.skip + 1, u.skip + #events, all}
  top[PREFIX .. "newer"].enabled = u.skip > 0
  top[PREFIX .. "older"].enabled = u.skip + #events < all
  for i = 1, ROWS do
    local event = events[i]
    local cells, tips = {}, {}
    if event then
      local m = event.masses
      cells.name, cells.source, cells.snr = event.name, {"gw.source-" .. event.source}, fmt_snr(event.snr)
      cells.masses = m and string.format("%.1f + %.1f", m[1], m[2]) or "-"
      cells.heard, tips.heard = heard_by(event)
      cells.ago = ago(event.tick)
      cells.note, tips.note = note(cat, event)
      t["source_" .. i].style.font_color = Observatory.SOURCE_COLOURS[event.source]
    end
    for _, c in ipairs(COLUMNS) do
      local l = t[c .. "_" .. i]
      l.caption, l.tooltip = cells[c] or "", tips[c] or ""
    end
  end
end

-- A click on one of the tab's buttons. Returns true if it was one.
function M.on_click(event)
  local tags = event.element.tags
  if not (tags.gw_cat_view or tags.gw_cat_turn) then return false end
  local u = ui(game.get_player(event.player_index))
  if tags.gw_cat_view then
    u.view, u.skip = tags.gw_cat_view, 0
  else
    u.skip = math.max(0, u.skip + tags.gw_cat_turn * ROWS)
  end
  return true
end

return M
