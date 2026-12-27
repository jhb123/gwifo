-- Headless test of the KAGRA track (scripts/detector/underground.lua, cryogenics.lua). Used
-- by `just test-kagra`; never install it in a real game. Builds a KAGRA-type detector in
-- tunnel and checks that it is KAGRA-type and quieter underground, that it floods without
-- its drainage, that its test masses cool within the heat budget, that bKAGRA and iKAGRA
-- gate its lock, that fused silica cannot be cold and silicon can, that problems name their station, that an earthquake damages its towers
-- until they are swapped for sound ones, that a beam tube waits for underground arms before it
-- may stand on tunnel, and that tubes on tunnel are buried and dug up with it. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local function fail(reason)
  if storage.done then return end
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function status()
  return remote.call("gwifo", "status").vertices[storage.unit] or {}
end

local function has(list, key)
  for _, k in ipairs(list or {}) do if k == key then return true end end
  return false
end

local function tech(name, on) game.forces.player.technologies[name].researched = on end

local function find(name, area)
  return game.surfaces[1].find_entities_filtered{name = name, area = area or {{-8, 3992}, {80, 4080}}}
end

local STATIONS = {"gw-cryogenic-vertex-chamber", "gw-cryogenic-end-station"}

-- The east end station, or with `south` the south one.
local function end_station(south)
  for _, e in pairs(find("gw-cryogenic-end-station")) do
    if (math.abs(e.position.y - 4000.5) < 0.1) ~= (south or false) then return e end
  end
end

local TESTS = {
  [5] = function()
    local mgs = game.surfaces[1].map_gen_settings
    if mgs.autoplace_controls and mgs.autoplace_controls["enemy-base"] then
      mgs.autoplace_controls["enemy-base"].size = 0
      game.surfaces[1].map_gen_settings = mgs
    end
    for _, e in pairs(game.surfaces[1].find_entities_filtered{force = "enemy"}) do e.destroy() end
    remote.call("gwifo", "research_all")
    -- One would damage a tower in the middle of another check.
    remote.call("gwifo", "stop_random_earthquakes")
    storage.unit = remote.call("gwifo", "build_demo", 1, 0, 4000, 24, {kagra = true})
    if not storage.unit then return fail("the KAGRA-type demo was not built") end
    -- A warm detector on the same site, turned half round so that its arms run west and
    -- north: with the cold one it makes a xylophone (3.4).
    storage.warm = remote.call("gwifo", "build_demo", 1, -15, 3985, 24, {flip = true})
    if not storage.warm then return fail("the second detector was not built") end
  end,
  [300] = function()
    local s = status()
    log("GWTEST built: " .. serpent.line({kagra = s.kagra, tunnel = s.tunnel, drainage = s.drainage, ground = s.ground,
      nn = s.nn, problems = s.problem_keys, notices = s.notices, cryo = s.cryo, mass = s.mass}))
    if not s.kagra then
      local where = {}
      for _, n in ipairs({"gw-vertex-chamber", "gw-end-station", STATIONS[1], STATIONS[2]}) do
        for _, e in pairs(find(n)) do
          local inv = e.get_inventory(defines.inventory.chest)
          where[#where + 1] = {n, e.position, inv and inv.get_contents()}
        end
      end
      return fail("the demo is not KAGRA-type: " .. serpent.line(where))
    end
    if s.tunnel < 100 then return fail("too little tunnel under the demo: " .. s.tunnel) end
    -- Its arms are buried: every tube on the tunnel is a buried tube, drawn as terrain.
    local buried, open = #find("gw-tunnel-tube"), #find("gw-beam-tube")
    if open > 0 or buried < 40 then
      return fail("the arms on tunnel are not buried: " .. buried .. " buried, " .. open .. " open")
    end
    storage.buried = buried
    -- Its pumps are below ground too: the pump chambers on the tunnel are buried twins, and
    -- they and the drainage pumps show only their ground art.
    local open_pumps, buried_pumps = #find("gw-pump-turbo"), #find("gw-pump-turbo-buried")
    if open_pumps > 0 or buried_pumps < 2 then
      return fail("the pumps on tunnel are not buried: " .. buried_pumps .. " buried, " .. open_pumps .. " open")
    end
    for _, name in ipairs({"gw-pump-turbo-buried", "gw-drainage-pump"}) do
      for _, e in pairs(find(name)) do
        if not remote.call("gwifo", "has_ground_art", e.unit_number) then
          return fail(name .. " at " .. serpent.line(e.position) .. " has nothing drawn on the ground")
        end
        if e.prototype.collision_mask.layers.player then return fail(name .. " blocks the player") end
      end
    end
    if s.ground > 0.01 * 0.1 + 1e-12 then return fail("the ground is no quieter underground: " .. s.ground) end
    if s.mass > 40 then return fail("sapphire did not cap the test mass: " .. s.mass) end
    if not s.cryo then return fail("the test masses are not being cooled: " .. serpent.line(s.notices)) end
    if #s.notices > 0 then
      local why = {}
      for _, c in pairs(find(STATIONS)) do
        local pipes = {}
        for _, e in pairs(game.surfaces[1].find_entities_filtered{name = "pipe", area = {{c.position.x - 3.2, c.position.y - 3.2}, {c.position.x + 3.2, c.position.y + 3.2}}}) do
          local f = e.get_fluid(1)
          pipes[#pipes + 1] = f and (f.name .. ":" .. f.amount) or "empty"
        end
        local plant = game.surfaces[1].find_entities_filtered{name = "gw-cryo-plant", position = c.position}[1]
        why[#why + 1] = {pos = c.position, plant = plant and {plant.energy, plant.electric_buffer_size}, pipes = pipes}
      end
      return fail("parts missing: " .. serpent.line(s.notices) .. " " .. serpent.line(why))
    end
    storage.t0 = s.cryo.temperature
  end,
  [2400] = function()
    local s = status()
    log("GWTEST cooled: " .. serpent.line({cryo = s.cryo, locked = s.locked, range = s.range, laser = s.laser_watts,
      problems = s.problem_keys}))
    if not (s.cryo.temperature < storage.t0 - 50) then
      return fail("the test masses did not cool: " .. storage.t0 .. " to " .. s.cryo.temperature)
    end
    if not s.cryo.capped then return fail("K.13 did not cap the laser power to the heat budget") end
    if not s.locked then return fail("the cold detector is out of lock: " .. serpent.line(s.problem_keys)) end
    local w = remote.call("gwifo", "status").vertices[storage.warm] or {}
    log("GWTEST xylophone: " .. serpent.line({cold = {s.xylophone, s.range}, warm = {w.locked, w.xylophone, w.range, w.problem_keys}}))
    if not (s.xylophone and w.xylophone) then return fail("the two detectors on one site are no xylophone") end
    if not (s.range > s.xylophone and s.range > w.xylophone) then return fail("the xylophone's range is no better than its parts") end
    storage.cold_range = s.range
    -- Without bKAGRA it cannot hold lock with cold masses.
    tech("gw-bkagra", false)
  end,
  [2500] = function()
    local s = status()
    if not has(s.problem_keys, "gw.problem-bkagra") then return fail("bKAGRA does not gate a cold lock") end
    tech("gw-bkagra", true)
    tech("gw-ikagra", false)
  end,
  [2600] = function()
    local s = status()
    if not has(s.problem_keys, "gw.problem-ikagra") then return fail("iKAGRA does not gate the lock") end
    tech("gw-ikagra", true)
    -- Take out the drainage pumps: the tunnel floods.
    storage.pumps = {}
    for _, p in pairs(find("gw-drainage-pump")) do
      storage.pumps[#storage.pumps + 1] = p.position
      p.destroy{raise_destroy = true}
    end
  end,
  [2700] = function()
    local s = status()
    if not has(s.problem_keys, "gw.problem-drainage") then return fail("the tunnel did not flood without drainage") end
    for _, pos in ipairs(storage.pumps) do
      game.surfaces[1].create_entity{name = "gw-drainage-pump", position = pos, force = "player", raise_built = true}
    end
  end,
  [2900] = function()
    local s = status()
    if has(s.problem_keys, "gw.problem-drainage") then return fail("the tunnel still floods with its pumps back") end
    -- An earthquake.
    remote.call("gwifo", "event", "player", "earthquake")
  end,
  [3000] = function()
    local s = status()
    if s.locked then return fail("the earthquake did not knock the detector out of lock") end
    if not has(s.problem_keys, "gw.problem-tower-damaged") then return fail("the earthquake did not damage a tower") end
    -- Swap each damaged tower for a sound one.
    local swapped = 0
    for _, st in pairs(find(STATIONS)) do
      local n = st.get_item_count("gw-type-a-tower-damaged")
      if n > 0 then
        st.remove_item{name = "gw-type-a-tower-damaged", count = n}
        st.insert{name = "gw-type-a-tower", count = n}
        swapped = swapped + n
      end
    end
    if swapped == 0 then return fail("the earthquake left no damaged tower in a station") end
  end,
  [3100] = function()
    local s = status()
    if has(s.problem_keys, "gw.problem-tower-damaged") then return fail("repaired towers still count as damaged") end
    local stats = remote.call("gwifo", "tech_stats", "player")
    if not ((stats.kagra_range or 0) > 0) then return fail("no KAGRA range was recorded for MK.2") end
    -- Fused silica cannot be cold.
    local es = end_station(true)
    es.remove_item{name = "gw-sapphire-test-mass", count = 1}
    es.insert{name = "gw-fused-silica-test-mass", count = 1}
  end,
  [3200] = function()
    local s = status()
    if not has(s.notices, "gw.notice-cold-test-mass") then return fail("fused silica was allowed to be cold") end
    if s.temperature < 300 then return fail("the masses stayed cold with fused silica: " .. s.temperature) end
    -- A beam tube on tunnel waits for underground arms.
    tech("gw-underground-arms", false)
    tech("gw-underground-siting", false)
    local pos = {40.5, 4010.5}
    game.surfaces[1].set_tiles({{name = "gw-tunnel", position = pos}})
    local t = game.surfaces[1].create_entity{name = "gw-beam-tube", position = pos, force = "player", raise_built = true}
    if (t and t.valid) or #find("gw-tunnel-tube", {{40, 4010}, {41, 4011}}) > 0 then
      return fail("a beam tube stood on tunnel before underground arms")
    end
    tech("gw-underground-arms", true)
    game.surfaces[1].create_entity{name = "gw-beam-tube", position = pos, force = "player", raise_built = true}
    local here = find("gw-tunnel-tube", {{40, 4010}, {41, 4011}})[1]
    if not here then return fail("a beam tube on tunnel after underground arms was refused or not buried") end
    -- Taking up the tunnel digs the tube out again, and laying it buries it again.
    game.surfaces[1].set_tiles({{name = "grass-1", position = pos}}, true, false, true, true)
    if not find("gw-beam-tube", {{40, 4010}, {41, 4011}})[1] then return fail("a tube stayed buried with its tunnel gone") end
    game.surfaces[1].set_tiles({{name = "gw-tunnel", position = pos}}, true, false, true, true)
    if not find("gw-tunnel-tube", {{40, 4010}, {41, 4011}})[1] then return fail("new tunnel did not bury the tube on it") end
    -- Mining a buried tube gives back a beam tube.
    local inv = game.create_inventory(4)
    find("gw-tunnel-tube", {{40, 4010}, {41, 4011}})[1].mine{inventory = inv, force = true, raise_destroyed = true}
    if inv.get_item_count("gw-beam-tube") ~= 1 then return fail("mining a buried tube did not give back a beam tube") end
    inv.destroy()
    -- Point absorbers (2.21): optics put in with no cleanroom against the chamber.
    local es = end_station(true)
    es.remove_item{name = "gw-fused-silica-test-mass", count = 1}
    es.insert{name = "gw-sapphire-test-mass", count = 1}
  end,
  [3300] = function()
    local s = status()
    if not has(s.notices, "gw.notice-point-absorbers") then return fail("optics put in without a cleanroom are clean") end
    -- Put them in again with a cleanroom against the chamber.
    local es = end_station(true)
    local c, placed = es.position, nil
    -- Against its west side, off the paving: clear and pave the ground there first.
    local pos = {c.x - 4, c.y}
    local area = {{pos[1] - 1.5, pos[2] - 1.5}, {pos[1] + 1.5, pos[2] + 1.5}}
    for _, e in pairs(game.surfaces[1].find_entities_filtered{area = area}) do
      if e.type ~= "character" then e.destroy() end
    end
    local tiles = {}
    for x = math.floor(area[1][1]), math.ceil(area[2][1]) do
      for y = math.floor(area[1][2]), math.ceil(area[2][2]) do tiles[#tiles + 1] = {name = "gw-tunnel", position = {x, y}} end
    end
    game.surfaces[1].set_tiles(tiles)
    placed = game.surfaces[1].create_entity{name = "gw-cleanroom", position = pos, force = "player", raise_built = true}
    if not placed then return fail("no room for a cleanroom") end
    es.remove_item{name = "gw-sapphire-test-mass", count = 1}
    es.insert{name = "gw-fused-silica-test-mass", count = 1}
  end,
  [3400] = function()
    local s = status()
    if has(s.notices, "gw.notice-point-absorbers") then return fail("optics put in with a cleanroom still carry point absorbers") end
    -- Silicon is a test mass like the others.
    local es = end_station(true)
    es.remove_item{name = "gw-fused-silica-test-mass", count = 1}
    es.insert{name = "gw-silicon-test-mass", count = 1}
  end,
  [3500] = function()
    local s = status()
    if has(s.problem_keys, "gw.problem-test-mass") then return fail("a silicon test mass counts as none") end
    if has(s.notices, "gw.notice-cold-test-mass") or has(s.notices, "gw.notice-fused-silica-test-mass") then
      return fail("a silicon test mass is not taken for a cold, low-loss one")
    end
    if has(s.notices, "gw.notice-point-absorbers") then return fail("silicon put in with a cleanroom carries point absorbers") end
    -- Empty the station: each problem must name it, and only it.
    local es = end_station(true)
    storage.taken = {}
    for _, name in ipairs({"gw-seismic-isolation-stack", "gw-cryocooler"}) do
      storage.taken[name] = es.remove_item{name = name, count = 100}
      if storage.taken[name] < 1 then return fail("the end station held no " .. name) end
    end
  end,
  [3600] = function()
    local s, es = status(), end_station(true)
    local function named(list, key)
      for _, m in ipairs(list or {}) do if m[1] == key then return serpent.line(m) end end
      return "none"
    end
    local south = {"gw.chamber-end", "south"}
    for _, want in ipairs({
      {s.problems_full, {"gw.problem-isolation", {"", south}}},
      {s.notices_full, {"gw.notice-cryocooler", {"", {"gw.cooler-none", south}}}},
    }) do
      local got = named(want[1], want[2][1])
      if got ~= serpent.line(want[2]) then return fail("the south end station's problem reads " .. got) end
    end
    for name, n in pairs(storage.taken) do es.insert{name = name, count = n} end
    es.remove_item{name = "gw-silicon-test-mass", count = 1}
  end,
  [3700] = function()
    local s = status()
    local found
    for _, m in ipairs(s.problems_full) do if m[1] == "gw.problem-test-mass" then found = m[2] end end
    if found ~= "south" then return fail("the end station with no test mass is reported as " .. tostring(found)) end
    -- /gw-demo-kagra: forget every gravitational-wave technology, then build the KAGRA demo,
    -- which researches the KAGRA track and what it needs, and nothing more.
    for name, t in pairs(game.forces.player.technologies) do
      if name:find("^gw%-") then t.researched = false end
    end
    storage.kagra_demo = remote.call("gwifo", "build_kagra_demo", 1, 150, 4000, 24)
    if not storage.kagra_demo then return fail("/gw-demo-kagra built nothing") end
    local techs = game.forces.player.technologies
    if not techs["gw-kagra-upgrades"].researched then return fail("/gw-demo-kagra left the KAGRA track unresearched") end
    if techs["gw-km-filter-cavity"].researched then return fail("/gw-demo-kagra researched the third generation") end
  end,
  [5900] = function()
    local s = remote.call("gwifo", "status").vertices[storage.kagra_demo] or {}
    log("GWTEST KAGRA demo: " .. serpent.line({locked = s.locked, kagra = s.kagra, cryo = s.cryo, range = s.range,
      problems = s.problem_keys, notices = s.notices}))
    if not s.kagra then return fail("/gw-demo-kagra did not build a KAGRA-type detector") end
    if not s.locked then return fail("/gw-demo-kagra's detector did not lock: " .. serpent.line(s.problem_keys)) end
    log(string.format("GWTEST PASS (KAGRA-type underground, cooled from %.0f K within the heat budget, %.1f Mpc as "
      .. "a xylophone; drainage, iKAGRA, bKAGRA, earthquakes, fused silica, silicon, station names, point absorbers and tube rules hold; "
      .. "/gw-demo-kagra locks at %.1f Mpc)", storage.t0, storage.cold_range, s.range))
    storage.done = true
  end,
}

script.on_event(defines.events.on_tick, function(event)
  if storage.done then return end
  local test = TESTS[event.tick]
  if test then
    local ok, err = pcall(test)
    if not ok then fail(tostring(err)) end
  end
end)
