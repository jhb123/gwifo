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
    storage.units.laser = remote.call("gwifo", "build_prototype_demo", 1, 900, 0, 10)
    -- A kilometre detector too: its chamber is wide enough for a laser to touch out of line.
    storage.units.km = remote.call("gwifo", "build_demo", 1, 1200, 0, 10)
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
    log("GWTEST built four prototypes, a kilometre detector and two wrong shapes")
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
  -- The laser must touch the main chamber opposite an arm and in line with it: not at a
  -- corner, a tile away, out of line, or beside an arm. Opposite either arm will do.
  [300] = function()
    if not status("laser").locked then return fail("no lock with the laser touching") end
    storage.laser = game.surfaces[1].find_entities_filtered{name = "gw-prototype-laser", area = {{890, -10}, {910, 10}}}[1]
    storage.laser.teleport({899.5, 1.5})
    if not status("km").locked then return fail("no lock with the kilometre laser in line") end
    storage.km_laser = game.surfaces[1].find_entities_filtered{name = "gw-laser", area = {{1190, -10}, {1210, 10}}}[1]
    if not storage.km_laser.teleport({1197, -1}) then return fail("could not move the laser") end
  end,
  [420] = function()
    if status("laser").locked then return fail("locked with the laser at a corner") end
    storage.laser.teleport({898.5, 0.5})
    if status("km").locked then return fail("locked with the laser out of line") end
    if not storage.km_laser.teleport({1204, -1}) then return fail("could not move the laser") end
  end,
  [540] = function()
    if status("laser").locked then return fail("locked with the laser a tile away") end
    storage.laser.teleport({899.5, 0.5})
    if status("km").locked then return fail("locked with the laser beside an arm") end
    if not storage.km_laser.teleport({1200, -3}) then return fail("could not move the laser") end
  end,
  [5000] = function()
    if not status("laser").locked then return fail("no lock with the laser put back") end
    if not status("km").locked then return fail("no lock with the laser opposite the south arm") end
    log("GWTEST the laser works only opposite an arm and in line with it")
    -- The Nd:YAG laser (1.17) lights a prototype in place of its argon-ion laser.
    local p = storage.laser.position
    storage.laser.destroy{raise_destroy = true}
    storage.ndyag = game.surfaces[1].create_entity{name = "gw-laser", position = {p.x - 0.5, p.y + 0.5},
                                                   force = "player", raise_built = true}
    if not storage.ndyag then return fail("no room for the Nd:YAG laser at the prototype") end
    -- Its Pockels cell and servo move across with it, as a player would move them.
    for _, name in ipairs({"gw-pockels-cell", "gw-laser-servo"}) do
      if remote.call("gwifo", "laser_bay_give", storage.ndyag, name) ~= 1 then
        return fail("the Nd:YAG laser's bay took no " .. name)
      end
    end
  end,
  [5600] = function()
    if not status("laser").locked then return fail("the prototype did not lock with the Nd:YAG laser") end
    log("GWTEST the Nd:YAG laser lights the prototype")
    -- Without the Pockels cell in its laser, the fringe lock has nothing to read (1.11).
    if remote.call("gwifo", "laser_bay_take", storage.units.laser, "gw-pockels-cell") ~= 1 then
      return fail("the Nd:YAG laser had no Pockels cell to take")
    end
  end,
  [5900] = function()
    local v = status("laser")
    if v.locked then return fail("locked without a Pockels cell in the laser") end
    local named = false
    for _, key in ipairs(v.problem_keys or {}) do if key == "gw.problem-pockels-cell" then named = true end end
    if not named then return fail("no problem names the missing Pockels cell: " .. serpent.line(v.problem_keys)) end
    if remote.call("gwifo", "laser_bay_give", storage.ndyag, "gw-pockels-cell") ~= 1 then
      return fail("could not put the Pockels cell back")
    end
    log("GWTEST without its Pockels cell the prototype cannot lock")
  end,
  [6500] = function()
    if not status("laser").locked then return fail("no lock with the Pockels cell put back") end
  end,
  -- Delay lines (1.12) work only with a near mirror for each arm, and cavities take their place.
  [7000] = function()
    game.forces.player.technologies["gw-delay-lines-1"].researched = true
    if not game.forces.player.recipes["gw-delay-line-mirror"].enabled then return fail("1.12 did not unlock the delay-line mirror") end
    storage.delay = remote.call("gwifo", "build_prototype_demo", 1, 900, 300, 10)
    storage.units.delay = storage.delay
  end,
  [7200] = function()
    local v, cavity = status("delay"), status("ready")
    if not (v.locked and v.passes == 4) then return fail("delay lines do not work: " .. serpent.line({v.locked, v.passes})) end
    if cavity.passes ~= 1 then return fail("a prototype with no delay-line mirrors has delay lines") end
    if serpent.line(cavity.notices):find("notice-delay-line-mirror", 1, true) == nil then return fail("no notice of the missing delay-line mirrors") end
    log(string.format("GWTEST delay lines: range %.3g Mpc, and %.3g without", v.range, cavity.range))
    local chamber = game.surfaces[1].find_entities_filtered{name = "gw-prototype-vertex-chamber", area = {{890, 290}, {910, 310}}}[1]
    chamber.remove_item{name = "gw-delay-line-mirror", count = 1}
    storage.delay_chamber = chamber
  end,
  [7400] = function()
    if status("delay").passes ~= 1 then return fail("one mirror makes delay lines of both arms") end
    storage.delay_chamber.remove_item{name = "gw-delay-line-mirror", count = 1}
    storage.delay_chamber.insert{name = "gw-input-test-mass", count = 2}
    game.forces.player.technologies["gw-fabry-perot-cavities"].researched = true
  end,
  [7600] = function()
    if status("delay").finesse <= 0 then return fail("input test masses make no cavities") end
    log("GWTEST a prototype's arms are delay lines or cavities by the mirrors in its chamber")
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
    -- Era 1's theory explains the terms a prototype is limited by. The Newtonian and
    -- coating terms wait for 2.15 and 2.17 in era 2 (techtree.md), and the standard
    -- quantum limit for the optional 1.29, which this test does not research.
    local later = {newtonian = true, coating = true, sql = true}
    local hidden = status("ready").hidden or {}
    for term in pairs(hidden) do
      if not later[term] then return fail(term .. " noise is still hidden after the research") end
    end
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

-- A graphics run has a player, and freeplay would play its intro, which waits for Tab.
script.on_init(function()
  if remote.interfaces["freeplay"] then
    remote.call("freeplay", "set_skip_intro", true)
    remote.call("freeplay", "set_disable_crashsite", true)
  end
end)
