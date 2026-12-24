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
  [50] = function()
    event("detection bbh 90 3")
    event("grb")
    event("detection bns 20 1")
    event("detection bns 20 2")
    local s = remote.call("gwifo", "tech_stats", "player")
    if s.max_snr.bbh ~= 90 or s.max_heard_by ~= 3 or s.bns_with_grb ~= 2 or s.detections.bns ~= 2 then
      return fail("events were not counted: " .. serpent.line(s))
    end
    for _, name in ipairs({"gw-milestone-gw170814", "gw-milestone-gw170817", "gw-milestone-gw250114"}) do
      unlock(name)
    end
    log("GWTEST /gw-event counted detections, SNR, detectors and the burst monitor")
  end,
  [200] = function()
    local t = techs()
    for _, name in ipairs({"gw-milestone-gw170814", "gw-milestone-gw170817", "gw-milestone-gw250114"}) do
      if not t[name].researched then return fail(name .. " did not complete from its events") end
    end
    if t["gw-milestone-aplus"].researched then return fail("a range milestone completed with no detector") end
    log("GWTEST milestones complete from events in play")
  end,
  [210] = function()
    local g = remote.call("gwifo", "parts_gallery", 1, 0, 40)
    if g.blocked then return fail("the parts gallery is blocked by " .. g.blocked) end
    if g.entities < 1 or g.renders < 16 then return fail("the parts gallery is short: " .. serpent.line(g)) end
    log(string.format("GWTEST parts gallery: %d placed parts, %d labels and icons", g.entities, g.renders))
    log("GWTEST PASS (" .. storage.total .. " technologies in order, reveals, completions, events and parts)")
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
