-- Headless test for gwifo. Used by `just test`; never install it in a real game.
-- Builds a demo interferometer with 220-tube arms (just over 4 km), checks that it
-- pumps down, locks, and writes basic strain data, then researches every technology and checks
-- that the range rises, it detects, the right milestones complete themselves, and the noise
-- plot draws. Then it tests the factory's noise: mining drills raise the factory
-- terms and cost range, working labs are heard, a blast nearby breaks lock, and a train passing an end
-- station is heard. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local T = require("__gwifo__/shared/techtree")
local Parts = require("__gwifo__/shared/parts")

-- `just test-max` also enables the empty marker mod gwifo-test-max, which switches
-- this test to 2000-tube arms and expects the Cosmic Explorer milestone too.
local ARM_TUBES = 220
local EXPECT_DONE = {"gw-milestone-first-detection", "gw-milestone-initial-ligo", "gw-milestone-aplus",
                     "gw-milestone-asharp", "gw-milestone-voyager"}
local EXPECT_NOT_DONE = {"gw-milestone-cosmic-explorer"}
if script.active_mods["gwifo-test-max"] then
  ARM_TUBES = 2000
  EXPECT_DONE[#EXPECT_DONE + 1] = "gw-milestone-cosmic-explorer"
  EXPECT_NOT_DONE = {}
end

local function status()
  local s = remote.call("gwifo", "status")
  local id, v = next(s.vertices)
  return s, v or {}, id
end

local function fail(reason)
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

------------------------------------------------------------------------------
-- The factory's noise
------------------------------------------------------------------------------

-- Generate, clear, and pave an area, so that test entities are not blocked by trees,
-- rocks, cliffs, or water.
local function prepare(area)
  local surface = game.surfaces[1]
  for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
    for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
      surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
    end
  end
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    e.destroy()
  end
  local tiles = {}
  for x = math.floor(area[1][1]), math.floor(area[2][1]) do
    for y = math.floor(area[1][2]), math.floor(area[2][2]) do
      tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}}
    end
  end
  surface.set_tiles(tiles)
end

local function vertex_entity()
  return game.surfaces[1].find_entities_filtered{name = "gw-vertex-chamber"}[1]
end

-- Four electric drills on iron ore beside the east arm, 30 tiles out, inside the
-- demo's substation coverage, each with a chest to fill.
local function place_drills(vx, vy)
  local surface = game.surfaces[1]
  prepare({{vx + 24, vy + 4}, {vx + 46, vy + 12}})
  local placed = 0
  for i = 0, 3 do
    local x, y = vx + 28 + 4 * i, vy + 7
    for dx = -2, 2 do
      for dy = -2, 2 do
        surface.create_entity{name = "iron-ore", position = {x + dx, y + dy}, amount = 100000}
      end
    end
    local drill = surface.create_entity{name = "electric-mining-drill", position = {x, y}, force = "player",
                                        direction = defines.direction.south, raise_built = true}
    if drill then
      surface.create_entity{name = "iron-chest", position = drill.drop_position, force = "player"}
      placed = placed + 1
    end
  end
  return placed
end

-- Four labs where the drills were, researching a technology long enough to outlast
-- the step. Returns how many were placed.
local function place_labs(vx, vy)
  local force = game.forces.player
  local function unlock(tech)
    for _, p in pairs(tech.prerequisites) do
      if not p.researched then unlock(p); p.researched = true end
    end
  end
  local tech = force.technologies["heavy-armor"]
  unlock(tech)
  force.add_research(tech)
  local placed = 0
  for i = 0, 3 do
    local lab = game.surfaces[1].create_entity{name = "lab", position = {vx + 28 + 4 * i, vy + 7},
                                               force = "player", raise_built = true}
    if lab then
      lab.insert{name = "automation-science-pack", count = 100}
      placed = placed + 1
    end
  end
  return placed
end

-- A straight track north of the end of the east arm, and a locomotive with two
-- wagons on it, driven by hand from on_tick.
local function place_train(vx, vy)
  local surface = game.surfaces[1]
  -- Rails sit on a 2-tile grid, centred on odd coordinates.
  local y = 2 * math.floor((vy - 8) / 2) + 1
  local x0 = 2 * math.floor((vx + ARM_TUBES - 120) / 2) + 1
  prepare({{x0 - 4, y - 3}, {x0 + 244, y + 3}})
  for x = x0, x0 + 240, 2 do
    surface.create_entity{name = "straight-rail", position = {x, y}, direction = defines.direction.east,
                          force = "player"}
  end
  local cars = {}
  for i, name in ipairs({"locomotive", "cargo-wagon", "cargo-wagon"}) do
    cars[i] = surface.create_entity{name = name, position = {x0 + 30 - 7 * (i - 1), y}, force = "player",
                                    direction = defines.direction.east}
  end
  if not cars[1] then return nil end
  cars[1].insert{name = "coal", count = 50}
  cars[2].insert{name = "iron-ore", count = 2000}
  local train = cars[1].train
  train.manual_mode = true
  return train
end

local STEP = 600 -- ticks between the environment test's steps

-- Fast-replace every pump chamber named from with one named to (on one arm, if
-- direction is given). Returns how many were replaced, of how many found.
local function swap_pumps(from, to, direction)
  local surface = game.surfaces[1]
  local found = surface.find_entities_filtered{name = from}
  local swapped, n = 0, 0
  for _, e in pairs(found) do
    if not direction or e.direction == direction then
      n = n + 1
      local new = surface.create_entity{name = to, position = e.position, direction = e.direction,
        force = "player", fast_replace = true, spill = false, raise_built = true}
      if new then swapped = swapped + 1 end
    end
  end
  return swapped, n
end

local function start_environment_test()
  local v = vertex_entity()
  storage.env_step, storage.env_tick = 1, game.tick
  storage.vx, storage.vy = v.position.x, v.position.y
  local n = place_drills(storage.vx, storage.vy)
  if n < 4 then return fail("placed only " .. n .. " drills") end
  log("GWTEST placed 4 electric mining drills 30 tiles from the vertex")
end

local function environment_test(t)
  if not storage.env_step or storage.done then return end
  if storage.train and storage.train.valid then storage.train.speed = 0.4 end -- 24 m/s
  if t - storage.env_tick < STEP then return end
  storage.env_tick = t
  local s, v, id = status()
  log(string.format("GWTEST env step %d: range %.4g Mpc, env_seismic %.3g env_newtonian %.3g scatter %.3g, v_rms %.3g m/s, loudest %s, locked %s",
    storage.env_step, v.range or 0, v.env_seismic or 0, v.env_newtonian or 0, v.scatter or 0, v.v_rms or 0,
    tostring(v.top), tostring(v.locked)))

  if storage.env_step == 1 then
    -- The drills are running: the factory terms must have risen and the range fallen.
    if s.env.active < 4 then return fail("drills not running: " .. s.env.active .. " sources active") end
    if not (v.env_newtonian > 10 * (storage.quiet.env_newtonian + 1e-30)) then
      return fail("drills did not raise the factory's Newtonian term")
    end
    if not (v.range < storage.quiet_range * 0.999) then
      return fail(string.format("drills did not cost range: %.4g -> %.4g Mpc", storage.quiet_range, v.range))
    end
    if not (v.top and v.top:find("electric%-drill")) then return fail("loudest source is not the drills: " .. tostring(v.top)) end
    storage.drill_range = v.range
    for _, d in pairs(game.surfaces[1].find_entities_filtered{name = "electric-mining-drill"}) do
      d.destroy{raise_destroy = true}
    end
    local n = place_labs(storage.vx, storage.vy)
    if n < 4 then return fail("placed only " .. n .. " labs") end
    log("GWTEST placed 4 labs 30 tiles from the vertex")
  elseif storage.env_step == 2 then
    -- The labs are researching: they must be heard, with their own spectrum.
    local labs = game.surfaces[1].find_entities_filtered{name = "lab"}
    for _, lab in pairs(labs) do
      if lab.status ~= defines.entity_status.working then return fail("a lab is not working, status " .. tostring(lab.status)) end
    end
    log(string.format("GWTEST labs working, speed bonus %.2f, productivity bonus %.2f", labs[1].speed_bonus, labs[1].productivity_bonus))
    if v.top ~= "lab|lab" then return fail("loudest source is not the labs: " .. tostring(v.top)) end
    if not (v.range < storage.quiet_range * 0.999) then
      return fail(string.format("labs did not cost range: %.4g -> %.4g Mpc", storage.quiet_range, v.range))
    end
    storage.lab_range = v.range
    for _, lab in pairs(labs) do lab.destroy{raise_destroy = true} end
    storage.train = place_train(storage.vx, storage.vy)
    if not storage.train then return fail("could not place the train") end
    log("GWTEST train placed on a track 8 tiles north of the east arm, heading for the end station")
    storage.env_tick = t - STEP + 240 -- 4 s at 24 m/s brings it level with the end station
  elseif storage.env_step == 3 then
    if not v.top or not v.top:find("train") then return fail("the train is not the loudest source: " .. tostring(v.top)) end
    if not (v.range < storage.quiet_range * 0.9) then
      return fail(string.format("a train beside an end station cost under 10%% of range: %.4g Mpc", v.range))
    end
    storage.train_range = v.range
    local rows = remote.call("gwifo", "pem", next(s.vertices))
    if not (rows and #rows >= 2) then return fail("the status panel lists no noise sources") end
    log("GWTEST status panel: " .. serpent.line(rows[2]))
    -- For `just screenshots`: the noise budget with the train beside the end station.
    local plot = remote.call("gwifo", "draw_plot", next(s.vertices))
    if plot then
      pcall(game.take_screenshot, {surface = game.surfaces[plot.surface_index], position = plot.position,
        resolution = {2 * plot.camera_width, 2 * plot.camera_height}, zoom = 2 * plot.zoom,
        path = "gwifo/noise-plot-train.png", show_gui = false})
    end
    storage.train.speed = 0
    storage.train.carriages[1].destroy()
    storage.train = nil
    -- A blast 40 tiles from the vertex: an artillery shell's worth.
    remote.call("gwifo", "blast", 1, storage.vx + 30, storage.vy - 25, 7)
    storage.env_tick = t - STEP + 70 -- look again just after the next update
  elseif storage.env_step == 4 then
    if v.locked or not v.relocking then return fail("a 7 kg blast 40 tiles away did not break lock") end
    log("GWTEST blast broke lock")
    -- Before venting the east arm, bring its roughing carts back: getters cannot pump air.
    local swapped = swap_pumps("gw-pump-neg", "gw-pump-turbo", defines.direction.east)
    log(string.format("GWTEST put %d turbo stations back on the east arm", swapped))
    -- Vent the east arm: take out a tube halfway along it.
    local tube = game.surfaces[1].find_entity("gw-beam-tube", {storage.vx + 3 + 50, storage.vy})
    if not tube then return fail("no tube to vent the arm with") end
    tube.destroy{raise_destroy = true}
    storage.env_tick = t - STEP + 70
  elseif storage.env_step == 5 then
    if v.locked then return fail("still locked with a tube missing") end
    game.surfaces[1].create_entity{name = "gw-beam-tube", position = {storage.vx + 3 + 50, storage.vy},
      force = "player", raise_built = true}
    storage.env_tick = t - STEP + 70
  elseif storage.env_step == 6 then
    local gas = v.gas or {}
    local total = (gas.h2 or 0) + (gas.h2o or 0) + (gas.n2 or 0)
    if v.locked or total < 1e-6 then
      return fail(string.format("rebuilding a tube did not vent the arm: mean %.3g Torr", total))
    end
    log(string.format("GWTEST vented: mean %.3g Torr, mostly air %.3g", total, gas.n2 or 0))
    storage.vent_tries = 0
    -- When the vacuum's forecast says that the arm will be ready, to compare with when it is.
    local wait = 0
    for _, row in ipairs(remote.call("gwifo", "vacuum_outlook", id, true).rows) do
      if row.outlook.state == "never" then return fail("the forecast says that the vented arm will never be ready") end
      if row.outlook.state == "ready" then wait = math.max(wait, row.outlook.seconds) end
    end
    if wait == 0 then return fail("the forecast finds nothing to wait for in a vented arm") end
    storage.forecast = {tick = t, seconds = wait}
  elseif storage.env_step == 7 then
    -- The turbo stations left in the arms rough it down again, and the getters restart.
    if not v.locked then
      storage.vent_tries = storage.vent_tries + 1
      local gas = v.gas or {}
      log(string.format("GWTEST   pumping down: H2 %.3g H2O %.3g air %.3g", gas.h2 or 0, gas.h2o or 0, gas.n2 or 0))
      if storage.vent_tries > 8 then return fail("the arm did not pump down again after venting") end
      return -- try again next step
    end
    if not storage.forecast.seen then return fail("nobody saw the arm become ready") end
    -- The parts: take the squeezer out of the laser's bay, and the detector should lose its
    -- squeezing and say so (scripts/detector/fittings.lua, scripts/detector/laser_bay.lua).
    storage.squeezed_range = v.range
    local taken = remote.call("gwifo", "laser_bay_take", id, "gw-squeezer")
    if taken < 1 then return fail("the demo's laser has no squeezer in its bay") end
    storage.env_tick = t - STEP + 70
  elseif storage.env_step == 8 then
    local missing = false
    for _, key in ipairs(v.notices or {}) do if key == "gw.notice-squeezer" then missing = true end end
    if not missing then return fail("no notice of the missing squeezer: " .. serpent.line(v.notices)) end
    if not (v.range < storage.squeezed_range * 0.99) then
      return fail(string.format("losing the squeezer cost no range: %.4g -> %.4g Mpc", storage.squeezed_range, v.range))
    end
    log(string.format("GWTEST without its squeezer the range fell from %.4g to %.4g Mpc", storage.squeezed_range, v.range))
    -- The plot keeps the curve from before the part came out (scripts/detector/update.lua).
    if not (v.before_range and math.abs(v.before_range - storage.squeezed_range) < 0.05 * storage.squeezed_range) then
      return fail(string.format("the plot kept no curve from before: %s, not %.4g Mpc", tostring(v.before_range),
        storage.squeezed_range))
    end
    -- Take the output mode cleaner out: DC readout goes on, but junk light adds shot noise.
    storage.cleaned_range = v.range
    local vertex = game.surfaces[1].find_entities_filtered{name = "gw-vertex-chamber",
      position = {storage.vx, storage.vy}, radius = 1}[1]
    if not (vertex and vertex.remove_item{name = "gw-output-mode-cleaner", count = 10} > 0) then
      return fail("the demo's vertex chamber has no output mode cleaner")
    end
    storage.env_tick = t - STEP + 70
  elseif storage.env_step == 9 then
    local missing = false
    for _, key in ipairs(v.notices or {}) do if key == "gw.notice-output-mode-cleaner" then missing = true end end
    if not missing then return fail("no notice of the missing output mode cleaner: " .. serpent.line(v.notices)) end
    if not v.locked then return fail("lost lock without the output mode cleaner, which DC readout does not need") end
    if not (v.range < storage.cleaned_range * 0.99) then
      return fail(string.format("junk light cost no range: %.4g -> %.4g Mpc", storage.cleaned_range, v.range))
    end
    log(string.format("GWTEST without its output mode cleaner the range fell from %.4g to %.4g Mpc", storage.cleaned_range, v.range))
    log(string.format("GWTEST PASS (range %.3g -> %.4g Mpc; with drills %.4g Mpc, with labs %.4g Mpc, with a train %.4g Mpc; blast broke lock; relocked %d s after a vent; %d detections)",
      storage.basic_range, storage.quiet_range, storage.drill_range, storage.lab_range, storage.train_range,
      storage.vent_tries * STEP / 60 + 10, s.detections))
    storage.done = true
  end
  storage.env_step = storage.env_step + 1
end

-- See when a vented arm is ready, each second, and hold the forecast to it.
local function check_forecast(tick)
  local f = storage.forecast
  if not f or f.seen or tick % 60 ~= 30 then return end
  local id = next(remote.call("gwifo", "status").vertices)
  for _, row in ipairs(remote.call("gwifo", "vacuum_outlook", id).rows) do if row.total > 1e-6 then return end end
  f.seen = (tick - f.tick) / 60
  log(string.format("GWTEST the vented arm was ready after %.0f s; the forecast said %.0f s", f.seen, f.seconds))
  if math.abs(f.seen - f.seconds) > math.max(3, 0.15 * f.seen) then fail("the vacuum's forecast was wrong") end
end

script.on_event(defines.events.on_tick, function(e)
  if not storage.done then check_forecast(e.tick) end
  if storage.done then return end
  local t = e.tick
  local force = game.forces.player
  if t == 1 then
    game.speed = 8 -- only matters in `just screenshots`, which renders in real time
  elseif t == 5 then
    for _, n in ipairs({24, 200, 2000}) do
      for _, entry in ipairs(remote.call("gwifo", "kit_contents", n)) do
        if not prototypes.item[entry[1]] then return fail("kit item does not exist: " .. entry[1]) end
        if entry[2] < 1 then return fail("kit has no " .. entry[1]) end
      end
    end
    log("GWTEST kit items exist")
  elseif t == 7 then
    -- The art gallery, far from the demo: every part placed, and all of it removed.
    local g = remote.call("gwifo", "gallery_build", 1, -400, -400)
    if g.blocked then return fail("gallery blocked by " .. g.blocked) end
    if #g.failed > 0 then return fail("gallery could not place " .. table.concat(g.failed, "; ")) end
    -- Every placed part with art of its own is in the gallery (AGENTS.md, conventions).
    local with_art = {}
    for _, part in ipairs(Parts.list) do
      if part.graphics and Parts.is_placed(part) then
        if not g.names[part.name] then return fail("the gallery has no " .. part.name .. ", which has art of its own") end
        with_art[#with_art + 1] = part.name
      end
    end
    log("GWTEST gallery has the parts with art: " .. table.concat(with_art, ", "))
    local removed = remote.call("gwifo", "gallery_clear")
    if removed ~= g.entities then return fail("gallery clear removed " .. removed .. " of " .. g.entities) end
    log("GWTEST gallery built " .. g.entities .. " entities and " .. g.renders .. " labels, sprites and lights")
  elseif t == 10 then
    local id = remote.call("gwifo", "build_demo", 1, 100.3, 100.7, ARM_TUBES)
    log("GWTEST built vertex " .. tostring(id))
    local vertex = vertex_entity()
    storage.vx0, storage.vy0 = vertex.position.x, vertex.position.y
    -- The detector part of the test wants a quiet site: no biter nests shaking the ground.
    local n = 0
    for _, e in pairs(game.surfaces[1].find_entities_filtered{force = "enemy"}) do
      e.destroy()
      n = n + 1
    end
    log("GWTEST removed " .. n .. " enemy entities for a quiet site")
    -- Beam tubes only run straight: a corner or a T is refused when built.
    local surface = game.surfaces[1]
    local function tube(x, y)
      surface.create_entity{name = "gw-beam-tube", position = {x, y}, force = "player", raise_built = true}
      return surface.find_entity("gw-beam-tube", {x, y}) ~= nil
    end
    local X, Y = -300.5, -300.5
    surface.request_to_generate_chunks({X, Y}, 1)
    surface.force_generate_chunk_requests()
    surface.build_checkerboard{{X - 5, Y - 5}, {X + 5, Y + 5}}
    for _, e in pairs(surface.find_entities{{X - 5, Y - 5}, {X + 5, Y + 5}}) do
      if e.type ~= "character" then e.destroy() end
    end
    if not (tube(X, Y) and tube(X + 1, Y) and tube(X + 2, Y)) then return fail("a straight beam tube was refused") end
    if tube(X + 1, Y + 1) then return fail("a T in the beam tubes was allowed") end
    if tube(X + 2, Y - 1) then return fail("a corner in the beam tubes was allowed") end
    if tube(X + 3, Y + 1) and tube(X + 3, Y) then return fail("a corner next to a beam tube was allowed") end
    if not tube(X + 3, Y + 2) then return fail("a tube continuing a straight line was refused") end
    log("GWTEST kinked beam tubes are refused")
  elseif t > 10 and t % 600 == 0 then
    local s, v = status()
    log(string.format("GWTEST t=%d locked=%s pressure=%.2e range=%s Mpc rate=%s limit=%s arm=%s W detections=%d",
      t, tostring(v.locked), v.pressure or -1, tostring(v.range), tostring(v.rate), tostring(v.limit),
      tostring(v.arm_power), s.detections))
    log(string.format("GWTEST   env: %d sources, %d running; v_rms %s m/s; loudest %s; env_seismic %s env_newtonian %s",
      s.env.sources, s.env.active, tostring(v.v_rms), tostring(v.top), tostring(v.env_seismic), tostring(v.env_newtonian)))
  end

  if t == 130 then
    -- The demo is built with its vacuum established: two updates in, it is already
    -- below the lock limit everywhere, without pumping down from air.
    local _, v = status()
    local g, c = v.gas or {}, v.chamber or {}
    local arm = (g.h2 or 1) + (g.h2o or 1) + (g.n2 or 1)
    local chamber = (c.h2 or 1) + (c.h2o or 1) + (c.n2 or 1)
    log(string.format("GWTEST demo vacuum at build: arms %.3g Torr, chambers %.3g Torr, locked %s",
      arm, chamber, tostring(v.locked)))
    if not (arm < 1e-6 and chamber < 1e-6) then return fail("the demo was not built with its vacuum established") end
    -- A character can stand under a beam tube, but not in a pump chamber; a car fits under neither.
    local surface = game.surfaces[1]
    local tube = surface.find_entities_filtered{name = "gw-beam-tube", position = {storage.vx0 + 6, storage.vy0}, radius = 3}[1]
    local pump = surface.find_entities_filtered{name = "gw-pump-turbo", limit = 1}[1]
    if not (tube and pump) then return fail("no tube or pump to walk under") end
    if not surface.can_place_entity{name = "character", position = tube.position, force = "player"} then
      return fail("a character cannot walk under a beam tube")
    end
    if surface.can_place_entity{name = "character", position = pump.position, force = "player"} then
      return fail("a character can walk through a pump chamber")
    end
    if surface.can_place_entity{name = "car", position = tube.position, force = "player"} then
      return fail("a car can drive under a beam tube")
    end
    log("GWTEST characters walk under beam tubes, but not through pump chambers; cars do neither")
  end
  if t == 1200 then
    local _, v, id = status()
    local vac = remote.call("gwifo", "vacuum", id)
    if not vac then return fail("no vacuum state") end
    local pump_min, far_max = math.huge, 0
    for _, pm in pairs(vac.pumps) do pump_min = math.min(pump_min, pm.pressure) end
    for i, x in ipairs(vac.profile.x) do
      if math.abs(x) > 0.1 then far_max = math.max(far_max, vac.profile.total[i]) end
    end
    if not (far_max > pump_min) then
      return fail(string.format("no pressure well round the pumps: %.3g at a pump, %.3g at most", pump_min, far_max))
    end
    -- What the vacuum panels show: a pump chamber, and the tubes of the east arm.
    local pump_unit
    for u, pm in pairs(vac.pumps) do
      if pm.name == "gw-pump-turbo" and pm.dir and (not pump_unit or u < pump_unit) then pump_unit = u end
    end
    local pinfo = remote.call("gwifo", "vacuum_info", pump_unit)
    if not (pinfo and pinfo.sealed and pinfo.is_pump and pinfo.status == "pumping") then
      return fail("pump panel: " .. serpent.line(pinfo))
    end
    if not ((pinfo.speed.n2 or 0) > 0 and (pinfo.speed.h2 or 0) > 0) then return fail("pump panel shows no pump speed") end
    if not (pinfo.pump_in or pinfo.pump_out) then return fail("pump panel finds no neighbouring pumps") end
    -- The demo's arm tubes, not the loose ones from the kink test.
    local tubes = game.surfaces[1].find_entities_filtered{name = "gw-beam-tube",
      area = {{storage.vx0 - 5, storage.vy0 - 2}, {storage.vx0 + ARM_TUBES + 10, storage.vy0 + ARM_TUBES + 10}}}
    local high, sealed = 0, 0
    for _, e in pairs(tubes) do
      local info = remote.call("gwifo", "vacuum_info", e.unit_number)
      if info and info.sealed then
        sealed = sealed + 1
        if info.total > high then high = info.total end
      end
    end
    if sealed ~= #tubes then return fail(string.format("only %d of %d tubes have a vacuum panel", sealed, #tubes)) end
    if not (high > pinfo.total) then return fail("no tube is at higher pressure than a pump chamber") end
    log(string.format("GWTEST vacuum panels: pump at %.3g Torr (%s, %.0f L/s of air, %s and %s tiles to the next pumps), tubes up to %.3g Torr",
      pinfo.total, pinfo.status, pinfo.speed.n2, tostring(pinfo.pump_in), tostring(pinfo.pump_out), high))
    log(string.format("GWTEST vacuum: %d cells, H2 %.3g H2O %.3g air %.3g Torr; %.3g at a pump, up to %.3g between; chambers %.3g",
      vac.cells, v.gas.h2, v.gas.h2o, v.gas.n2, pump_min, far_max,
      vac.chamber.h2 + vac.chamber.h2o + vac.chamber.n2))
  elseif t == 6000 then
    local s, v = status()
    if not v.locked then return fail("demo not locked after 100 s") end
    if s.detections > 0 then return fail("a detector below 10 Mpc detected something") end
    if (v.basic or 0) < 1 or (v.intermediate or 0) > 0 then
      return fail(string.format("before research: %s basic, %s intermediate strain data", tostring(v.basic), tostring(v.intermediate)))
    end
    storage.basic_range = v.range
    -- A new game shows only the prologue (era 0): each era is out of sight until the
    -- technology before it is researched (techtree.md, "Occlusion and reveals").
    local function shown(name) return force.technologies[name].enabled end
    if not shown("gw-general-relativity") then return fail("the prologue is hidden") end
    for _, name in ipairs({"gw-interferometry", "gw-observatory-proposals", "gw-cryopumps", "gw-milestone-initial-ligo"}) do
      if shown(name) then return fail(name .. " is visible in a new game") end
    end
    storage.h2_turbo = v.gas.h2
    remote.call("gwifo", "research_all", "player")
    for _, name in ipairs({"gw-interferometry", "gw-observatory-proposals", "gw-cryopumps", "gw-milestone-initial-ligo",
                           "gw-kagra-interferometer", "gw-milestone-cosmic-explorer"}) do
      if not shown(name) then return fail("researching everything did not reveal " .. name) end
    end
    log("GWTEST researched every technology, which revealed every era")
    -- Swap the turbo stations for getter pumps, as LIGO stops its noisy pumps once
    -- the tubes are down. The pump tees' gate valves keep the vacuum.
    local swapped, n = swap_pumps("gw-pump-turbo", "gw-pump-neg")
    log(string.format("GWTEST swapped %d of %d turbo stations for getter pumps", swapped, n))
    if swapped < n then return fail("could not fast-replace the turbo stations") end
  elseif t == 6600 then
    local _, v, id = status()
    local vac = remote.call("gwifo", "vacuum", id)
    local neg, running = 0, 0
    for _, pm in pairs(vac.pumps) do
      if pm.name == "gw-pump-neg" then
        neg = neg + 1
        if pm.running then running = running + 1 end
      end
    end
    log(string.format("GWTEST getters: %d of %d pumping; H2 %.3g -> %.3g Torr, H2O %.3g", running, neg,
      storage.h2_turbo, v.gas.h2, v.gas.h2o))
    if neg == 0 or running < neg then return fail("getter pumps are not all pumping") end
    if not (v.gas.h2 < storage.h2_turbo) then return fail("getter pumps did not lower the hydrogen") end
  elseif t == 7800 then
    local s, v, id = status()
    if not v.locked then return fail("lost lock after research") end
    -- Above 300 Mpc, detections write cosmological strain data in place of intermediate.
    local tier = v.range >= 300 and "cosmological" or "intermediate"
    if (v[tier] or 0) < 1 then return fail("detections wrote no " .. tier .. " strain data") end
    if v.basic_rate > 0 then return fail("a sensitive detector still writes basic strain data") end
    log(string.format("GWTEST strain data: %d basic before research, %d intermediate and %d cosmological after",
      v.basic, v.intermediate or 0, v.cosmological or 0))
    if not (v.range > storage.basic_range * 1000) then
      return fail(string.format("range did not rise enough: %.3g -> %.3g Mpc", storage.basic_range, v.range))
    end
    for _, name in ipairs(EXPECT_DONE) do
      if not force.technologies[name].researched then return fail(name .. " did not complete") end
    end
    for _, name in ipairs(EXPECT_NOT_DONE) do
      if force.technologies[name].researched then return fail(name .. " completed too early") end
    end
    -- The observatory's statistics (scripts/stats.lua) counted the strain data and the
    -- detections, read the detector's range, and draw a graph of each.
    local obs = remote.call("gwifo", "observatory_stats", force.index)
    local strain_total, det_total = 0, 0
    for _, n in pairs(obs.strain.series) do strain_total = strain_total + n end
    for _, n in pairs(obs.detections.series) do det_total = det_total + n end
    if strain_total < 1 then return fail("the observatory statistics counted no strain data") end
    if det_total ~= s.detections then
      return fail(string.format("the observatory statistics counted %d detections of %d", det_total, s.detections))
    end
    local range_now = obs.range.series[tostring(id)] or 0
    if math.abs(range_now - v.range) > 0.05 * v.range then
      return fail(string.format("the observatory statistics read a range of %.4g Mpc, not %.4g", range_now, v.range))
    end
    -- Strain data and range come every few seconds, so each draws a line over the last ten
    -- minutes; detections may be too few to join up.
    for _, kind in ipairs({"strain", "range"}) do
      if obs[kind].segments < 10 then
        return fail("the observatory graph of " .. kind .. " drew only " .. obs[kind].segments .. " segments")
      end
    end
    log(string.format("GWTEST observatory statistics: %d strain data, %d detections, range %.4g Mpc; graphs of %d, %d and %d segments",
      strain_total, det_total, range_now, obs.strain.segments, obs.detections.segments, obs.range.segments))
    local plot = remote.call("gwifo", "draw_plot", id)
    if not (plot and plot.objects > 50) then return fail("noise plot did not draw") end
    log(string.format("GWTEST plot: %d render objects on surface %d", plot.objects, plot.surface_index))
    log(string.format("GWTEST detector OK (range %.3g -> %.4g Mpc, %d detections)", storage.basic_range, v.range, s.detections))
    storage.quiet_range = v.range
    storage.quiet = {env_seismic = v.env_seismic, env_newtonian = v.env_newtonian, scatter = v.scatter}
    -- Screenshots for `just screenshots`. Headless runs cannot render, so ignore failures.
    local plot_surface = game.surfaces[plot.surface_index]
    -- The README copy is the panel camera's exact frame at twice the size, so nothing is cropped.
    pcall(game.take_screenshot, {surface = plot_surface, position = plot.position,
      resolution = {2 * plot.camera_width, 2 * plot.camera_height}, zoom = 2 * plot.zoom,
      path = "gwifo/noise-plot.png", show_gui = false})
    -- Exactly what the panel's camera element shows: same size and zoom.
    pcall(game.take_screenshot, {surface = plot_surface, position = plot.position,
      resolution = {plot.camera_width, plot.camera_height}, zoom = plot.zoom,
      path = "gwifo/noise-plot-camera.png", show_gui = false})
    local vertex = game.surfaces[1].find_entities_filtered{name = "gw-vertex-chamber"}[1]
    if vertex then
      local vx, vy = vertex.position.x, vertex.position.y
      -- The corner and the first stretch of both arms.
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + 30, y = vy + 18},
        resolution = {1600, 1000}, zoom = 0.4, path = "gwifo/demo-site.png", show_gui = false,
        daytime = 0})
      -- The corner station, with the laser, recorder, and the start of both arms.
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + 3, y = vy + 2},
        resolution = {1600, 1000}, zoom = 1.6, path = "gwifo/vertex.png", show_gui = false,
        daytime = 0})
      -- The same at midnight, for the chamber's lights and the arm lamps.
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + 3, y = vy + 2},
        resolution = {1600, 1000}, zoom = 1.6, path = "gwifo/vertex-night.png", show_gui = false,
        daytime = 0.5})
      -- The end of the east arm.
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + ARM_TUBES - 4, y = vy + 1},
        resolution = {1600, 1000}, zoom = 1.6, path = "gwifo/end-station.png", show_gui = false,
        daytime = 0})
    end
    start_environment_test()
  end
  environment_test(t)
end)

-- A graphics run has a player, and freeplay would play its intro, which waits for Tab.
script.on_init(function()
  if remote.interfaces["freeplay"] then
    remote.call("freeplay", "set_skip_intro", true)
    remote.call("freeplay", "set_disable_crashsite", true)
  end
end)
