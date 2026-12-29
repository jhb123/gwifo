--[[
Small pieces that the mod's windows share: a title bar, a caption whose explanation shows on
hover, and rows that change in place. A row that is destroyed and made again each second drops
the tooltip a player is reading, so lists are built again only when their keys change.
]]

local W = {}

-- A window's title bar: it drags the frame, and ends in a close button of the given name.
function W.title_bar(frame, caption, close_name)
  local bar = frame.add{type = "flow", direction = "horizontal"}
  bar.drag_target = frame
  bar.add{type = "label", caption = caption, style = "frame_title", ignored_by_interaction = true}
  local drag = bar.add{type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true}
  drag.style.horizontally_stretchable = true
  drag.style.height = 24
  bar.add{type = "sprite-button", name = close_name, style = "close_button", sprite = "utility/close",
          tooltip = {"gui.close-instruction"}}
  return bar
end

-- Make a button as low as a line of text, no narrower than width GUI pixels.
function W.small_button(button, width)
  local style = button.style
  style.minimal_width, style.height = width, 24
  style.top_padding, style.bottom_padding, style.left_padding, style.right_padding = 0, 0, 8, 8
end

-- A caption with the game's info mark after it, which says that hovering explains it.
function W.with_info(caption) return {"", caption, " [img=info]"} end

-- Several localised lines as one, for a tooltip. A localised string takes 20 parameters at
-- most, so each line is joined to those before it.
function W.lines(list)
  local out = ""
  for i, line in ipairs(list) do out = i == 1 and line or {"", out, "\n", line} end
  return out
end

-- The short form of a problem, or of a notice that the status pane shows, "gw.problem-laser", is "gw.short-problem-laser",
-- with the same parameters. `just check-tree` checks that each has one.
function W.short(message)
  local out = {(message[1]:gsub("^gw%.", "gw.short-"))}
  for i = 2, #message do out[i] = message[i] end
  return out
end

function W.coloured(colour, caption)
  return {"", string.format("[color=%.2f,%.2f,%.2f]", colour[1], colour[2], colour[3]), caption, "[/color]"}
end

--[[
Show rows in a table, a label for each of a row's cells. A row is {key = string, cells =
{caption, ...}, tip = localised string or nil, colour = the last cell's colour or nil}. width:
the widest a cell may be, or nil.
]]
function W.sync_rows(parent, rows, width)
  local keys = {}
  for _, r in ipairs(rows) do keys[#keys + 1] = r.key end
  local signature = table.concat(keys, ",")
  if parent.tags.signature ~= signature then
    parent.clear()
    parent.tags = {signature = signature}
    for _, r in ipairs(rows) do
      for _ = 1, #r.cells do
        local l = parent.add{type = "label"}
        l.style.single_line = false
        if width then l.style.maximal_width = width end
      end
    end
  end
  local labels, n = parent.children, 0
  for _, r in ipairs(rows) do
    for i, caption in ipairs(r.cells) do
      n = n + 1
      local l = labels[n]
      l.caption = caption
      l.tooltip = r.tip or ""
      if i == #r.cells then l.style.font_color = r.colour or {1, 1, 1} end
    end
  end
end

return W
