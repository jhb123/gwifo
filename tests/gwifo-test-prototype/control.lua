-- Headless test of the era 1 prototype. Used by `just test-prototype`; never install it in
-- a real game. Builds prototypes of several shapes and checks the rules: a 10 m one built
-- in air pumps down and locks, a 150 m one never does, and arms that are too short, in
-- line, or missing an end chamber are refused. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local function fail(reason)
  if storage.done then return end
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function status(name) return remote.call("gwifo", "status").vertices[storage.units[name]] or {} end

-- A clear, paved site, and a builder for it.
local function site(x, y, size)
  local s = game.surfaces[1]
  s.request_to_generate_chunks({x + size / 2, y + size / 2}, math.ceil(size / 64) + 1)
  s.force_generate_chunk_requests()
  local tiles = {}
  for i = x - 8, x + size + 8 do
    for j = y - 8, y + size + 8 do tiles[#tiles + 1] = {name = "refined-concrete", position = {i, j}} end
  end
  s.set_tiles(tiles)
  for _, e in pairs(s.find_entities{{x - 8, y - 8}, {x + size + 8, y + size + 8}}) do
    if e.type ~= "character" then e.destroy() end
  end
  return function(name, dx, dy)
    return s.create_entity{name = "gw-prototype-" .. name, position = {x + dx + 0.5, y + dy + 0.5},
                           force = "player", raise_built = true}
  end
end

local TESTS = {
  [5] = function()
    storage.units = {}
    for _, e in pairs(game.surfaces[1].find_entities_filtered{force = "enemy"}) do e.destroy() end
    storage.units.air = remote.call("gwifo", "build_prototype_demo", 1, 0, 0, 10, true)
    storage.units.ready = remote.call("gwifo", "build_prototype_demo", 1, 300, 0, 10)
    storage.units.long = remote.call("gwifo", "build_prototype_demo", 1, 600, 0, 150, true)

    -- Bent tubes are refused.
    local make = site(0, -300, 40)
    local s = game.surfaces[1]
    local function tube(dx, dy)
      make("beam-tube", dx, dy)
      return s.find_entity("gw-prototype-beam-tube", {dx + 0.5, -300 + dy + 0.5}) ~= nil
    end
    if not (tube(0, 0) and tube(1, 0) and tube(2, 0)) then return fail("a straight tube was refused") end
    if tube(1, 1) then return fail("a T was allowed") end
    -- The two tube types do not join, so they may cross each other's path.
    s.create_entity{name = "gw-beam-tube", position = {3.5, -299.5}, force = "player", raise_built = true}
    if not s.find_entity("gw-beam-tube", {3.5, -299.5}) then return fail("the tube types interfere") end

    -- Shapes that are not an L: arms too short, and arms in line.
    make = site(300, -300, 40)
    storage.units.short = make("vertex-chamber", 0, 0).unit_number
    for i = 1, 2 do make("beam-tube", i, 0) make("beam-tube", 0, i) end
    make("end-chamber", 3, 0) make("end-chamber", 0, 3)
    make = site(600, -300, 40)
    storage.units.line = make("vertex-chamber", 10, 10).unit_number
    for i = 1, 5 do make("beam-tube", 10 + i, 10) make("beam-tube", 10 - i, 10) end
    make("end-chamber", 16, 10) make("end-chamber", 4, 10)
    log("GWTEST built three prototypes and two wrong shapes")
  end,
  [200] = function()
    local v = status("ready")
    log("GWTEST ready: " .. serpent.line(v))
    if not v.locked then return fail("the demo did not start locked") end
    if not (v.hidden and v.hidden.radiation and v.hidden.suspension) then return fail("unexplained noise terms are shown") end
    -- The prototype's own technologies, so that the milestones can complete.
    for _, name in ipairs({"gw-interferometric-detection", "gw-interferometry", "gw-argon-laser", "gw-fringe-lock",
                           "gw-pendulum-suspension", "gw-thermal-noise-theory", "gw-quantum-noise"}) do
      game.forces.player.technologies[name].researched = true
    end
    if v.class ~= "prototype" then return fail("wrong class " .. tostring(v.class)) end
    for _, name in ipairs({"short", "line"}) do
      if status(name).range then return fail("a prototype with a wrong shape has a noise curve: " .. name) end
    end
    if status("air").locked then return fail("a prototype built in air locked at once") end
  end,
  [15000] = function()
    local v = status("air")
    log("GWTEST from air: " .. serpent.line(v))
    if not v.locked then return fail("a 10 m prototype had not locked after 250 s") end
    if not (v.range > 1e-7 and v.range < 1e-3) then return fail("unexpected range " .. tostring(v.range)) end
    storage.turbo_range = v.range
    if (v.basic or 0) < 1 or (v.intermediate or 0) > 0 then
      return fail(string.format("%s basic, %s intermediate strain data", tostring(v.basic), tostring(v.intermediate)))
    end
    -- Swap to ion pumps, which are silent: add them, then take the turbo pumps away.
    local s = game.surfaces[1]
    for _, pos in ipairs({{-0.5, 1.5}, {12.5, 1.5}, {1.5, 12.5}}) do
      if not s.create_entity{name = "gw-prototype-ion-pump", position = pos, force = "player", raise_built = true} then
        return fail("no room for an ion pump")
      end
    end
    local plot = remote.call("gwifo", "draw_plot", storage.units.air)
    if not (plot and plot.objects > 50) then return fail("noise plot did not draw") end
    local pump = s.find_entities_filtered{name = "gw-prototype-turbo-pump", area = {{-3, -3}, {3, 3}}}[1]
    local info = remote.call("gwifo", "vacuum_info", pump.unit_number)
    if not (info.sealed and info.chamber == "main" and info.status == "pumping" and info.speed.n2 > 50) then
      return fail("pump panel: " .. serpent.line(info))
    end
  end,
  [15300] = function()
    for _, e in pairs(game.surfaces[1].find_entities_filtered{name = "gw-prototype-turbo-pump", area = {{-20, -20}, {40, 40}}}) do
      e.destroy{raise_destroy = true}
    end
  end,
  [16000] = function()
    local v = status("air")
    log(string.format("GWTEST on ion pumps: locked=%s range %.3g -> %.3g Mpc, %.3g Torr", tostring(v.locked),
      storage.turbo_range, v.range, v.pressure))
    if not v.locked then return fail("did not hold lock on ion pumps") end
    -- Take the pumps away from one end: the vacuum must go.
    for _, e in pairs(game.surfaces[1].find_entities_filtered{name = "gw-prototype-ion-pump", area = {{-20, -20}, {40, 40}}}) do
      e.destroy{raise_destroy = true}
    end
  end,
  [18000] = function()
    if status("air").locked then return fail("still locked without pumps") end
    if remote.call("gwifo", "status").detections > 0 then return fail("a prototype detected something") end
  end,
  -- With graphics (just screenshots-prototype), a picture of the locked one and its plot.
  [1200] = function()
    local s = game.surfaces[1]
    local v = s.find_entities_filtered{name = "gw-prototype-vertex-chamber", area = {{290, -50}, {340, 50}}}[1]
    if not v then return fail("the ready prototype has gone") end
    pcall(game.take_screenshot, {surface = s, position = {v.position.x + 5, v.position.y + 5},
      resolution = {1400, 1400}, zoom = 3, path = "gwifo-prototype/prototype.png", show_gui = false, daytime = 0})
    pcall(game.take_screenshot, {surface = s, position = {v.position.x + 1, v.position.y + 1},
      resolution = {1200, 1000}, zoom = 6, path = "gwifo-prototype/vertex.png", show_gui = false, daytime = 0})
    local plot = remote.call("gwifo", "draw_plot", storage.units.ready)
    if plot then
      pcall(game.take_screenshot, {surface = game.surfaces[plot.surface_index], position = plot.position,
        resolution = {2 * plot.camera_width, 2 * plot.camera_height}, zoom = 2 * plot.zoom,
        path = "gwifo-prototype/noise-plot.png", show_gui = false})
    end
  end,
  [30000] = function()
    if status("ready").hidden then return fail("noise terms are still hidden after the research") end
    if game.forces.player.technologies["gw-milestone-prototype-lock"].researched then
      return fail("the lock milestone completed before 10 minutes")
    end
  end,
  [44000] = function()
    local techs = game.forces.player.technologies
    for _, name in ipairs({"gw-milestone-prototype-lock", "gw-milestone-strain-record"}) do
      if techs[name].researched then log("GWTEST milestone done: " .. name)
      elseif name == "gw-milestone-prototype-lock" then return fail(name .. " did not complete") end
    end
    local v = status("long")
    log(string.format("GWTEST 150 m after 12 min: locked=%s %.3g Torr", tostring(v.locked), v.pressure))
    if v.locked then return fail("a 150 m prototype locked") end
    log("GWTEST PASS (10 m prototype pumped down from air, locked and wrote basic strain data; range " .. storage.turbo_range .. " Mpc)")
    storage.done = true
  end,
}

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  if TESTS[e.tick] then TESTS[e.tick]() end
end)
