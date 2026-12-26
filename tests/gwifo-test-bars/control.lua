-- Headless test for `just test-bars`, run with --benchmark. `just screenshots-bars` runs it with
-- graphics and saves pictures of a working bar.
-- Builds two powered Weber bars 1000 tiles apart (scripts/weber_bars.lua), then checks:
--   1. each writes basic strain data alone, one unit each 30 s;
--   2. with 0.7 Coincidence between distant bars, each writes twice as much;
--   3. an assembler beside one bar stops it with a red status, and its partner loses
--      the coincidence; removing the assembler starts it again;
--   4. with 0.8 Independent bars, once era 1 is open, a bar runs one second in five.
-- Logs "GWTEST PASS" or "GWTEST FAIL: <reason>".

local DATA = "gw-basic-strain-data"
local T_BUILD = 10
local T_ALONE = T_BUILD + 3700         -- two crafts each
local T_PAIR = T_ALONE + 3600          -- two more crafts each, with coincidence
local T_NOISE = T_PAIR + 600           -- 10 s after the assembler starts
local T_QUIET = T_NOISE + 600          -- 10 s after it is gone
local T_TRICKLE = T_QUIET + 1200       -- 20 s of trickle

local function fail(reason)
  log("GWTEST FAIL: " .. reason)
  storage.done = true
end

local function count(bar) return bar.get_output_inventory().get_item_count(DATA) end

local function research(name)
  local tech = game.forces.player.technologies[name]
  tech.researched = true
end

local function build_site(surface, x)
  local tiles = {}
  for dx = -12, 12 do
    for dy = -12, 12 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x + dx, dy}} end
  end
  surface.set_tiles(tiles)
  for _, e in pairs(surface.find_entities_filtered{area = {{x - 12, -12}, {x + 12, 12}}}) do
    if e.type ~= "character" then e.destroy() end
  end
  local function make(name, dx, dy)
    return assert(surface.create_entity{name = name, position = {x + dx, dy}, force = "player", raise_built = true},
                  "could not build " .. name)
  end
  make("substation", 0, -4)
  local eei = make("electric-energy-interface", 4, -4)
  eei.power_production = 1e9
  eei.electric_buffer_size = 1e9
  return make("gw-weber-bar", 0.5, 0.5)
end

script.on_event(defines.events.on_chunk_generated, function(e)
  for _, enemy in pairs(e.surface.find_entities_filtered{area = e.area, force = "enemy"}) do enemy.destroy() end
end)

script.on_event(defines.events.on_tick, function(e)
  if storage.done then return end
  local t = e.tick
  local surface = game.surfaces[1]
  if t == 1 then
    surface.request_to_generate_chunks({1000, 0}, 1)
    surface.force_generate_chunk_requests()
  elseif t == T_BUILD then
    for _, enemy in pairs(surface.find_entities_filtered{force = "enemy"}) do enemy.destroy() end
    storage.a = build_site(surface, 0)
    storage.b = build_site(surface, 1000)
    -- With graphics there is a player, who spawns where the first bar stands.
    for _, player in pairs(game.players) do
      if player.character then player.character.teleport({-8, 8}) end
    end
    log("GWTEST built two Weber bars 1000 tiles apart")
  elseif t > T_BUILD and not (storage.a.valid and storage.b.valid) then
    return fail("a Weber bar has gone")
  elseif t == T_ALONE then
    storage.alone = {count(storage.a), count(storage.b)}
    log(string.format("GWTEST alone: %d and %d units", storage.alone[1], storage.alone[2]))
    if storage.alone[1] < 2 or storage.alone[2] < 2 then return fail("a bar alone wrote less than 2 units in 61 s") end
    research("gw-bar-coincidence")
  elseif t == T_PAIR then
    local da, db = count(storage.a) - storage.alone[1], count(storage.b) - storage.alone[2]
    log(string.format("GWTEST with coincidence: +%d and +%d units in 60 s", da, db))
    if da < 2 * storage.alone[1] - 1 or db < 2 * storage.alone[2] - 1 then
      return fail("coincidence did not double the output")
    end
    local s = storage.b.custom_status
    log("GWTEST partner status: " .. serpent.line(s and s.label))
    if not (s and s.diode == defines.entity_status_diode.green) then return fail("no coincidence status") end
    -- With graphics (just screenshots-bars), a working bar by day and by night.
    local p = storage.a.position
    for _, shot in ipairs({{"day", 0}, {"night", 0.5}}) do
      pcall(game.take_screenshot, {surface = surface, position = {p.x, p.y - 0.5}, resolution = {800, 800}, zoom = 2,
        path = "gwifo-bars/weber-bar-" .. shot[1] .. ".png", show_gui = false, daytime = shot[2]})
    end
    local asm = surface.create_entity{name = "assembling-machine-2", position = {5.5, 0.5}, force = "player",
                                      recipe = "iron-gear-wheel", raise_built = true}
    asm.get_inventory(defines.inventory.crafter_input).insert{name = "iron-plate", count = 200}
    storage.asm = asm
  elseif t == T_NOISE then
    local a, s = storage.a, storage.a.custom_status
    log(string.format("GWTEST assembler 5 tiles away: disabled=%s status=%s", tostring(a.disabled_by_script),
      serpent.line(s and s.label)))
    if not (a.disabled_by_script and s and s.diode == defines.entity_status_diode.red) then
      return fail("a running assembler 5 tiles away did not stop the bar")
    end
    local sb = storage.b.custom_status
    if sb and sb.diode == defines.entity_status_diode.green then return fail("the partner kept its coincidence") end
    storage.asm.destroy{raise_destroy = true}
  elseif t == T_QUIET then
    if storage.a.disabled_by_script then return fail("the bar stayed stopped after the assembler went") end
    log("GWTEST quiet again: the bar runs")
    research("gw-interferometric-detection")
    research("gw-independent-bars")
    storage.off, storage.samples = 0, 0
  elseif t > T_QUIET and t <= T_TRICKLE and t % 60 == 30 then
    storage.samples = storage.samples + 1
    if storage.a.disabled_by_script then storage.off = storage.off + 1 end
  elseif t == T_TRICKLE + 1 then
    log(string.format("GWTEST trickle: stopped %d of %d seconds", storage.off, storage.samples))
    if storage.off < 0.7 * storage.samples or storage.off > 0.9 * storage.samples then
      return fail("the trickle did not run the bar one second in five")
    end
    log("GWTEST PASS")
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
