-- Headless test of the detector array. Used by `just test-network`; never install it in a
-- real game. Builds two equal kilometre detectors far apart, a third beside the first, and
-- a prototype, and checks that they hear the same signals, that each one's bonus follows
-- from its partners, and that a detector out of lock does not count. Logs "GWTEST PASS"
-- or "GWTEST FAIL: <reason>".

local function fail(reason)
  if storage.done then return end
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function status(name)
  local s = remote.call("gwifo", "status")
  return s.vertices[storage.units[name]] or {}, s
end

local function near(a, b) return a and math.abs(a - b) < 0.005 end
local function bonus(size) return 0.5 * math.log(size, 2) end

-- Turn a detector off by taking its beam splitter out, or on by putting it back.
local function set_splitter(name, present)
  local v
  for _, e in pairs(game.surfaces[1].find_entities_filtered{name = "gw-vertex-chamber"}) do
    if e.unit_number == storage.units[name] then v = e end
  end
  if present then v.insert{name = "gw-beam-splitter", count = 1}
  else v.remove_item{name = "gw-beam-splitter", count = 1} end
end

local function remember()
  storage.before = {}
  local _, s = status("a")
  for name in pairs(storage.units) do storage.before[name] = status(name).detections end
  storage.before.all, storage.before.together = s.detections, s.coincidences[1] or 0
end

local TESTS = {
  [5] = function()
    -- No nests in the chunks the demos generate: a biter born near a detector shakes it
    -- out of lock (scripts/environment.lua), which this test is not about.
    local mgs = game.surfaces[1].map_gen_settings
    if mgs.autoplace_controls and mgs.autoplace_controls["enemy-base"] then
      mgs.autoplace_controls["enemy-base"].size = 0
      game.surfaces[1].map_gen_settings = mgs
    end
    for _, e in pairs(game.surfaces[1].find_entities_filtered{force = "enemy"}) do e.destroy() end
    remote.call("gwifo", "research_all")
    -- Advanced Virgo joins a lone player's network: leave it out until the end.
    game.forces.player.technologies["gw-advanced-virgo"].researched = false
    storage.units = {
      a = remote.call("gwifo", "build_demo", 1, 0, 0, 24),
      b = remote.call("gwifo", "build_demo", 1, 1500, 0, 24),
    }
  end,
  -- Two equal detectors, further apart than full separation needs.
  [600] = function()
    local a, b = status("a"), status("b")
    log("GWTEST two: " .. serpent.line({a = a.range, b = b.range, bonus = a.bonus, size = a.network_size}))
    if not (a.locked and b.locked) then
      return fail("the demos did not lock: " .. serpent.line({a = {a.problems, a.relocking, a.notices}, b = {b.problems, b.relocking, b.notices}}))
    end
    if a.range < 25 then return fail("the demos are too weak for this test") end
    if not (near(a.bonus, bonus(2)) and near(b.bonus, bonus(2))) then return fail("bonus of two: " .. tostring(a.bonus)) end
    log("GWTEST panel: " .. serpent.line(remote.call("gwifo", "network", storage.units.a)))
    -- The network window's map joins the two partners, once.
    local links = remote.call("gwifo", "network_map", game.forces.player.index, game.surfaces[1].index)
    if links ~= 1 then return fail("the network map drew " .. tostring(links) .. " links between two partners") end
    -- A player names a detector, and an empty name gives back the one it was built with.
    local built = status("a").name
    if remote.call("gwifo", "rename", storage.units.a, "  Mountain Top  ") ~= "Mountain Top" then
      return fail("renaming a detector")
    end
    if remote.call("gwifo", "rename", storage.units.a, "") ~= built then return fail("clearing a detector's name") end
    remember()
  end,
  [3000] = function()
    local a, s = status("a")
    local b = status("b")
    local da, db = a.detections - storage.before.a, b.detections - storage.before.b
    local all = s.detections - storage.before.all
    log(string.format("GWTEST heard %d and %d, %d detections, %d together", da, db, all, s.coincidences[1] - storage.before.together))
    if da < 10 then return fail("too few detections") end
    if da ~= db or da ~= all or s.coincidences[1] - storage.before.together ~= all then
      return fail("equal detectors did not hear the same signals")
    end
    -- At least a unit and a half for each detection, less the fraction carried over.
    if a.intermediate < math.floor(1.5 * a.detections) - 1 then
      return fail("the bonus did not reach the recorder: " .. a.intermediate .. " units for " .. a.detections)
    end
    set_splitter("b", false)
  end,
  [3200] = function()
    local a, b = status("a"), status("b")
    if b.locked then return fail("locked without a beam splitter") end
    if a.bonus ~= 0 or a.partners ~= 0 then return fail("a detector out of lock still counts") end
    if b.bonus ~= nil then return fail("a detector out of lock has a bonus") end
    log("GWTEST alone: " .. serpent.line({a = remote.call("gwifo", "network", storage.units.a),
                                          b = remote.call("gwifo", "network", storage.units.b)}))
    remember()
  end,
  [4000] = function()
    local _, s = status("a")
    if status("b").detections ~= storage.before.b then return fail("a detector out of lock heard something") end
    if s.detections == storage.before.all then return fail("the other detector stopped detecting") end
    if s.coincidences[1] ~= storage.before.together then return fail("one detector alone made a coincidence") end
    set_splitter("b", true)
    storage.units.c = remote.call("gwifo", "build_demo", 1, 100, 100, 24)
    storage.units.p = remote.call("gwifo", "build_prototype_demo", 1, 1500, 300, 10)
  end,
  -- A third on nearly the same site counts for less, and a prototype for almost nothing.
  [4600] = function()
    local a, b, c, p = status("a"), status("b"), status("c"), status("p")
    if not (a.locked and b.locked and c.locked and p.locked) then return fail("not all four locked") end
    if a.partners ~= 3 then return fail("partners: " .. tostring(a.partners)) end
    local close = 0.25 + 0.75 * math.sqrt(2) * 100 / 1000
    log(string.format("GWTEST sizes: a %.3f b %.3f c %.3f p %.3f", a.network_size, b.network_size, c.network_size, p.network_size))
    log("GWTEST ranges: " .. serpent.line({a = {a.range, a.notices, a.laser_watts}, c = {c.range, c.notices, c.laser_watts}}))
    if math.abs(a.network_size - (2 + close)) > 0.05 then return fail("size with a close partner: " .. a.network_size) end
    if not (b.network_size > a.network_size) then return fail("the distant detector does not gain more") end
    if p.network_size < 3 then return fail("a prototype does not gain from better detectors: " .. p.network_size) end
    if p.detections > 0 then return fail("a prototype detected something") end
    storage.bonus_three, storage.size_before = a.bonus, a.network_size
    game.forces.player.technologies["gw-advanced-virgo"].researched = true
  end,
  -- Advanced Virgo (2.30) is one more distant partner, counted by its own range.
  [4800] = function()
    local a = status("a")
    if a.partners ~= 4 then return fail("partners with Advanced Virgo: " .. tostring(a.partners)) end
    local expected = storage.size_before + math.min(1, 50 / a.range)
    if math.abs(a.network_size - expected) > 0.05 then
      return fail(string.format("size with Advanced Virgo: %.3f, expected %.3f", a.network_size, expected))
    end
    log("GWTEST panel with Virgo: " .. serpent.line(remote.call("gwifo", "network", storage.units.a)))
    -- Gate valves (2.10): a detector whose east arm has valves at its 10th and 20th tiles.
    storage.units.g = remote.call("gwifo", "build_demo", 1, 0, 3000, 30, {valves = {10, 20}})
  end,
  [5000] = function()
    local g = status("g")
    if not g.locked then return fail("the detector with gate valves did not lock") end
    -- Break the tube between the valves.
    storage.gap = game.surfaces[1].find_entity("gw-beam-tube", {0.5 + 3 + 14, 3000.5})
    if not storage.gap then return fail("no tube between the valves") end
    storage.gap.destroy{raise_destroy = true}
  end,
  [5130] = function()
    local vac = remote.call("gwifo", "vacuum", storage.units.g)
    log("GWTEST broken between valves: " .. serpent.line({stash = vac.stash, stash_max = vac.stash_max,
      chamber = vac.chamber_worst}))
    if vac.stash < 5 then return fail("the section beyond the far valve was not kept: " .. vac.stash) end
    if vac.stash_max > 1e-5 then return fail("the section beyond the far valve vented: " .. vac.stash_max) end
    if vac.chamber_worst > 1e-5 then return fail("the vertex vented through a closed valve: " .. vac.chamber_worst) end
    -- Mend it with a long-run tube (3.5), which joins the kilometre tubes in an arm.
    game.surfaces[1].create_entity{name = "gw-long-run-beam-tube", position = {0.5 + 3 + 14, 3000.5}, force = "player",
      raise_built = true}
  end,
  [5250] = function()
    local vac = remote.call("gwifo", "vacuum", storage.units.g)
    log("GWTEST rebuilt: " .. serpent.line({closed = vac.closed, chamber = vac.chamber_worst, stash = vac.stash}))
    if vac.stash ~= 0 then return fail("the kept section did not rejoin the arm through a long-run tube") end
    if vac.chamber_worst > 1e-5 then
      return fail("a chamber vented when the arm was rebuilt: " .. vac.chamber_worst)
    end
    if vac.closed < 1 then return fail("no valve closed against the section at air") end
    -- The triangle (3.3): three detectors 200 tiles apart.
    storage.units.t1 = remote.call("gwifo", "build_demo", 1, 0, 6000, 24)
    storage.units.t2 = remote.call("gwifo", "build_demo", 1, 200, 6000, 24)
    storage.units.t3 = remote.call("gwifo", "build_demo", 1, 100, 6173, 24)
  end,
  [5900] = function()
    local t1, t2, t3 = status("t1"), status("t2"), status("t3")
    log("GWTEST triangle: " .. serpent.line({t1.locked, t1.triangle, t1.network_size, t2.triangle, t3.triangle}))
    if not (t1.locked and t2.locked and t3.locked) then return fail("the triangle's detectors did not lock") end
    if not (t1.triangle and t2.triangle and t3.triangle) then return fail("three detectors 200 tiles apart are no triangle") end
    log("GWTEST PASS (two equal detectors share detections; bonus " .. string.format("%.0f%%", 100 * storage.bonus_three)
      .. " for three; Advanced Virgo counts as a distant partner; gate valves keep a broken arm's vacuum; a long-run tube mends it;"
      .. " three detectors make a triangle)")
    storage.done = true
  end,
}

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  if TESTS[e.tick] then TESTS[e.tick]() end
end)
