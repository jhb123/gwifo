-- Headless test for `just test-factory`, run with --benchmark.
-- Builds the demo factory beside a fully researched detector with 200-tube arms, then
-- checks that every machine runs, the train moves, the factory's terms are on the
-- curve and cost range, `/gw-factory off` takes them off, and `on` puts them back.
-- It also builds the mirror factory (scripts/mirror_factory.lua) and checks that it makes input
-- test masses from rock. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>". With graphics, it also saves
-- screenshots to script-output/gwifo-factory/.

local ARM_TUBES = 200
local T_ON = 4800    -- the detector has locked and the factory has run for a minute
local T_OFF = 5700   -- 15 s after switching the factory off
local T_BACK = 6600  -- 15 s after switching it back on
-- Six minutes after the mirror factory is built: a substrate takes a few minutes from rock, as
-- it is fused, annealed, lapped and polished, and one in five is scratched.
local T_MIRRORS = 21600

local function status()
  local s = remote.call("gwifo", "status")
  local id, v = next(s.vertices)
  return s, v or {}, id
end

local function fail(reason)
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function report(label, v)
  log(string.format("GWTEST %s: locked=%s range=%.4g Mpc limit=%s env_seismic=%.3g env_newtonian=%.3g v_rms=%.3g m/s loudest=%s",
    label, tostring(v.locked), v.range or -1, tostring(v.limit), v.env_seismic or 0, v.env_newtonian or 0,
    v.v_rms or 0, tostring(v.top)))
end

local function screenshot_plot(id, name)
  local plot = remote.call("gwifo", "draw_plot", id)
  if not plot then return end
  pcall(game.take_screenshot, {surface = game.surfaces[plot.surface_index], position = plot.position,
    resolution = {2 * plot.camera_width, 2 * plot.camera_height}, zoom = 2 * plot.zoom,
    path = "gwifo-factory/" .. name, show_gui = false})
end

-- Measure the factory alone: no biter nests shaking the ground, now or in chunks that
-- generate later, as they do in a run with graphics.
script.on_event(defines.events.on_chunk_generated, function(e)
  for _, enemy in pairs(e.surface.find_entities_filtered{area = e.area, force = "enemy"}) do enemy.destroy() end
end)

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  local t = e.tick
  if t == 10 then
    for _, enemy in pairs(game.surfaces[1].find_entities_filtered{force = "enemy"}) do enemy.destroy() end
    local id = remote.call("gwifo", "build_factory_demo", 1, 100.3, 100.7, ARM_TUBES)
    if not id then return fail("build_factory_demo refused to build") end
    log("GWTEST built factory demo, vertex " .. id)
    -- The mirror factory, far from the detector so that it adds nothing to its noise.
    local mf = remote.call("gwifo", "build_mirror_factory", 1, -700, -700)
    if mf.blocked then return fail("the mirror factory is blocked by " .. mf.blocked) end
    if #mf.failed > 0 then return fail("the mirror factory could not place " .. table.concat(mf.failed, "; ")) end
    log("GWTEST built the mirror factory: " .. mf.made .. " entities")
  elseif t == 600 then
    -- The demo's arms are down: swap its turbo stations for silent ion pumps, as LIGO
    -- turns its turbos off to observe, so that what the detector hears is the factory.
    local surface = game.surfaces[1]
    local n = 0
    for _, e in pairs(surface.find_entities_filtered{name = "gw-pump-turbo"}) do
      if surface.create_entity{name = "gw-pump-ion", position = e.position, direction = e.direction,
          force = "player", fast_replace = true, spill = false, raise_built = true} then n = n + 1 end
    end
    log("GWTEST swapped " .. n .. " turbo stations for ion pumps")
    if n == 0 then return fail("no turbo stations to swap") end
  elseif t > 10 and t % 600 == 0 and t < T_ON then
    local _, v = status()
    report("t=" .. t, v)
  end

  -- The seismic survey, beside the detector: before it has heard the train, and after listening to
  -- it for ten seconds.
  if t > T_ON - 660 and t <= T_ON - 60 and t % 60 == 0 then
    local at = {{x = 100, y = 100}}
    storage.survey = storage.survey or remote.call("gwifo", "survey_at", 1, "player", "km", at)[1]
    storage.survey_trains = remote.call("gwifo", "survey_at", 1, "player", "km", at, true)[1]
  end

  if t == T_ON then
    log(string.format("GWTEST the survey gives %.1f%% of the range, or %.1f%% with the train", 100 * storage.survey, 100 * storage.survey_trains))
    if not (storage.survey < 1 and storage.survey_trains < storage.survey) then
      return fail("the survey does not hear the factory or its train")
    end
    local s, v, id = status()
    report("factory on", v)
    local fs = remote.call("gwifo", "factory_status")
    local names = {}
    for k, code in pairs(defines.entity_status) do names[code] = k end
    for _, m in pairs(game.surfaces[1].find_entities_filtered{type = {"assembling-machine", "furnace", "mining-drill", "boiler", "inserter"}, force = "player"}) do
      if m.type ~= "inserter" and m.status ~= defines.entity_status.working then
        log(string.format("GWTEST   not working: %s at %.1f,%.1f: %s", m.name, m.position.x, m.position.y, tostring(names[m.status])))
      end
    end
    for name, row in pairs(fs.machines) do
      log(string.format("GWTEST   %s: %d of %d working", name, row.working, row.total))
      if row.working < row.total then return fail(name .. ": only " .. row.working .. " of " .. row.total .. " working") end
    end
    if fs.trains_moving < 1 then return fail("the demo train is not moving") end
    if not v.locked then return fail("the detector did not lock beside the factory") end
    if not ((v.env_seismic or 0) > 0 and (v.env_newtonian or 0) > 0) then return fail("no factory terms on the curve") end
    storage.on = v
    -- What the breakdown says each kind costs, and what the range would be with all silent.
    local timer = helpers.create_profiler()
    local b = remote.call("gwifo", "breakdown", id)
    timer.stop()
    log({"", "GWTEST the breakdown took ", timer})
    if not b or #b.rows < 4 then return fail("the breakdown lists too few kinds of machine") end
    for _, row in ipairs(b.rows) do
      log(string.format("GWTEST   %s x%d: %.1f%% of the ground noise, +%.4g Mpc, %.0f tiles", row.label, row.count,
        100 * row.share, row.gain, row.distance or -1))
    end
    if math.abs(b.range / v.range - 1) > 0.02 then
      return fail(string.format("the breakdown's range is %.4g Mpc, not %.4g", b.range, v.range))
    end
    storage.quiet = b.quiet
    screenshot_plot(id, "noise-plot-factory-on.png")
    local vertex = game.surfaces[1].find_entities_filtered{name = "gw-vertex-chamber"}[1]
    if vertex then
      local vx, vy = vertex.position.x, vertex.position.y
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + 37, y = vy + 27},
        resolution = {1600, 1200}, zoom = 0.55, path = "gwifo-factory/factory.png", show_gui = false, daytime = 0})
    end
    local n = remote.call("gwifo", "factory_running", false)
    log("GWTEST switched the factory off (" .. n .. " entities)")
  elseif t == T_OFF then
    local _, v, id = status()
    report("factory off", v)
    local on = storage.on
    if not (v.range > on.range * 1.05) then
      return fail(string.format("stopping the factory did not raise the range: %.4g -> %.4g Mpc", on.range, v.range))
    end
    if not (v.env_newtonian < on.env_newtonian / 10) then return fail("the factory's gravity term did not fall") end
    if math.abs(v.range / storage.quiet - 1) > 0.03 then
      return fail(string.format("the breakdown foretold %.4g Mpc with the factory silent, not %.4g", storage.quiet, v.range))
    end
    storage.off = v
    screenshot_plot(id, "noise-plot-factory-off.png")
    remote.call("gwifo", "factory_running", true)
    log("GWTEST switched the factory on again")
  elseif t == T_BACK then
    local _, v = status()
    report("factory back on", v)
    if not (v.range < storage.off.range * 0.97) then return fail("restarting the factory did not cost range again") end
    storage.back = true
  elseif t == T_MIRRORS and storage.back then
    -- The mirror factory has made input test masses from rock.
    local mf = remote.call("gwifo", "mirror_factory_status")
    for _, m in ipairs(mf.machines) do
      log(string.format("GWTEST   mirror factory %s (%s): %s, %s made", m.name, tostring(m.recipe), tostring(m.status),
        tostring(m.finished)))
    end
    if mf.made < 1 then return fail("the mirror factory made no input test masses") end
    log(string.format("GWTEST PASS (range %.4g Mpc with the factory running, %.4g Mpc with it stopped; "
      .. "the mirror factory made %d input test masses from rock)", storage.on.range, storage.off.range, mf.made))
    storage.done = true
  end
end)

-- A graphics run has a player, and freeplay would play its intro, which waits for Tab.
script.on_init(function()
  if remote.interfaces["freeplay"] then
    remote.call("freeplay", "set_skip_intro", true)
    remote.call("freeplay", "set_disable_crashsite", true)
  end
end)
