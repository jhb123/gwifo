--[[
The prologue scenario: era 0 of gwifo from a small factory that already runs.

The mod builds the factory (scripts/prologue_start.lua, through the remote call
build_prologue_start) on the first tick, after every mod has set up its storage. The
player starts beside it with a kit for the Weber bars: the parts for two bars, poles, a
car, and a second steam plant for a partner bar far away.

`just test-scenario` loads this scenario headless with --test-arg check: it then checks
that the factory runs and ends the test.
]]

local ORIGIN = {x = 0, y = -24}
local CHECK_TICK = 60 * 90

local RESEARCHED = {"automation-science-pack", "automation", "electronics", "logistics", "steel-processing",
                    "automation-2"}

local KIT = {
  {name = "steel-plate", count = 40}, {name = "copper-cable", count = 40}, {name = "electronic-circuit", count = 10},
  {name = "medium-electric-pole", count = 50}, {name = "small-electric-pole", count = 50},
  {name = "car", count = 1}, {name = "coal", count = 200},
  {name = "offshore-pump", count = 1}, {name = "boiler", count = 1}, {name = "steam-engine", count = 1},
  {name = "pipe", count = 20}, {name = "burner-inserter", count = 2}, {name = "wooden-chest", count = 4},
  {name = "assembling-machine-2", count = 4}, {name = "inserter", count = 20}, {name = "transport-belt", count = 100},
  {name = "iron-plate", count = 200}, {name = "copper-plate", count = 100}, {name = "automation-science-pack", count = 20},
}

local function give_kit(player)
  for _, stack in ipairs(KIT) do player.insert(stack) end
end

local function setup()
  local surface = game.surfaces[1]
  local force = game.forces.player
  surface.peaceful_mode = true
  for _, name in ipairs(RESEARCHED) do
    local tech = force.technologies[name]
    if tech then tech.researched = true end
  end
  local site = remote.call("gwifo", "build_prologue_start", surface.index, ORIGIN.x, ORIGIN.y, force.name)
  storage.site = site
  force.add_research("gw-general-relativity")
  force.chart(surface, {{ORIGIN.x - 160, ORIGIN.y - 160}, {ORIGIN.x + 160, ORIGIN.y + 160}})
  if #site.failed > 0 then log("prologue scenario: could not place " .. table.concat(site.failed, ", ")) end
end

local function check()
  local site = storage.site
  local problems = {}
  local function expect(ok, what) if not ok then problems[#problems + 1] = what end end
  local power = 0
  for _, e in pairs(site.engines) do if e.valid then power = power + e.energy_generated_last_tick end end
  expect(power > 0, "the steam engines make no power")
  expect(#site.failed == 0, "could not place " .. table.concat(site.failed, ", "))
  expect(site.packs and site.packs.valid and site.packs.products_finished > 0, "no science pack was made")
  local labs_working = 0
  for _, lab in pairs(site.labs) do
    if lab.valid and lab.status == defines.entity_status.working then labs_working = labs_working + 1 end
  end
  local first = game.forces.player.technologies["gw-general-relativity"]
  expect(labs_working > 0 or first.researched, "no lab is researching")
  local smelted = 0
  for _, f in pairs(site.furnaces) do
    if f.valid then smelted = smelted + f.get_output_inventory().get_item_count("iron-plate") end
  end
  expect(#site.furnaces == 3 and smelted > 0, "the furnaces have smelted nothing")
  local player = game.get_player(1)
  expect(player and player.character and player.get_item_count("car") == 1, "the player has no character or kit")
  log(string.format("PROLOGUE %.0f kW, %d packs, %d of %d labs working, %d plates, %d poles, general relativity %s",
    power * 60 / 1000, site.packs and site.packs.products_finished or 0, labs_working, #site.labs, smelted,
    site.poles, first.researched and "researched" or string.format("at %.0f%%", 100 * game.forces.player.research_progress)))
  if #problems > 0 then
    local function st(e)
      if not (e and e.valid) then return "missing" end
      for k, v in pairs(defines.entity_status) do if v == e.status then return k end end
      return tostring(e.status)
    end
    local b = site.boiler
    log(string.format("PROLOGUE boiler %s at %s, fuel %d, water %.0f; engine %s at %s; lab %s, on network %s",
      st(b), b and b.valid and serpent.line(b.position) or "-", b and b.valid and b.get_item_count("coal") or -1,
      b and b.valid and b.get_fluid_count("water") or -1, st(site.engines[1]),
      site.engines[1] and serpent.line(site.engines[1].position) or "-", st(site.labs[1]),
      tostring(site.labs[1] and site.labs[1].is_connected_to_electric_network())))
    local pump = site.pump
    if pump and pump.valid then
      local src = pump.get_fluid_source_tile and pump.get_fluid_source_tile()
      log(string.format("PROLOGUE pump %s at %s dir %s, fluid %s, source tile %s, tile under %s, neighbours %s",
        st(pump), serpent.line(pump.position), pump.direction, serpent.line(pump.get_fluid_contents()),
        serpent.line(src), pump.surface.get_tile(pump.position.x, pump.position.y).name,
        serpent.line(pump.fluidbox_neighbours)))
    end
    log("PROLOGUE FAIL: " .. table.concat(problems, "; "))
    script.finish_test(false)
  else
    log("PROLOGUE PASS")
    script.finish_test(true)
  end
end

script.on_event(defines.events.on_tick, function(event)
  if not storage.site then setup() end
  if script.test_arg == "check" and event.tick == CHECK_TICK then check() end
end)

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  give_kit(player)
  player.print({"gw.prologue-intro"})
end)
