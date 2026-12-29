-- Test of the mod's windows, for a player. `just test-gui` runs it headless with --test-save,
-- which gives it a player, and `just screenshots-gui` runs it with graphics and saves a picture
-- of each step to script-output/gwifo-gui/. It opens every window, moves parts between the
-- player and a chamber's slots, breaks the lock to see the graph of the last lock loss, and
-- turns the pages of the network window. It turns on the seismic survey from the map, and holds a chamber to see it, and breaks the lock from afar to see the alerts. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local FIRST, EVERY = 240, 70   -- the tick of the first step, and the ticks from one to the next

local function player() return game.players[1] end
local function window() return player().gui.screen.gw_facility end
local function pane(name) return window().gw_row["gw_" .. name] end

local function need(ok, reason) if not ok then error(reason, 2) end end

local function walk(element, f)
  f(element)
  for _, child in pairs(element.children) do walk(child, f) end
end

local function slots()
  local out = {}
  walk(pane("config").gw_plan, function(e) if e.tags.gw_slot then out[e.tags.gw_slot .. "-" .. e.tags.n] = e end end)
  return out
end

local function find(root, name)
  local found
  walk(root, function(e) if e.name == name then found = e end end)
  return found
end

local function event(kind, element, more)
  local e = {element = element, player_index = 1, shift = false}
  for k, v in pairs(more or {}) do e[k] = v end
  return remote.call("gwifo", "gui_event", kind, e)
end
local function click(element, more)
  need(element, "nothing to click")
  local name = element.name   -- the click may destroy it
  need(event("click", element, more), "a click on " .. name .. " was not handled")
end

local function style(key) return slots()[key].style.name end
local RED, GREEN, GREY = "slot_sized_button_red", "slot_sized_button_green", "slot_button"

local function open(entity)
  local p = player()
  if p.character then p.teleport(entity.surface.find_non_colliding_position("character", entity.position, 12, 0.5)) end
  need(p.can_reach_entity(entity), "the player cannot reach " .. entity.name)
  p.opened = entity
end

-- The lock alerts the player has, as the text of each reason.
local function lock_alerts()
  local out = {}
  for _, by_type in pairs(player().get_alerts{type = defines.alert_type.custom}) do
    for _, list in pairs(by_type) do
      for _, a in pairs(list) do
        if a.message and a.message[1] == "gw.alert-lock-lost" then out[#out + 1] = a.message[3][1] end
      end
    end
  end
  return out
end

local function one(name, near)
  return game.surfaces[1].find_entities_filtered{name = name, position = near, radius = 60, limit = 1}[1]
end
local function count(entity, name) return entity.get_item_count(name) end

local function leave_map()
  player().set_controller{type = defines.controllers.character, character = game.surfaces[1].find_entities_filtered{type = "character"}[1]}
end

-- Each step has a name, for its picture and its failure.
local STEPS = {
  {"vertex", function()
    open(storage.km)
    need(window(), "no window opened for the vertex chamber")
    need(player().opened == window(), "the window is not the one that E closes")
    local n = 0
    for _, e in pairs(slots()) do
      n = n + 1
      need(e.tooltip and e.tooltip ~= "", e.name .. " has no explanation")
    end
    need(n == 14, "the vertex chamber shows " .. n .. " slots")
    need(style("beam-splitter-1") == GREEN, "a fitted required slot is not green")
    need(pane("status").gw_plot.visible, "there is no graph")
    local named = 0
    for _, c in pairs(pane("status").gw_plot.gw_hover.children) do if c.tooltip ~= "" then named = named + 1 end end
    need(named > 100, "only " .. named .. " cells of the graph name a line")
  end},
  {"legend", function()
    click(find(window(), "gw_plot_legend"))
    local legend, frame = player().gui.screen.gw_legend, window()
    need(legend, "no legend opened")
    need(legend.location.x > frame.location.x + 1000 and legend.location.y == frame.location.y, "the legend is not to the right of the panes")
    need(legend.location.x + 230 <= player().display_resolution.width, "the legend is off the screen")
  end},
  {"environment", function()
    click(find(window(), "gw_plot_legend"))
    click(find(window(), "gw_view_environment"))
    need(find(window(), "gw_environment").visible and not find(window(), "gw_plot").visible, "the environment did not take the graph's place")
    local maps = 0
    walk(find(window(), "gw_sources"), function(e) if e.tags.gw_show then maps = maps + 1 end end)
    need(maps > 0, "the environment lists no source of noise")
  end},
  {"beam-splitter-out", function()
    click(find(window(), "gw_view_noise"))
    need(not player().gui.screen.gw_legend, "the legend did not close")
    need(not find(window(), "gw_plot_mode").enabled, "there is a lock loss to show before any")
    need(find(window(), "gw_last_loss").caption[1] == "gw.last-loss-none", "a lock loss shows before any")
    click(slots()["beam-splitter-1"])
    need(player().cursor_stack.valid_for_read and player().cursor_stack.name == "gw-beam-splitter", "the beam splitter is not in hand")
    need(count(storage.km, "gw-beam-splitter") == 0, "the beam splitter is still in the chamber")
    need(style("beam-splitter-1") == RED, "an empty required slot is not red")
    -- A slot refuses what does not belong in it.
    click(slots()["photodetector-1"])
    need(player().cursor_stack.name == "gw-beam-splitter", "a photodetector slot took a beam splitter")
    need(not serpent.line(slots()["input-test-mass-1"].tooltip):find("gw.slot-arm-mirror", 1, true),
      "a kilometre detector's arms take delay-line mirrors")
  end},
  {"lock-loss", function()
    need(#lock_alerts() == 0, "a player at the detector's window was alerted to its lock loss")
    local mode = find(window(), "gw_plot_mode")
    need(mode.enabled, "losing lock was not recorded")
    need(find(window(), "gw_last_loss").caption[1] == "gw.last-loss", "the status does not say when lock was lost")
    need(mode.caption[1] == "gw.graph-loss", "the button does not name the other mode")
    click(mode)
    need(mode.caption[1] == "gw.graph-live", "the button does not name the other mode after a click")
  end},
  {"swaps", function()
    local p, inv = player(), player().get_main_inventory()
    click(find(window(), "gw_plot_mode"))
    need(find(window(), "gw_plot_mode").caption[1] == "gw.graph-loss", "the graph did not go back to live")
    click(slots()["beam-splitter-1"])
    need(count(storage.km, "gw-beam-splitter") == 1 and not p.cursor_stack.valid_for_read, "the beam splitter did not go back")
    -- Swap a photodetector in hand for the one in the slot.
    local had = count(storage.km, "gw-ingaas-photodetector") > 0 and "gw-ingaas-photodetector" or "gw-photodetector"
    local new = had == "gw-photodetector" and "gw-ingaas-photodetector" or "gw-photodetector"
    p.cursor_stack.set_stack{name = new, count = 1}
    click(slots()["photodetector-1"])
    need(p.cursor_stack.name == had and count(storage.km, new) == 1 and count(storage.km, had) == 0, "the photodetectors were not swapped")
    p.cursor_stack.set_stack{name = had, count = 5}
    click(slots()["photodetector-1"])
    need(p.cursor_stack.count == 4 and count(storage.km, had) == 1 and inv.get_item_count(new) == 1, "a stack in hand was not swapped for one")
    p.cursor_stack.clear()
    -- SHIFT + click out and back in.
    click(slots()["input-test-mass-2"], {shift = true})
    need(inv.get_item_count("gw-input-test-mass") == 1 and count(storage.km, "gw-input-test-mass") == 1, "SHIFT + click did not take a mirror out")
    need(style("input-test-mass-1") == GREEN and style("input-test-mass-2") == RED, "the slot left empty is not the one that shows red")
    local _, at = inv.find_item_stack("gw-input-test-mass")
    event("inventory", find(window(), "gw_items"), {action = defines.inventory_actions.stack_transfer, slot = at})
    need(count(storage.km, "gw-input-test-mass") == 2 and inv.get_item_count("gw-input-test-mass") == 0, "SHIFT + click did not put it back")
    -- An empty hand on an empty slot takes one from the inventory.
    click(slots()["power-recycling-mirror-1"], {shift = true})
    click(slots()["power-recycling-mirror-1"])
    need(count(storage.km, "gw-power-recycling-mirror") == 1, "clicking an empty slot fitted nothing")
    -- CTRL + click fits everything, and no more than there are slots for.
    for _, key in ipairs({"signal-recycling-mirror-1", "mode-cleaner-1"}) do
      if slots()[key].opacity == 1 then click(slots()[key], {shift = true}) end
    end
    inv.insert{name = "gw-mode-cleaner", count = 3}
    inv.insert{name = "gw-signal-recycling-mirror", count = 3}
    inv.insert{name = "gw-seismic-isolation-stack", count = 10}
    event("inventory", find(window(), "gw_items"), {action = defines.inventory_actions.inventory_transfer, slot = 1})
    need(count(storage.km, "gw-mode-cleaner") == 1 and count(storage.km, "gw-signal-recycling-mirror") == 1
      and count(storage.km, "gw-seismic-isolation-stack") == 4, "CTRL + click did not fill the empty slots once")
    storage.km.insert{name = "iron-plate", count = 7}
  end},
  {"not-in-use", function()
    local others = find(window(), "gw_others")
    need(others.visible, "iron plates in the chamber do not show")
    click(others.gw_list.children[1])
    need(count(storage.km, "iron-plate") == 0 and player().get_main_inventory().get_item_count("iron-plate") >= 7, "the iron plates were not taken out")
    need(not others.visible, "the empty list of other things still shows")
    -- Named legend and all, the window closes as one.
    click(find(window(), "gw_plot_legend"))
    player().opened = nil
    need(not window() and not player().gui.screen.gw_legend, "closing left a window behind")
  end},
  {"end-station", function()
    open(one("gw-end-station", storage.km.position))
    need(window() and not window().gw_row.gw_status, "an end station has a status pane")
    need(style("test-mass-1") == GREEN, "the end station's fitted test mass is not green, as a required part")
    need(find(window(), "gw_owner"), "the end station does not name its detector")
  end},
  {"laser", function()
    local p = player()
    local laser = game.surfaces[1].find_entities_filtered{name = "gw-laser", position = storage.km.position, radius = 20, limit = 1}[1]
    p.teleport(laser.surface.find_non_colliding_position("character", laser.position, 12, 0.5))
    remote.call("gwifo", "open_laser", 1, laser)
    need(window() and not window().gw_row.gw_status, "a laser has a status pane, or no window")
    local n = 0
    for _ in pairs(slots()) do n = n + 1 end
    need(n == 4, "the laser shows " .. n .. " slots")
    need(find(window(), "gw_owner").caption[1] == "gw.laser-of", "the laser does not name its detector")
    need(style("pockels-cell-1") == GREEN, "the laser's Pockels cell does not show")
    click(slots()["pockels-cell-1"])
    need(p.cursor_stack.valid_for_read and p.cursor_stack.name == "gw-pockels-cell", "the Pockels cell is not in hand")
    need(style("pockels-cell-1") == RED, "the empty Pockels cell slot is not red")
    click(slots()["squeezer-1"])
    need(p.cursor_stack.name == "gw-pockels-cell", "the squeezer's slot took a Pockels cell")
    click(slots()["pockels-cell-1"])
    need(not p.cursor_stack.valid_for_read and style("pockels-cell-1") == GREEN, "the Pockels cell did not go back")
  end},
  {"cryogenic-vertex", function()
    open(storage.kagra)
    need(slots()["cryocooler-2"] and slots()["cryostat-1"], "the cryogenic chamber lacks its slots")
  end},
  {"cryogenic-end-station", function()
    open(one("gw-cryogenic-end-station", storage.kagra.position))
    need(slots()["cryocooler-2"] and slots()["type-a-tower-1"], "the cryogenic end station lacks its slots")
  end},
  {"prototype", function()
    open(storage.prototype)
    need(style("input-test-mass-1") ~= RED, "a prototype does not need input test masses")
    -- Its arms take delay-line mirrors too.
    need(serpent.line(slots()["input-test-mass-1"].tooltip):find("gw.slot-arm-mirror", 1, true),
      "a prototype's arm slot is not the one that takes either mirror")
    local p, near = player(), "gw-delay-line-mirror"
    for n = 1, 2 do
      if count(storage.prototype, "gw-input-test-mass") > 0 then click(slots()["input-test-mass-1"], {shift = true}) end
      p.cursor_stack.set_stack{name = near, count = 1}
      click(slots()["input-test-mass-2"])
      need(not p.cursor_stack.valid_for_read and count(storage.prototype, near) == n, "an arm's slot took no delay-line mirror")
    end
  end},
  {"prototype-end", function()
    open(one("gw-prototype-end-chamber", storage.prototype.position))
    need(style("test-mass-1") == GREEN, "the prototype's fitted test mass is not green, as a required part")
  end},
  {"vacuum", function()
    open(one("gw-beam-tube", storage.km.position))
    need(player().gui.screen.gw_vacuum_panel, "a beam tube opened no vacuum panel")
    need(not window(), "the last chamber's window is still open")
  end},
  {"network", function()
    remote.call("gwifo", "toggle_network", 1)
    local frame = player().gui.screen.gw_network
    need(frame, "the network window did not open")
    need(find(frame, "gw_net_name_" .. storage.km.unit_number), "the network window does not list the detector")
  end},
  {"statistics", function()
    remote.call("gwifo", "toggle_network", 1, "statistics")
    local frame = player().gui.screen.gw_network
    need(frame, "turning to the statistics closed the window")
    for _, name in ipairs({"tab_detections", "tab_range", "scale_1"}) do click(find(frame, "gw_obs_" .. name)) end
    local box = find(frame, "gw_obs_series_" .. storage.km.unit_number)
    need(box, "the detector's range is not among the statistics")
    box.state = false
    event("checked", box)
    box.state = true
    event("checked", box)
  end},
  {"closed", function()
    remote.call("gwifo", "toggle_network", 1, "statistics")
    need(not player().gui.screen.gw_network, "the network window did not close")
    -- Walking off closes a chamber's window, and so does losing the chamber.
    open(storage.km)
    if player().character then player().teleport({storage.km.position.x + 60, storage.km.position.y + 40}) end
  end},
  {"walked-off", function()
    need(not window(), "the window stayed open out of reach")
    open(storage.prototype)
    storage.prototype.destroy()
  end},
  {"survey-option", function()
    storage.drawn = #rendering.get_all_objects("gwifo")
    need(not player().gui.top.gw_survey_option, "the survey's option shows without the map")
    remote.call("gwifo", "toggle_survey", 1)
    need(not remote.call("gwifo", "survey", 1), "the survey turned on without the map")
    player().set_controller{type = defines.controllers.remote, position = storage.km.position, surface = game.surfaces[1]}
  end},
  {"survey", function()
    need(player().gui.top.gw_survey_option, "the map has no option for the survey")
    need(not remote.call("gwifo", "survey", 1), "the survey is on before its option is")
    click(player().gui.top.gw_survey_option.gw_survey_toggle)
    need(player().gui.top.gw_survey_option.gw_survey_toggle.toggled, "the survey's option does not show that it is on")
    need(remote.call("gwifo", "survey", 1).class == "km", "the survey is not for a kilometre detector")
    need(player().gui.screen.gw_survey, "the survey has no legend")
  end},
  {"survey-drawn", function()
    local n = 0
    for _, share in pairs(remote.call("gwifo", "survey", 1).cells) do
      n = n + 1
      need(share >= 0 and share <= 1.001, "a cell of the survey keeps " .. share .. " of the range")
    end
    for _, object in pairs(rendering.get_all_objects("gwifo")) do
      need(object.type ~= "text" or not tostring(object.text):match("^%d+%%$"), "the survey writes numbers on the ground")
    end
    -- Only round the demo detector's geophones.
    need(n > 40, "the survey drew only " .. n .. " cells")
    local phones = game.surfaces[1].find_entities_filtered{name = "gw-seismometer", force = "player"}
    for id in pairs(remote.call("gwifo", "survey", 1).cells) do
      local cx, cy = id:match("^(-?%d+),(-?%d+)$")
      local near = false
      for _, g in pairs(phones) do
        near = near or (cx * 16 + 8 - g.position.x) ^ 2 + (cy * 16 + 8 - g.position.y) ^ 2 <= 64 ^ 2
      end
      need(near, "the survey shows ground that no geophone hears, at " .. id)
    end
    need(not player().gui.screen.gw_survey.none.visible, "the survey asks for a geophone where there are some")
    -- Leaving the map hides it, and the map remembers that it is on.
    leave_map()
  end},
  {"survey-map-closed", function()
    need(not remote.call("gwifo", "survey", 1) and not player().gui.top.gw_survey_option, "the survey stayed when the map closed")
    player().set_controller{type = defines.controllers.remote, position = storage.km.position, surface = game.surfaces[1]}
  end},
  {"survey-map-opened", function()
    need(remote.call("gwifo", "survey", 1), "the map forgot that the survey was on")
    click(player().gui.top.gw_survey_option.gw_survey_toggle)
    need(not remote.call("gwifo", "survey", 1), "the survey did not close")
    leave_map()
    local left = #rendering.get_all_objects("gwifo") - storage.drawn
    need(math.abs(left) < 50, "the survey left " .. left .. " drawings behind")
  end},
  {"survey-held", function()
    -- On a surface with no detector, where only the survey listens to the machines.
    local surface = game.create_surface("survey-test", {width = 400, height = 400, default_enable_all_autoplace_controls = false})
    surface.request_to_generate_chunks({0, 0}, 4)
    surface.force_generate_chunk_requests()
    local tiles = {}
    for x = -60, 60 do for y = -60, 60 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    for x = 0, 9 do
      local f = surface.create_entity{name = "stone-furnace", position = {20 + 3 * x, 8}, force = "player", raise_built = true}
      f.insert{name = "coal", count = 5}
      f.insert{name = "iron-ore", count = 50}
    end
    player().teleport({0, 0}, surface)
    player().cursor_stack.set_stack{name = "gw-prototype-vertex-chamber", count = 1}
  end},
  {"survey-no-geophone", function()
    local s = remote.call("gwifo", "survey", 1)
    need(s and s.held == "prototype" and not s.manual, "a chamber in hand did not turn on its survey")
    need(not next(s.cells), "the survey shows ground with no geophone")
    need(player().gui.screen.gw_survey.none.visible, "the survey does not ask for a geophone")
    storage.geophone = player().surface.create_entity{name = "gw-seismometer", position = {0.5, 0.5}, force = "player", raise_built = true}
  end},
  {"survey-held-drawn", function()
    local s = remote.call("gwifo", "survey", 1)
    need(s.cells["1,0"] and s.cells["-4,0"] and not s.cells["-5,0"], "the survey does not show the ground within 64 tiles of a geophone")
    need(not player().gui.screen.gw_survey.none.visible, "the survey still asks for a geophone")
    local near, far = 100 * s.cells["1,0"], 100 * s.cells["-4,0"]
    need(near < 90 and far > near, "the survey reads " .. near .. "% beside the furnaces and " .. far .. "% away from them")
  end},
  {"survey-geophone-gone", function()
    storage.geophone.destroy()
  end},
  {"survey-put-down", function()
    need(not next(remote.call("gwifo", "survey", 1).cells), "the survey outlived its geophone")
    player().cursor_stack.clear()
  end},
  {"survey-gone", function()
    need(not remote.call("gwifo", "survey", 1), "the survey stayed when the chamber left the hand")
    player().teleport({30, 30}, game.surfaces[1])
  end},
  {"alert", function()
    need(#lock_alerts() == 0, "there is an alert before the lock loss: " .. serpent.line(lock_alerts()))
    storage.km.remove_item{name = "gw-beam-splitter", count = 1}
  end},
  {"alert-raised", function() end},
  {"alert-kept", function() end},
  {"alert-stands", function()
    -- It is given again each second, and must still be one alert.
    local alerts = lock_alerts()
    need(#alerts == 1, #alerts .. " alerts stand for one lock loss")
    need(alerts[1] == "gw.short-problem-beam-splitter", "the alert gives " .. alerts[1])
    storage.km.insert{name = "gw-beam-splitter", count = 1}
  end},
  {"alert-relocked", function() end},
  {"alert-gone", function()
    need(#lock_alerts() == 0, "the alert outlasted the lock loss: " .. serpent.line(lock_alerts()))
    -- A blast beside the detector, whose reason is no problem of the status pane.
    remote.call("gwifo", "blast", 1, storage.km.position.x + 30, storage.km.position.y - 25, 7)
  end},
  {"alert-blast", function() end},
  {"alert-blast-raised", function()
    local alerts = lock_alerts()
    need(#alerts > 0, "a blast raised no alert")
    for _, a in ipairs(alerts) do need(a == "gw.alert-blast", "the alert after a blast gives " .. a) end
  end},
  {"catalogue", function()
    remote.call("gwifo", "toggle_network", 1, "catalogue")
    local frame, cat = player().gui.screen.gw_network, remote.call("gwifo", "catalogue", "player")
    need(cat and cat.total > 14, "there are too few detections to fill a page")
    local n, shared, apart = 0, false, false
    for _, event in pairs(cat.recent) do
      n = n + 1
      local sum = 0
      for _, h in ipairs(event.heard) do sum = sum + h.snr ^ 2 end
      need(math.abs(math.sqrt(sum) - event.snr) < 1e-6, event.name .. " has an SNR that is not its detectors' together")
      need((event.source == "burst") == (event.masses == nil), event.name .. " has the wrong masses for a " .. event.source)
      shared = shared or #event.heard > 1
      apart = apart or #event.heard > 1 and event.heard[1].snr > 1.05 * event.heard[#event.heard].snr
    end
    need(n == cat.total and cat.first.n == 1, "the catalogue lost an event")
    need(shared, "no event was heard by two detectors")
    need(apart, "detectors of different range hear every event equally loudly")
    need(find(frame, "name_1").caption == cat.recent[cat.total].name, "the newest event is not first")
    -- An older page stays where it is as events come in.
    click(find(frame, "gw_cat_older"))
    storage.reading = find(frame, "name_1").caption
    need(storage.reading ~= cat.recent[cat.total].name, "the page did not turn")
  end},
  {"catalogue-kept-place", function()
    local frame = player().gui.screen.gw_network
    need(remote.call("gwifo", "catalogue", "player").recent and find(frame, "name_1").caption == storage.reading,
         "the page moved as events came in")
    click(find(frame, "gw_cat_highlights"))
    local notes = 0
    for i = 1, 14 do if find(frame, "name_" .. i).caption ~= "" and #find(frame, "note_" .. i).caption > 1 then notes = notes + 1 end end
    need(notes >= 2, "only " .. notes .. " highlights say why they are kept")
  end},
  {"catalogue-closed", function()
    remote.call("gwifo", "toggle_network", 1, "catalogue")
    need(not player().gui.screen.gw_network, "the network window did not close from the catalogue")
  end},
  {"vacuum-view", function()
    open(storage.km)
    click(find(window(), "gw_view_vacuum"))
    need(find(window(), "gw_vacuum").visible and not find(window(), "gw_plot").visible, "the vacuum did not take the graph's place")
    -- Half the tubes of a new arm: the detector's own is vented by swapping a tube of it.
    local tube = one("gw-beam-tube", storage.km.position)
    storage.tube = {position = tube.position, direction = tube.direction}
    tube.destroy{raise_destroy = true}
  end},
  {"vacuum-open", function()
    game.surfaces[1].create_entity{name = "gw-beam-tube", position = storage.tube.position, direction = storage.tube.direction,
                                   force = "player", raise_built = true}
  end},
  {"vacuum-forecast", function() end},   -- time for the forecast, whatever the tick
  {"vacuum-vented", function()
    local found = false
    for i = 1, 3 do
      local caption = find(window(), "outlook_" .. i).caption
      found = found or caption[1] == "gw.vacv-ready" or caption[2] and caption[2][1] == "gw.vacv-never"
    end
    need(found, "no arm has a forecast after a vent")
    local problems, left = find(window(), "gw_problems"), false
    walk(problems, function(e) if e.type == "label" and serpent.line(e.caption):find("gw.vacv-left", 1, true) then left = true end end)
    need(left, "the vacuum problem does not say how long is left")
  end},
  {"vacuum-map", function()
    click(find(window(), "map_1"))
    need(not window() and player().controller_type == defines.controllers.remote, "the arm's worst place did not open on the map")
    player().set_controller{type = defines.controllers.character, character = game.surfaces[1].find_entities_filtered{type = "character"}[1]}
  end},
  {"map", function()
    need(not window(), "the window outlived its chamber")
    open(storage.km)
    click(find(window(), "gw_view_environment"))
    local button
    walk(find(window(), "gw_sources"), function(e) if e.tags.gw_show and e.enabled then button = button or e end end)
    click(button)
    need(player().controller_type == defines.controllers.remote, "the map did not open at the source")
    need(not window(), "the window stayed open over the map")
  end},
  {"survey-map", function()
    player().set_controller{type = defines.controllers.remote, position = {808, 808}, surface = game.surfaces[1]}
    remote.call("gwifo", "toggle_survey", 1)
  end},
  {"survey-map-drawn", function()
    local cells = remote.call("gwifo", "survey", 1).cells
    need(next(cells) and not cells["50,50"], "the survey is not round the geophones, wherever the player looks")
    remote.call("gwifo", "toggle_survey", 1)
  end},
  {"end", function() need(not window(), "the window came back") end},
}

local function finish(ok, message)
  log("GWTEST " .. message)
  storage.done = true
  script.finish_test(ok)
end

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  if e.tick == 5 then
    game.speed = 4   -- only matters in `just screenshots-gui`, which renders in real time
    local surface = game.surfaces[1]
    local mgs = surface.map_gen_settings
    if mgs.autoplace_controls and mgs.autoplace_controls["enemy-base"] then
      mgs.autoplace_controls["enemy-base"].size = 0
      surface.map_gen_settings = mgs
    end
    for _, n in pairs(surface.find_entities_filtered{force = "enemy"}) do n.destroy() end
    remote.call("gwifo", "research_all")
    remote.call("gwifo", "build_demo", 1, 0, 0, 24)
    remote.call("gwifo", "stop_random_earthquakes")   -- one would raise an alert of its own
    remote.call("gwifo", "build_kagra_demo", 1, 400, 0, 24)
    remote.call("gwifo", "build_prototype_demo", 1, 0, 400, 10)
    storage.km = surface.find_entities_filtered{name = "gw-vertex-chamber"}[1]
    storage.kagra = surface.find_entities_filtered{name = "gw-cryogenic-vertex-chamber"}[1]
    storage.prototype = surface.find_entities_filtered{name = "gw-prototype-vertex-chamber"}[1]
  end
  local since = e.tick - FIRST
  if since < 0 then return end
  local i, phase = math.floor(since / EVERY) + 1, since % EVERY
  local step = STEPS[i]
  if not step then return finish(true, "PASS (every window opens, its slots move parts both ways, and the graph keeps the last lock loss)") end
  if phase == 0 then
    if not player() then return finish(false, "FAIL: there is no player") end
    local ok, reason = xpcall(step[2], function(m) return debug.traceback(tostring(m), 2) end)
    if not ok then return finish(false, "FAIL: " .. step[1] .. ": " .. reason) end
  elseif phase == EVERY - 5 then
    -- Headless runs cannot render, so ignore failures.
    pcall(game.take_screenshot, {player = player(), show_gui = true, resolution = {1920, 1080}, path = "gwifo-gui/" .. step[1] .. ".png"})
  end
end)

script.on_init(function()
  if remote.interfaces["freeplay"] then
    remote.call("freeplay", "set_skip_intro", true)
    remote.call("freeplay", "set_disable_crashsite", true)
  end
end)
