-- Headless test of the tech tree at run time and of /gw-next (scripts/sequence.lua). Used
-- by `just test-sequence`; never install it in a real game. Checks that a new game shows
-- only the prologue, that each era appears when the technology before it is researched,
-- that KAGRA's technologies complete the ones they converge with, that /gw-next walks the
-- whole tree and /gw-next reset forgets it, that /gw-event reaches the milestones that need
-- events from play, and that every part can be laid out. Logs "GWTEST PASS" or
-- "GWTEST FAIL: <reason>".

local function fail(reason)
  if storage.done then return end
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function techs() return remote.call("gwifo", "techs", "player") end
local function next_(arg) return remote.call("gwifo", "sequence", "player", arg) end
local function event(arg) return remote.call("gwifo", "event", "player", arg) end

-- Research everything a technology needs, but not the technology.
local function unlock(name)
  local function walk(tech)
    for _, p in pairs(tech.prerequisites) do
      if not p.researched then walk(p) p.researched = true end
    end
  end
  walk(game.forces.player.technologies[name])
end

local TESTS = {
  [5] = function()
    local t = techs()
    if not t["gw-general-relativity"].enabled then return fail("the prologue is hidden") end
    for _, name in ipairs({"gw-interferometry", "gw-observatory-proposals", "gw-cryopumps", "gw-tama300"}) do
      if t[name].enabled then return fail(name .. " is visible in a new game") end
    end
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    storage.total = n
    log("GWTEST a new game shows the prologue only, of " .. n .. " technologies")
  end,
  [10] = function()
    local lines = next_("1.9")
    local t = techs()
    if not t["gw-observatory-proposals"].researched then return fail("/gw-next 1.9 did not research the proposals") end
    if not t["gw-general-relativity"].researched then return fail("/gw-next 1.9 skipped a prerequisite") end
    for _, name in ipairs({"gw-interferometry", "gw-cryopumps", "gw-milestone-initial-ligo", "gw-tama300"}) do
      if not t[name].enabled then return fail("the proposals did not reveal " .. name) end
    end
    log("GWTEST /gw-next 1.9 took " .. #lines .. " lines and revealed eras 2, 3 and K")
  end,
  [20] = function()
    next_("K.7")
    if not techs()["gw-underground-siting"].researched then return fail("K.7 did not complete gw-underground-siting") end
    log("GWTEST the KAGRA track completes the technologies it converges with")
  end,
  [30] = function()
    next_("1000")
    local t, left = techs(), {}
    for name, s in pairs(t) do if not s.researched then left[#left + 1] = name end end
    if #left > 0 then return fail("/gw-next left " .. table.concat(left, ", ")) end
    local done = next_("")
    if #done ~= 1 then return fail("/gw-next past the end said " .. #done .. " things") end
    log("GWTEST /gw-next researched all " .. storage.total .. " technologies and milestones")
  end,
  [40] = function()
    next_("reset")
    local t = techs()
    for name, s in pairs(t) do if s.researched then return fail("reset left " .. name) end end
    if t["gw-interferometry"].enabled then return fail("reset did not hide era 1") end
    if #next_("no-such-technology") ~= 1 then return fail("an unknown technology was not reported") end
    log("GWTEST /gw-next reset forgets the tree")
  end,
  [45] = function()
    -- Pulsar timing (3.8): four powered radars 600 tiles apart, a minute short of finding
    -- the background.
    game.forces.player.technologies["gw-pulsar-timing-arrays"].researched = true
    remote.call("gwifo", "set_tech_stat", "player", "pta_seconds", 4 * 30 * 60 - 40)
    storage.lab_bonus = game.forces.player.laboratory_productivity_bonus
    local s = game.surfaces[1]
    for i, x in ipairs({-300, -100, 100, 300}) do
      local y = (i % 2 == 0) and 250 or -250
      s.request_to_generate_chunks({x, y}, 1)
      s.force_generate_chunk_requests()
      local area = {{x - 2, y - 3}, {x + 8, y + 3}}
      for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
      local tiles = {}
      for tx = x - 2, x + 8 do for ty = y - 3, y + 3 do tiles[#tiles + 1] = {name = "refined-concrete", position = {tx, ty}} end end
      s.set_tiles(tiles)
      s.create_entity{name = "electric-energy-interface", position = {x, y}, force = "player"}
      s.create_entity{name = "medium-electric-pole", position = {x + 2.5, y + 0.5}, force = "player"}
      s.create_entity{name = "radar", position = {x + 5, y}, force = "player"}
    end
  end,
  [50] = function()
    event("detection bbh 90 3")
    event("grb")
    event("detection bns 20 1")
    event("detection bns 20 2")
    event("lisa")
    local s = remote.call("gwifo", "tech_stats", "player")
    if s.max_snr.bbh ~= 90 or s.max_heard_by ~= 3 or s.bns_with_grb ~= 2 or s.detections.bns ~= 2 then
      return fail("events were not counted: " .. serpent.line(s))
    end
    for _, name in ipairs({"gw-milestone-gw170814", "gw-milestone-gw170817", "gw-milestone-gw250114", "gw-milestone-lisa"}) do
      unlock(name)
    end
    log("GWTEST /gw-event counted detections, SNR, detectors and the burst monitor")
  end,
  [200] = function()
    local t = techs()
    for _, name in ipairs({"gw-milestone-gw170814", "gw-milestone-gw170817", "gw-milestone-gw250114", "gw-milestone-lisa"}) do
      if not t[name].researched then return fail(name .. " did not complete from its events") end
    end
    if t["gw-milestone-aplus"].researched then return fail("a range milestone completed with no detector") end
    log("GWTEST milestones complete from events in play")
  end,
  [1300] = function()
    local s = remote.call("gwifo", "tech_stats", "player")
    log("GWTEST pulsar timing: " .. serpent.line({s.pta_radars, s.pta_spread, s.pta_seconds, s.pta_found}))
    if not s.pta_found then return fail("four radars 600 tiles apart did not find the background") end
    if game.forces.player.laboratory_productivity_bonus <= storage.lab_bonus then
      return fail("finding the background gave no lab productivity")
    end
  end,
  [210] = function()
    local g = remote.call("gwifo", "parts_gallery", 1, 0, 40)
    if g.blocked then return fail("the parts gallery is blocked by " .. g.blocked) end
    if g.entities < 1 or g.renders < 16 then return fail("the parts gallery is short: " .. serpent.line(g)) end
    log(string.format("GWTEST parts gallery: %d placed parts, %d labels and icons", g.entities, g.renders))
    -- The burst monitor (2.5) goes up in a rocket: forget the one /gw-event put in orbit.
    remote.call("gwifo", "grb_in_orbit", "player", false)
    local s = game.surfaces[1]
    local area = {{-20, -80}, {20, -50}}
    for _, e in pairs(s.find_entities_filtered{area = area}) do if e.type ~= "character" then e.destroy() end end
    local tiles = {}
    for x = -20, 20 do for y = -80, -50 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end end
    s.set_tiles(tiles)
    local silo = s.create_entity{name = "rocket-silo", position = {0, -65}, force = "player"}
    if not silo then return fail("could not build a rocket silo") end
    s.create_entity{name = "electric-energy-interface", position = {8, -65}, force = "player"}
    s.create_entity{name = "substation", position = {6, -60}, force = "player"}
    silo.rocket_parts = silo.prototype.rocket_parts_required
    storage.silo = silo
    storage.silo_tick = game.tick
  end,
}

-- Load the burst monitor into the silo's rocket once it is built, launch it, and wait for
-- it to reach orbit.
local function rocket_test(tick)
  local silo = storage.silo
  if not (silo and silo.valid) then return end
  if not storage.loaded then
    -- Wait for the rocket to stand ready, then load it and launch.
    if silo.rocket_silo_status == defines.rocket_silo_status.rocket_ready then
      local inv = silo.get_inventory(defines.inventory.rocket_silo_rocket)
      if not (inv and inv.insert{name = "gw-grb-monitor", count = 1} == 1) then
        return fail("could not load the burst monitor into the rocket")
      end
      storage.loaded = true
      if not silo.launch_rocket() then return fail("the silo would not launch") end
      log("GWTEST loaded a gamma-ray burst monitor into a rocket and launched it")
    end
  end
  if tick - storage.silo_tick > 2700 then
    fail(storage.loaded and "the launched monitor never reached orbit" or "the silo never built its rocket")
  end
end

-- The launch: gwifo has seen it first, as this mod depends on it. Freeplay ends the game
-- when a rocket is launched, so this is the last thing the test checks.
script.on_event(defines.events.on_rocket_launched, function()
  if storage.done or not storage.loaded then return end
  if not remote.call("gwifo", "grb_in_orbit", "player") then
    return fail("a rocket carried the burst monitor up, but it is not in orbit")
  end
  log("GWTEST the burst monitor reached orbit")
  log("GWTEST PASS (" .. storage.total .. " technologies in order, reveals, completions, events, parts, pulsar timing, LISA and a launch)")
  storage.done = true
end)

script.on_event(defines.events.on_tick, function(event)
  if storage.done then return end
  local test = TESTS[event.tick]
  if test then
    local ok, err = pcall(test)
    if not ok then fail(tostring(err)) end
  end
  if storage.silo then
    local ok, err = pcall(rocket_test, event.tick)
    if not ok then fail(tostring(err)) end
  end
end)
