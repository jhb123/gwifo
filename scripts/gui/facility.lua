--[[
The window of a vertex chamber or an end station, which takes the place of the container's own,
and of a laser, for the parts in its bay (scripts/detector/laser_bay.lua).
Beside the player's inventory it has a configuration pane, with a slot for each component the
building takes, laid out as they stand in the real one (scripts/gui/slots.lua), and for a vertex
chamber the detector's name, its tuning dials and a status pane (scripts/gui/status_panel.lua).

The slots are buttons that move items between the player's hand or inventory and the chamber:
  click with an item in hand        fit it, taking out what it replaces
  click an empty slot, empty hand   fit one from the inventory
  click a filled slot               take it in hand; with SHIFT, into the inventory
SHIFT + click on a stack in the inventory fits it wherever it goes, and CTRL + click fits
everything the chamber still has room for.
]]

local Plot = require("scripts.plot")
local Detectors = require("shared.detectors")
local Gallery = require("scripts.gallery")
local Slots = require("scripts.gui.slots")
local Status = require("scripts.gui.status_panel")
local Tuning = require("scripts.gui.tuning")
local Cryo = require("scripts.detector.cryogenics")
local LaserBay = require("scripts.detector.laser_bay")
local S = require("scripts.detector.state")
local W = require("scripts.gui.widgets")
local EnvironmentView = require("scripts.gui.environment_view")

local M = {}

local WINDOW = "gw_facility"
M.WINDOW = WINDOW
M.CLOSE = WINDOW .. "_close"
M.loss_key = Status.loss_key

-- The widths of the inventory and configuration panes and of what surrounds the panes, in GUI
-- pixels.
local INVENTORY_WIDTH, CONFIG_WIDTH, SURROUND = 424, 396, 90
-- A vertex chamber's configuration pane with its padding, the padding of a pane or the window,
-- the gap between panes, and that between the window and the legend, in GUI pixels.
local CONFIG_PANE, PADDING, GAP, LEGEND_GAP = 440, 24, 12, 8
-- The height a vertex chamber's window is placed for, less its graph's: its longest contents.
local OTHER_HEIGHT = 405
local EMPTY_OPACITY = 0.35

local STYLES = {missing = "slot_sized_button_red", wanted = "yellow_slot_button", fitted = "slot_sized_button_green",
                optional = "slot_button"}

function M.is_target(entity)
  return entity and entity.valid and Detectors.is_station(entity.name) and not Gallery.is_gallery(entity)
end

-- A player's window: {entity, unit, controller, mode, view, cells, strip_minute, width, height, placed, legend,
-- legend_placed, legend_moved}. entity is nil while it is closed. Whether the legend is open is
-- kept, and where the player moved it. width and height are a vertex chamber's window's, in GUI
-- pixels, and placed where the mod put it.
local function ui(player)
  storage.facility_ui = storage.facility_ui or {}
  storage.facility_ui[player.index] = storage.facility_ui[player.index] or {}
  return storage.facility_ui[player.index]
end

-- Whether a player may change what the chamber holds: not from the map, or out of reach.
local function can_edit(player, entity)
  return (player.controller_type == defines.controllers.character or player.controller_type == defines.controllers.god
    or player.controller_type == defines.controllers.editor) and player.can_reach_entity(entity)
end

------------------------------------------------------------------------------
-- The layout
------------------------------------------------------------------------------

--[[
Each layout is a grid of cells, with the widths of its columns and the heights of its rows:
  {slot = group key, n = which of its slots}
  {beam = "gw-gui-beam"}   a line across the cell, or down it with down = true; with tee = "up"
                           or "down", across it with a branch that way
  {text = locale key}      a caption, with tip = locale key
  {item = name, tip = locale key}   a picture of something that stands outside the chamber
]]
local BEAM, DOWN = {beam = "gw-gui-beam"}, {beam = "gw-gui-beam", down = true}
local SQUEEZED = {beam = "gw-gui-squeezed-beam"}
local WIRE = {beam = "gw-gui-wire", down = true}
local function slot(key, n) return {slot = key, n = n or 1} end
local function text(key, tip) return {text = key, tip = tip} end
-- A caption beside the slot to its left, rather than under one.
local function beside(key) return {text = key, beside = true} end

-- Seen from above, as in Weiss (1972), Fig. 1, and LIGO's corner station: the light comes from
-- the laser on the left, through the input mode cleaner and the power-recycling mirror to the
-- beam splitter, and out to the arms through the input test masses. The dark port is below,
-- with the signal-recycling mirror, the output mode cleaner and the photodetector. The squeezed
-- light from the filter cavity goes in there too.
local function vertex_layout(laser)
  return {
    columns = {46, 14, 40, 14, 40, 14, 40, 46, 40, 14, 46},
    rows = {
      {h = 18, [7] = text("arm-y")},
      {h = 12, [7] = DOWN},
      {h = 40, [7] = slot("input-test-mass", 2), [8] = beside("itm-y")},
      {h = 14, [7] = DOWN},
      {h = 40, {item = laser, tip = "laser-tip"}, BEAM, slot("mode-cleaner"), BEAM, slot("power-recycling-mirror"), BEAM,
               slot("beam-splitter"), BEAM, slot("input-test-mass", 1), BEAM, text("arm-x")},
      {h = 18, text("laser", "laser-tip"), [3] = text("imc"), [5] = text("prm"), [7] = DOWN, [8] = beside("bs"), [9] = text("itm-x")},
      {h = 40, [7] = slot("signal-recycling-mirror"), [8] = beside("srm")},
      {h = 14, [7] = DOWN},
      {h = 40, [5] = slot("filter-cavity"), [6] = SQUEEZED, [7] = slot("output-mode-cleaner"), [8] = beside("omc")},
      {h = 18, [5] = text("fc"), [7] = DOWN},
      {h = 40, [7] = slot("photodetector"), [8] = beside("pd")},
    },
  }
end

-- Seen from the side: the test mass hangs from its isolation, with the beam from the vertex
-- coming in on the left. A cryogenic station's coolers stand beside it, and its cryostat
-- encloses it.
local function end_layout(groups)
  local by_key = {}
  for _, g in ipairs(groups) do by_key[g.key] = g end
  local rows = {}
  if by_key["type-a-tower"] then
    rows[#rows + 1] = {h = 40, [3] = slot("type-a-tower"), [4] = beside("tower")}
    rows[#rows + 1] = {h = 8, [3] = WIRE}
  end
  for n = 1, by_key.isolation.count do
    rows[#rows + 1] = {h = 40, [3] = slot("isolation", n), [4] = n == 1 and beside("isolation") or nil}
    rows[#rows + 1] = {h = 8, [3] = WIRE}
  end
  rows[#rows + 1] = {h = 40, text("arm"), BEAM, slot("test-mass"), beside("test-mass")}
  if by_key.cryocooler then
    rows[#rows][5] = slot("cryocooler", 1)
    rows[#rows][6] = slot("cryocooler", 2)
    rows[#rows + 1] = {h = 18, [5] = text("coolers")}
    rows[#rows + 1] = {h = 40, [3] = slot("cryostat"), [4] = beside("cryostat")}
  end
  return {columns = {70, 40, 40, 100, 44, 44}, rows = rows}
end

-- The laser's table from above, with its light going out to the chamber on the right. Light split
-- from the main beam pumps the squeezer, whose own goes to the dark port. Past the Pockels cell
-- some of the light goes to the reference cavity, and the servo holds the laser to it, as in the
-- frequency stabilisation of Drever and Hall (1983).
local function laser_layout(laser)
  local across = {beam = "gw-gui-wire"}
  return {
    columns = {40, 20, 40, 20, 40, 20, 40, 20, 76},
    rows = {
      {h = 18, [3] = text("sqz")},
      {h = 40, [3] = slot("squeezer"), [4] = SQUEEZED, [5] = SQUEEZED, [6] = SQUEEZED, [7] = SQUEEZED, [8] = SQUEEZED,
               [9] = text("dark-port")},
      {h = 18, text("laser"), [3] = DOWN, [5] = text("eom")},
      {h = 40, {item = laser, tip = "laser-self-tip"}, BEAM, {beam = "gw-gui-beam", tee = "up"}, BEAM, slot("pockels-cell"),
               BEAM, {beam = "gw-gui-beam", tee = "down"}, BEAM, text("arm")},
      {h = 18, WIRE, [7] = DOWN},
      {h = 40, slot("laser-servo"), across, across, across, across, across, slot("frequency-reference")},
      {h = 18, text("servo"), [7] = text("refcav")},
    },
  }
end

-- The parts of a vertex chamber that are not in the light's path, in rows under the plan.
local function under_rows(groups)
  local out = {}
  for _, row in ipairs({{"isolation", "type-a-tower"}, {"cryostat", "cryocooler"}}) do
    local cells = {}
    for _, key in ipairs(row) do
      for _, g in ipairs(groups) do
        if g.key == key then for n = 1, g.count do cells[#cells + 1] = slot(key, n) end end
      end
    end
    if #cells > 0 then out[#out + 1] = {caption = row[1] == "isolation" and "isolation" or "cooling", cells = cells} end
  end
  return out
end

local function add_slot(parent, cell)
  return parent.add{type = "sprite-button", name = "gw_slot_" .. cell.slot .. "_" .. cell.n,
                    tags = {gw_slot = cell.slot, n = cell.n}, style = "slot_button"}
end

local function add_cell(parent, cell, w, h)
  if cell and cell.slot then return add_slot(parent, cell) end
  local e
  if not cell then
    e = parent.add{type = "empty-widget"}
  elseif cell.tee then
    local function line(lw, lh, blank)
      local l = parent.add(blank and {type = "empty-widget"} or {type = "sprite", sprite = cell.beam, style = "gw_stretched_image"})
      l.style.width, l.style.height = lw, lh
    end
    line(4, (h - 4) / 2, cell.tee ~= "up")
    line(w, 4)
    line(4, (h - 4) / 2, cell.tee ~= "down")
    return
  elseif cell.beam then
    e = parent.add{type = "sprite", sprite = cell.beam, style = "gw_stretched_image"}
    if cell.down then w = 4 else h = 4 end
  elseif cell.item then
    e = parent.add{type = "sprite", sprite = "item/" .. cell.item, resize_to_sprite = false, tooltip = {"gw.plan-" .. cell.tip}}
    w = h
  else
    e = parent.add{type = "label", caption = {"gw.plan-" .. cell.text}, tooltip = cell.tip and {"gw.plan-" .. cell.tip} or nil}
    e.style.font = "default-small-semibold"
    e.style.font_color = {0.75, 0.75, 0.75}
    e.style.vertical_align = "center"
    return e
  end
  e.style.width, e.style.height = w, h
  return e
end

local function build_plan(parent, layout)
  local columns = layout.columns
  local t = parent.add{type = "table", column_count = #columns}
  t.style.horizontal_spacing, t.style.vertical_spacing = 0, 0
  for _, row in ipairs(layout.rows) do
    for c, w in ipairs(columns) do
      -- A cell of a fixed size, so that the plan keeps its shape whatever is in it.
      local box = t.add{type = "flow", direction = "vertical"}
      box.style.width, box.style.height = w, row.h
      box.style.horizontal_align = row[c] and row[c].beside and "left" or "center"
      box.style.vertical_align = "center"
      if row[c] and row[c].beside then box.style.left_padding = 6 end
      box.style.vertical_spacing = 0
      if row[c] then add_cell(box, row[c], w, row.h) end
    end
  end
end

------------------------------------------------------------------------------
-- The slots
------------------------------------------------------------------------------

local function each_slot(element, f)
  if element.tags.gw_slot then f(element) return end
  for _, child in pairs(element.children) do each_slot(child, f) end
end

local function group_named(groups, key)
  for _, g in ipairs(groups) do if g.key == key then return g end end
end

local function item_line(unit)
  local line = {"", string.format("[item=%s,quality=%s] ", unit.name, unit.quality), prototypes.item[unit.name].localised_name}
  if unit.quality ~= "normal" then
    line[#line + 1] = " ("
    line[#line + 1] = prototypes.quality[unit.quality].localised_name
    line[#line + 1] = ")"
  end
  return line
end

-- What a slot takes, whether it must be filled, why, and what could go in it.
local function slot_tooltip(g, n, unit, state, notice, ctx)
  local required = n <= g.required
  local lines = {
    {"", "[font=default-bold]", {"gw.slot-" .. g.key}, "[/font] - ",
     required and W.coloured({1, 0.6, 0.45}, {"gw.slot-required"}) or {"gw.slot-optional"}},
    {"gw.slot-" .. g.key .. "-why"},
  }
  if #g.items > 1 then
    local accepts = {"", {"gw.slot-accepts"}}
    for _, name in ipairs(g.items) do
      if name ~= g.bad then
        accepts[#accepts + 1] = " [item=" .. name .. "] "
        accepts[#accepts + 1] = prototypes.item[name].localised_name
      end
    end
    lines[#lines + 1] = accepts
  end
  if unit then lines[#lines + 1] = {"gw.slot-holds", item_line(unit)} end
  if unit and unit.name == g.bad then
    lines[#lines + 1] = W.coloured({1, 0.45, 0.35}, {"gw.slot-damaged"})
  elseif g.stages and n > ctx.usable_stages then
    lines[#lines + 1] = W.coloured({0.65, 0.65, 0.65}, {"gw.slot-stage-later"})
  elseif state == "wanted" then
    lines[#lines + 1] = W.coloured({1, 0.75, 0.3}, notice or {"gw.slot-wanted"})
  end
  lines[#lines + 1] = W.coloured({0.6, 0.8, 1}, {unit and "gw.slot-click-filled" or "gw.slot-click-empty"})
  return W.lines(lines)
end

local function sync_slots(pane, entity)
  local groups, ctx = Slots.groups(entity), Slots.context(entity)
  local units = {}
  for _, g in ipairs(groups) do units[g.key] = Slots.units(entity, g) end
  each_slot(pane.gw_plan, function(button)
    local g, n = group_named(groups, button.tags.gw_slot), button.tags.n
    local unit = units[g.key][n]
    local state, notice = Slots.state(g, n, unit, ctx)
    if button.style.name ~= STYLES[state] then button.style = STYLES[state] end
    -- An empty slot shows a faint picture of the plainest part that goes in it.
    local plain = g.items[#g.items] ~= g.bad and g.items[#g.items] or g.items[1]
    button.sprite = "item/" .. (unit and unit.name or plain)
    button.opacity = unit and 1 or EMPTY_OPACITY
    button.quality = unit and unit.quality ~= "normal" and unit.quality or nil
    button.tooltip = slot_tooltip(g, n, unit, state, notice, ctx)
  end)
  -- Whatever else the chamber holds, to take out.
  local others = Slots.others(entity, groups)
  pane.gw_others.visible = #others > 0
  local list = pane.gw_others.gw_list
  for i, o in ipairs(others) do
    local b = list.children[i] or list.add{type = "sprite-button", style = "slot_button"}
    b.sprite, b.number = "item/" .. o.name, o.count
    b.tooltip = {"", item_line(o), "\n", {"gw.slot-click-other"}}
    b.tags = {gw_other = o.name, quality = o.quality}
  end
  for i = #list.children, #others + 1, -1 do list.children[i].destroy() end
end

------------------------------------------------------------------------------
-- Moving items
------------------------------------------------------------------------------

local function say(player, message) player.create_local_flying_text{text = message, create_at_cursor = true} end

-- Hand an item to the player: into the inventory, or onto the ground if that is full.
local function give(player, item)
  local got = player.insert(item)
  if got < item.count then
    player.surface.spill_item_stack{position = player.position, enable_looted = true, force = player.force,
      stack = {name = item.name, quality = item.quality, count = item.count - got}}
  end
end

local function stack_of(unit, count) return {name = unit.name, quality = unit.quality, count = count or 1} end

--[[
Fit one item from a stack into a group's nth slot, or into any with room if n is nil. Returns
whether it went in, and the unit it replaced, which the caller hands to the player.
]]
local function fit(entity, g, stack, n)
  local units = Slots.units(entity, g)
  local new = {name = stack.name, quality = stack.quality.name, count = 1}
  local old = n and units[n]
  if old and old.name == new.name and old.quality == new.quality then return false end
  if not old and #units >= g.count then return false end
  local inv = Slots.inventory(entity)
  if old then inv.remove(stack_of(old)) end
  if inv.insert(new) < 1 then
    if old then inv.insert(stack_of(old)) end
    return false
  end
  if stack.count > 1 then stack.count = stack.count - 1 else stack.clear() end
  return true, old
end

-- Fit as much of an inventory stack as there are empty slots for. Returns how many went in.
local function fit_stack(entity, groups, stack)
  local g = stack.valid_for_read and Slots.group_for(groups, stack.name)
  local n = 0
  while g and stack.name ~= g.bad and fit(entity, g, stack) do
    n = n + 1
    if not stack.valid_for_read then break end
  end
  return n, g
end

-- The best stack in a player's inventory for a group, or nil.
local function carried(player, g)
  local inv = player.get_main_inventory()
  if not inv then return nil end
  for _, name in ipairs(g.items) do
    if name ~= g.bad then
      local best
      for i = 1, #inv do
        local stack = inv[i]
        if stack.valid_for_read and stack.name == name and (not best or stack.quality.level > best.quality.level) then best = stack end
      end
      if best then return best end
    end
  end
end

function M.click_slot(player, key, n, shift)
  local entity = ui(player).entity
  if not (entity and entity.valid) then return end
  if not can_edit(player, entity) then return say(player, {"gw.slot-out-of-reach"}) end
  local g = group_named(Slots.groups(entity), key)
  local unit = Slots.units(entity, g)[n]
  local hand = player.cursor_stack
  if not hand then return end
  if hand.valid_for_read then
    if not Slots.index_of(g.items, hand.name) then
      return say(player, {"gw.slot-refused", hand.prototype.localised_name, {"gw.slot-" .. key}})
    end
    local fitted, old = fit(entity, g, hand, n)
    if old then
      if hand.valid_for_read then give(player, stack_of(old)) else hand.set_stack(stack_of(old)) end
    elseif not fitted and not unit then
      say(player, {"gw.slot-no-room"})
    end
  elseif unit then
    if Slots.inventory(entity).remove(stack_of(unit)) == 1 then
      if shift then give(player, stack_of(unit)) else hand.set_stack(stack_of(unit)) end
    end
  else
    local stack = carried(player, g)
    if not stack then return say(player, {"gw.slot-none-carried", {"gw.slot-" .. key}}) end
    if not fit(entity, g, stack, n) then say(player, {"gw.slot-no-room"}) end
  end
  M.changed(player)
end

-- Take everything of a kind that no slot shows.
function M.take_other(player, name, quality)
  local entity = ui(player).entity
  if not (entity and entity.valid) then return end
  if not can_edit(player, entity) then return say(player, {"gw.slot-out-of-reach"}) end
  for _, o in ipairs(Slots.others(entity, Slots.groups(entity))) do
    if o.name == name and o.quality == quality then
      local n = Slots.inventory(entity).remove(stack_of(o, o.count))
      if n > 0 then give(player, stack_of(o, n)) end
    end
  end
  M.changed(player)
end

-- SHIFT + click (all = false) on a slot of the player's inventory, or CTRL + click.
function M.transfer(player, index, all)
  local entity, inv = ui(player).entity, player.get_main_inventory()
  if not (entity and entity.valid and inv) then return end
  if not can_edit(player, entity) then return say(player, {"gw.slot-out-of-reach"}) end
  local groups, moved = Slots.groups(entity), 0
  if all then
    for i = 1, #inv do moved = moved + (fit_stack(entity, groups, inv[i])) end
  elseif index >= 1 and index <= #inv and inv[index].valid_for_read then
    local name = inv[index].prototype.localised_name
    local g
    moved, g = fit_stack(entity, groups, inv[index])
    if moved == 0 then say(player, {g and "gw.slot-full" or "gw.slot-not-here", name}) end
  end
  if moved > 0 then M.changed(player) end
end

------------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------------

local function window(player) return player.gui.screen[WINDOW] end

local function add_pane(row, name, caption)
  local pane = row.add{type = "frame", name = name, direction = "vertical", style = "inside_shallow_frame_with_padding"}
  pane.style.vertically_stretchable = true
  pane.add{type = "label", caption = caption, style = "caption_label"}
  return pane
end

local function legend_key(parent, state, caption, tip)
  local b = parent.add{type = "sprite-button", style = STYLES[state], tooltip = {"gw." .. tip}, ignored_by_interaction = false}
  b.style.size = 16
  local l = parent.add{type = "label", caption = {"gw." .. caption}, tooltip = {"gw." .. tip}}
  l.style.font = "default-small"
  l.style.right_margin = 6
end

-- Whose building an end station or a laser is.
local function owner(entity)
  local v, arm = Slots.detector_of(entity)
  if LaserBay.is_laser(entity) then return v and {"gw.laser-of", v.name or "?"} or {"gw.laser-of-none"} end
  return v and {"gw.end-of", v.name or "?", arm} or {"gw.end-of-none"}
end

local function build_configuration(pane, entity, is_vertex)
  if is_vertex then
    local v = Slots.detector_of(entity)
    pane.style.width = CONFIG_PANE   -- so that the window's width is known (arrange)
    local flow = pane.add{type = "flow", direction = "horizontal"}
    flow.style.vertical_align = "center"
    flow.add{type = "label", caption = {"gw.detector-name"}, style = "bold_label", tooltip = {"gw.detector-name-tooltip"}}
    local field = flow.add{type = "textfield", name = "gw_detector_name", text = v and v.name or "",
                           tags = {unit = entity.unit_number, rename = true}, lose_focus_on_confirm = true}
    field.style.width = 260
    field.tooltip = {"gw.detector-name-tooltip"}
  else
    pane.add{type = "label", name = "gw_owner", caption = owner(entity)}
  end
  local groups = Slots.groups(entity)
  local plan = pane.add{type = "flow", name = "gw_plan", direction = "vertical"}
  plan.style.vertical_spacing = 8
  if is_vertex then
    build_plan(plan, vertex_layout(Detectors.classes[Detectors.by_vertex[entity.name]].laser))
    for _, r in ipairs(under_rows(groups)) do
      local flow = plan.add{type = "flow", direction = "horizontal"}
      flow.style.vertical_align = "center"
      local l = flow.add{type = "label", caption = {"gw.plan-" .. r.caption}}
      l.style.font = "default-small-semibold"
      l.style.width = 70
      for _, cell in ipairs(r.cells) do add_slot(flow, cell) end
    end
  elseif LaserBay.is_laser(entity) then
    build_plan(plan, laser_layout(entity.name))
  else
    build_plan(plan, end_layout(groups))
  end
  local others = pane.add{type = "flow", name = "gw_others", direction = "horizontal"}
  others.style.vertical_align = "center"
  others.add{type = "label", caption = W.with_info({"gw.slot-others"}), tooltip = {"gw.slot-others-tip"}}
  local list = others.add{type = "table", name = "gw_list", column_count = 6}
  list.style.horizontal_spacing, list.style.vertical_spacing = 0, 0
  local key = pane.add{type = "flow", direction = "horizontal"}
  key.style.vertical_align = "center"
  legend_key(key, "missing", "slot-key-missing", "slot-key-missing-tip")
  legend_key(key, "fitted", "slot-key-fitted", "slot-key-fitted-tip")
  legend_key(key, "wanted", "slot-key-wanted", "slot-key-wanted-tip")
  legend_key(key, "optional", "slot-key-optional", "slot-key-optional-tip")
end

local function sync_configuration(pane, entity, is_vertex)
  sync_slots(pane, entity)
  if is_vertex then
    local v = Slots.detector_of(entity)
    if v and v.last then Tuning.sync(pane, v, v.last) end
  else
    pane.gw_owner.caption = owner(entity)
  end
end

--[[
Place a vertex chamber's window: in the middle of the screen, or further left if the legend
beside it needs the room. The game does not tell a script where a window it has centred is, so
the window is placed by its known width. One that the player has dragged stays put.
]]
local function arrange(player, u, frame)
  if not u.width then return end
  local at, placed = frame.location, u.placed
  if placed and (at.x ~= placed.x or at.y ~= placed.y) then return end
  local screen, scale = player.display_resolution, player.display_scale
  local width = u.width * scale
  local legend = Status.legend_shown(u) and not u.legend_moved and (LEGEND_GAP + Status.LEGEND_SPACE) * scale or 0
  local x = math.min((screen.width - width) / 2, screen.width - width - legend)
  local y = (screen.height - u.height * scale) / 2
  u.placed = {x = math.max(0, math.floor(x)), y = math.max(0, math.floor(y))}
  frame.location = u.placed
end

-- Where the legend goes: against the window's right side, or as near as the screen allows.
local function legend_place(player, u, frame)
  local scale = player.display_scale
  local x = math.min(frame.location.x + (u.width + LEGEND_GAP) * scale,
                     player.display_resolution.width - Status.LEGEND_SPACE * scale)
  return {x = math.floor(x), y = frame.location.y}
end

local function sync(player, u, frame)
  local _, is_vertex = Slots.class_of(u.entity)
  sync_configuration(frame.gw_row.gw_config, u.entity, is_vertex)
  local v = is_vertex and storage.vertices[u.entity.unit_number]
  if v then
    Status.sync(frame.gw_row.gw_status, v, u)
    Status.sync_legend(player, v, u, legend_place(player, u, frame))
  end
end

-- What the player has just changed shows at once, without waiting for the next update.
function M.changed(player)
  local u, frame = ui(player), window(player)
  if frame and u.entity and u.entity.valid then sync(player, u, frame) end
end

function M.open(player, entity)
  M.close(player)
  local class, is_vertex = Slots.class_of(entity)
  if not (class or LaserBay.is_laser(entity)) then return end
  if is_vertex then S.register_vertex(entity) end
  local u = ui(player)
  u.entity, u.unit, u.controller, u.mode = entity, entity.unit_number, player.controller_type, "live"
  u.view = "noise"
  u.width, u.height, u.placed = nil, nil, nil

  local frame = player.gui.screen.add{type = "frame", name = WINDOW, direction = "vertical"}
  W.title_bar(frame, entity.localised_name, M.CLOSE)
  local row = frame.add{type = "flow", name = "gw_row", direction = "horizontal"}
  row.style.horizontal_spacing = 12
  local screen = Plot.screen(player)
  local inv = can_edit(player, entity) and player.get_main_inventory()
  if inv then
    local pane = add_pane(row, "gw_inventory", {"gw.your-inventory"})
    local scroll = pane.add{type = "scroll-pane", direction = "vertical", horizontal_scroll_policy = "never"}
    -- The grid has no size until it is drawn, which is after the game centres the window, so
    -- its size is given here: 10 slots of 40 pixels to a row.
    local most = math.min(480, screen[2] - 160)
    pane.style.width = INVENTORY_WIDTH
    scroll.style.maximal_height = most
    scroll.style.minimal_height = math.min(math.ceil(#inv / 10) * 40, most)
    scroll.add{type = "inventory", name = "gw_items", slots_per_row = 10}.inventory = inv
  end
  build_configuration(add_pane(row, "gw_config", {"gw.pane-configuration"}), entity, is_vertex)
  local v = is_vertex and storage.vertices[entity.unit_number]
  if v then
    local width = screen[1] - (inv and INVENTORY_WIDTH or 0) - CONFIG_WIDTH - SURROUND
    local pane = add_pane(row, "gw_status", {"gw.pane-status"})
    Status.build(player, pane, u, width)
    Status.draw(v, u)
    local graph = pane.gw_plot.style
    u.width = (inv and INVENTORY_WIDTH + GAP or 0) + CONFIG_PANE + GAP + graph.maximal_width + 2 * PADDING
    u.height = graph.maximal_height + OTHER_HEIGHT
  end
  -- This closes the container's own window, which opening the chamber brought up. The frame
  -- is centred after that, or it makes room for the window that has gone.
  player.opened = frame
  if u.width then arrange(player, u, frame) else frame.force_auto_center() end
  sync(player, u, frame)
  Cryo.on_gui_opened({entity = entity, player_index = player.index})
end

function M.close(player)
  local u, frame = ui(player), window(player)
  local entity = u.entity
  u.entity, u.unit, u.cells = nil, nil, nil
  Status.close_legend(player, u)
  if frame then frame.destroy() end
  -- A cold station whose parts changed warms up (scripts/detector/cryogenics.lua).
  if entity and entity.valid then Cryo.on_gui_closed({entity = entity, player_index = player.index}) end
end

-- Update the window of every player who has one open, once a second.
function M.refresh()
  local drawn = {}
  for _, player in pairs(game.connected_players) do
    local u, frame = storage.facility_ui and storage.facility_ui[player.index], window(player)
    if frame and u then
      local entity = u.entity
      if not (entity and entity.valid) or player.controller_type ~= u.controller
          or (player.controller_type == defines.controllers.character and not player.can_reach_entity(entity)) then
        M.close(player)
      else
        local v = storage.vertices[entity.unit_number]
        if v then
          -- A lock loss that has been drawn does not change until the next.
          local key = Status.shown(v, u)
          if not drawn[key] and (key == v.unit or u.loss_drawn ~= v.loss.tick) then
            Status.draw(v, u)
            drawn[key] = true
            if key ~= v.unit then u.loss_drawn = v.loss.tick end
          end
        end
        sync(player, u, frame)
      end
    end
  end
end

-- The graph's button: from the noise now to that of the last lock loss, and back.
local function switch_mode(player)
  local u = ui(player)
  local v = u.entity and u.entity.valid and storage.vertices[u.entity.unit_number]
  if not v then return end
  u.mode = u.mode == "loss" and "live" or "loss"
  Status.draw(v, u)
  M.changed(player)
end

-- Turn to the noise budget, to what the factory adds to it, or to the vacuum.
local function set_view(player, view)
  local u, frame = ui(player), window(player)
  if not frame then return end
  u.view = view
  if not Status.legend_shown(u) then Status.close_legend(player, u) end
  arrange(player, u, frame)
  M.changed(player)
end

-- Look at a source of noise on the map. The window closes, as it would hide the map.
local function show_source(player, label)
  local u = ui(player)
  local v = u.entity and u.entity.valid and storage.vertices[u.entity.unit_number]
  if not v then return end
  M.close(player)
  EnvironmentView.show(player, v, label)
end

-- Look at a place in the vacuum envelope on the map.
local function show_place(player, at)
  local entity = ui(player).entity
  if not (entity and entity.valid) then return end
  M.close(player)
  EnvironmentView.look(player, entity.surface, at)
end

local function show_legend(player, open)
  local u, frame = ui(player), window(player)
  u.legend = open
  if not open then Status.close_legend(player, u) end
  if frame then arrange(player, u, frame) end
  M.changed(player)
end

-- A click in the window or the legend. Returns true if it was in one.
function M.on_click(event)
  local e = event.element
  if not (e and e.valid) then return false end
  local player, name = game.get_player(event.player_index), e.name
  if name == M.CLOSE then
    M.close(player)
  elseif name == Status.MODE then
    switch_mode(player)
  elseif name == Status.NOISE then
    set_view(player, "noise")
  elseif name == Status.ENVIRONMENT then
    set_view(player, "environment")
  elseif name == Status.VACUUM then
    set_view(player, "vacuum")
  elseif e.tags.gw_look then
    show_place(player, e.tags.gw_look)
  elseif e.tags.gw_show then
    show_source(player, e.tags.gw_show)
  elseif name == Status.LEGEND then
    show_legend(player, not ui(player).legend)
  elseif name == Status.LEGEND_WINDOW .. "_close" then
    show_legend(player, false)
  elseif e.tags.gw_slot then
    M.click_slot(player, e.tags.gw_slot, e.tags.n, event.shift)
  elseif e.tags.gw_other then
    M.take_other(player, e.tags.gw_other, e.tags.quality)
  else
    return false
  end
  return true
end

function M.on_inventory_action(event)
  local e = event.element
  if not (e and e.valid and e.name == "gw_items") then return end
  local actions, player = defines.inventory_actions, game.get_player(event.player_index)
  if event.action == actions.stack_transfer then
    M.transfer(player, event.slot, false)
  elseif event.action == actions.inventory_transfer then
    M.transfer(player, event.slot, true)
  end
end

return M
