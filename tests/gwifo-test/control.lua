-- Headless test for gwifo. Used by `just test`; never install it in a real game.
-- Builds the demo interferometer, checks that it pumps down, locks and detects,
-- then researches every upgrade and checks that sensitivity improves.
-- Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local UPGRADES = {
  "gw-delay-lines-1", "gw-delay-lines-2", "gw-delay-lines-3",
  "gw-seismic-isolation-1", "gw-seismic-isolation-2",
  "gw-ultra-high-vacuum", "gw-high-power-laser", "gw-pulsar-search",
}

local function status()
  local s = remote.call("gwifo", "status")
  local _, v = next(s.vertices)
  return s, v or {}
end

local function fail(reason)
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  local t = e.tick
  if t == 10 then
    local id = remote.call("gwifo", "build_demo", 1, 100.3, 100.7, 24)
    log("GWTEST built vertex " .. tostring(id))
  elseif t > 10 and t % 600 == 0 then
    local s, v = status()
    log(string.format("GWTEST t=%d locked=%s pressure=%.2e h=%s rate=%s limit=%s detections=%d",
      t, tostring(v.locked), v.pressure or -1, tostring(v.h), tostring(v.rate), tostring(v.limit), s.detections))
  end

  if t == 6000 then
    local s, v = status()
    if not v.locked then return fail("demo not locked after 100 s") end
    storage.basic_h = v.h
    for _, name in pairs(UPGRADES) do game.forces.player.technologies[name].researched = true end
    log("GWTEST researched all upgrades")
  elseif t == 7800 then
    local s, v = status()
    if not v.locked then return fail("lost lock after research") end
    if s.detections < 1 then return fail("no detections") end
    if not (v.h < storage.basic_h / 5) then
      return fail(string.format("upgrades did not improve sensitivity enough: %.3f -> %.3f", storage.basic_h, v.h))
    end
    if v.passes ~= 64 or v.stages ~= 3 then return fail("upgrade levels not applied") end
    log(string.format("GWTEST PASS (h %.3f -> %.3f, %d detections)", storage.basic_h, v.h, s.detections))
    storage.done = true
  end
end)
