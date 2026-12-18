-- Headless test for gwifo. Used by `just test`; never install it in a real game.
-- Builds a demo interferometer with 220-tube arms (just over 4 km), checks that it
-- pumps down, locks, and detects, then researches every technology and checks
-- that the range rises, the right milestones complete themselves, and the noise
-- plot draws. Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local T = require("__gwifo__/shared/techtree")

-- `just test-max` also enables the empty marker mod gwifo-test-max, which switches
-- this test to 2000-tube arms and expects the Cosmic Explorer milestone too.
local ARM_TUBES = 220
local EXPECT_DONE = {"gw-milestone-first-detection", "gw-milestone-aligo", "gw-milestone-aplus",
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

script.on_event(defines.events.on_tick, function(e)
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
  elseif t == 10 then
    local id = remote.call("gwifo", "build_demo", 1, 100.3, 100.7, ARM_TUBES)
    log("GWTEST built vertex " .. tostring(id))
  elseif t > 10 and t % 600 == 0 then
    local s, v = status()
    log(string.format("GWTEST t=%d locked=%s pressure=%.2e range=%s Mpc rate=%s limit=%s arm=%s W detections=%d",
      t, tostring(v.locked), v.pressure or -1, tostring(v.range), tostring(v.rate), tostring(v.limit),
      tostring(v.arm_power), s.detections))
  end

  if t == 6000 then
    local s, v = status()
    if not v.locked then return fail("demo not locked after 100 s") end
    if s.detections < 1 then return fail("no detections before research") end
    storage.basic_range = v.range
    remote.call("gwifo", "research_all", "player")
    log("GWTEST researched every technology")
  elseif t == 7800 then
    local s, v, id = status()
    if not v.locked then return fail("lost lock after research") end
    if not (v.range > storage.basic_range * 1000) then
      return fail(string.format("range did not rise enough: %.3g -> %.3g Mpc", storage.basic_range, v.range))
    end
    for _, name in ipairs(EXPECT_DONE) do
      if not force.technologies[name].researched then return fail(name .. " did not complete") end
    end
    for _, name in ipairs(EXPECT_NOT_DONE) do
      if force.technologies[name].researched then return fail(name .. " completed too early") end
    end
    local plot = remote.call("gwifo", "draw_plot", id)
    if not (plot and plot.objects > 50) then return fail("noise plot did not draw") end
    log(string.format("GWTEST plot: %d render objects on surface %d", plot.objects, plot.surface_index))
    log(string.format("GWTEST PASS (range %.3g -> %.4g Mpc, %d detections)", storage.basic_range, v.range, s.detections))
    storage.done = true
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
      -- The end of the east arm.
      pcall(game.take_screenshot, {surface = game.surfaces[1], position = {x = vx + ARM_TUBES - 4, y = vy + 1},
        resolution = {1600, 1000}, zoom = 1.6, path = "gwifo/end-station.png", show_gui = false,
        daytime = 0})
    end
  end
end)
