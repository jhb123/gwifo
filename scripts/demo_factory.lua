--[[
Demo factory: a small, self-supplying factory inside the L of a demo interferometer,
so that the factory's noise shows on the noise curve.

Infinity chests (cheat entities from the base game) feed every machine and take away
everything it makes, and an infinity pipe supplies the boiler's water, so the factory
runs for ever without a supply chain. A steam plant powers it, with an infinite power
source as backup that runs only when the steam engines cannot keep up (tertiary
priority). A train shuttles beside the east arm, driven from on_tick.

`/gw-factory off` disables every machine and stops the train, which takes the
factory's terms off the curve, and `/gw-factory on` starts them again.

Layout, in tiles from the vertex chamber, with the east arm along +x and the south arm
along +y:
  y 16 to 23   six assembling machines: four make gears, two with modules make engines
  y 25 to 31   four burner furnaces smelting iron ore
  y 34 to 40   three electric and two burner mining drills on iron ore
  x 65 to 68   a boiler and two steam engines
  y about 53   a straight track with a locomotive and two loaded wagons
]]

local F = {}

local TRAIN_SPEED = 0.3   -- tiles per tick: 18 m/s, 65 km/h

local function storage_table()
  storage.demo_factory = storage.demo_factory or {entities = {}, trains = {}, running = true}
  return storage.demo_factory
end

-- Generate, then clear and pave, an area. Returns nil and a blocking entity if the
-- force has built anything in it.
local function prepare(surface, force, area)
  for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
    for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
      if not surface.is_chunk_generated({x, y}) then
        surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
      end
    end
  end
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
    if e.type ~= "character" then return nil, e end
  end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    e.destroy()
  end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = "resource"}) do e.destroy() end
  local tiles = {}
  for x = math.floor(area[1][1]), math.floor(area[2][1]) do
    for y = math.floor(area[1][2]), math.floor(area[2][2]) do
      tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}}
    end
  end
  surface.set_tiles(tiles)
  return true
end

-- An inserter at (x, y) that drops into `target`. Inserter directions have changed
-- meaning between Factorio versions, so try each and keep the one that works.
local function inserter(make, x, y, target, name)
  for _, d in ipairs({defines.direction.north, defines.direction.south,
                      defines.direction.east, defines.direction.west}) do
    local e = make(name or "fast-inserter", x, y, {direction = d})
    if e then
      -- drop_target is not set until the inserter's first update, so test the position.
      local p, box = e.drop_position, target.bounding_box
      if p.x > box.left_top.x and p.x < box.right_bottom.x and p.y > box.left_top.y and p.y < box.right_bottom.y then
        return e
      end
      e.destroy()
    end
  end
  return nil
end

local function source_chest(make, x, y, items)
  local chest = make("infinity-chest", x, y)
  local filters = {}
  for i, name in ipairs(items) do filters[i] = {index = i, name = name, count = 50, mode = "exactly"} end
  chest.infinity_container_filters = filters
  chest.remove_unfiltered_items = true
  return chest
end

local function void_chest(make, x, y)
  local chest = make("infinity-chest", x, y)
  chest.remove_unfiltered_items = true
  return chest
end

local function ore_patch(surface, x, y, half)
  for dx = -half, half do
    for dy = -half, half do
      surface.create_entity{name = "iron-ore", position = {x + dx, y + dy}, amount = 1000000}
    end
  end
end

-- Build the factory for a demo vertex at `origin` (the vertex chamber's position) with
-- arms of `arm_tubes`. Returns true, or nil and the entity that is in the way.
function F.build(surface, force, origin, arm_tubes)
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local rail_y = 2 * math.floor((cy + 53) / 2) + 1         -- rails sit on odd coordinates
  local rail_x0 = 2 * math.floor((cx + 12) / 2) + 1
  local rail_x1 = 2 * math.floor((cx + math.max(arm_tubes, 80) - 12) / 2) + 1

  local ok, blocker = prepare(surface, force, {{cx + 16, cy + 13}, {cx + 70, cy + 48}})
  if not ok then return nil, blocker end
  ok, blocker = prepare(surface, force, {{rail_x0 - 3, rail_y - 3}, {rail_x1 + 3, rail_y + 3}})
  if not ok then return nil, blocker end

  local D = storage_table()
  local function make(name, x, y, extra)
    local spec = {name = name, position = {x, y}, force = force, raise_built = true}
    for k, v in pairs(extra or {}) do spec[k] = v end
    local e = surface.create_entity(spec)
    if e then D.entities[#D.entities + 1] = e end
    return e
  end

  -- Assembling machines: chest, inserter, machine, inserter, chest. The two with
  -- modules make engine units, which are slow enough for one inserter to keep fed.
  local gears = {"iron-gear-wheel", {"iron-plate"}}
  local engines = {"engine-unit", {"steel-plate", "iron-gear-wheel", "pipe"}}
  local machines = {
    {"assembling-machine-1", gears}, {"assembling-machine-1", gears},
    {"assembling-machine-2", gears}, {"assembling-machine-2", gears},
    {"assembling-machine-3", engines, "speed-module-3"}, {"assembling-machine-3", engines, "productivity-module-3"},
  }
  -- Engine units come from the base game's "Engine" technology; unlock just the recipe.
  force.recipes["engine-unit"].enabled = true
  for i, m in ipairs(machines) do
    local x = cx + 21.5 + 5 * (i - 1)
    local am = make(m[1], x, cy + 19.5)
    am.set_recipe(m[2][1])
    if m[3] then am.get_module_inventory().insert{name = m[3], count = 4} end
    source_chest(make, x, cy + 16.5, m[2][2])
    inserter(make, x, cy + 17.5, am)
    local output = void_chest(make, x, cy + 22.5)
    inserter(make, x, cy + 21.5, output)
  end

  -- Burner furnaces smelting iron ore, fuelled with coal from the same chest.
  for i, name in ipairs({"stone-furnace", "stone-furnace", "steel-furnace", "steel-furnace"}) do
    local x = cx + 22 + 5 * (i - 1)
    local furnace = make(name, x, cy + 28)
    source_chest(make, x + 0.5, cy + 25.5, {"iron-ore", "coal"})
    inserter(make, x + 0.5, cy + 26.5, furnace)
    local output = void_chest(make, x + 0.5, cy + 30.5)
    inserter(make, x + 0.5, cy + 29.5, output)
  end

  -- Mining drills on their own iron ore, emptying into void chests.
  for i = 0, 2 do
    local x, y = cx + 22.5 + 6 * i, cy + 36.5
    ore_patch(surface, x, y, 2)
    local drill = make("electric-mining-drill", x, y, {direction = defines.direction.south})
    void_chest(make, drill.drop_position.x, drill.drop_position.y)
  end
  for i = 0, 1 do
    local x, y = cx + 43 + 5 * i, cy + 37
    ore_patch(surface, x, y, 1)
    local drill = make("burner-mining-drill", x, y, {direction = defines.direction.south})
    void_chest(make, drill.drop_position.x, drill.drop_position.y)
    source_chest(make, x + 0.5, cy + 34.5, {"coal"})
    inserter(make, x + 0.5, cy + 35.5, drill, "burner-inserter")
    drill.insert{name = "coal", count = 5}
  end

  -- Steam plant: water from an infinity pipe, coal from an infinity chest.
  local sx, sy = cx + 66, cy + 44
  local boiler = make("boiler", sx + 0.5, sy, {direction = defines.direction.north})
  make("steam-engine", sx + 0.5, sy - 3.5, {direction = defines.direction.north})
  make("steam-engine", sx + 0.5, sy - 8.5, {direction = defines.direction.north})
  local water = make("infinity-pipe", sx - 1.5, sy + 0.5)
  water.set_infinity_pipe_filter{name = "water", percentage = 1, temperature = 15, mode = "at-least"}
  source_chest(make, sx + 0.5, sy + 2.5, {"coal"})
  inserter(make, sx + 0.5, sy + 1.5, boiler, "burner-inserter")
  boiler.insert{name = "coal", count = 5}

  -- Power: substations over the factory, and a backup source that runs last.
  for _, p in ipairs({{25, 24}, {43, 24}, {61, 24}, {25, 42}, {43, 42}, {61, 42}}) do
    make("substation", cx + p[1], cy + p[2])
  end
  make("electric-energy-interface", cx + 54, cy + 46)

  -- A train shuttling along a straight track beside the east arm.
  for x = rail_x0, rail_x1, 2 do
    make("straight-rail", x, rail_y, {direction = defines.direction.east})
  end
  local cars = {}
  for i, name in ipairs({"locomotive", "cargo-wagon", "cargo-wagon"}) do
    cars[i] = make(name, rail_x0 + 30 - 7 * (i - 1), rail_y, {direction = defines.direction.east})
  end
  if cars[1] then
    cars[1].insert{name = "coal", count = 50}
    for i = 2, 3 do if cars[i] then cars[i].insert{name = "iron-ore", count = 2000} end end
    local train = cars[1].train
    train.manual_mode = true
    D.trains[#D.trains + 1] = {train = train, x_min = rail_x0 + 24, x_max = rail_x1 - 12, speed = TRAIN_SPEED}
  end
  D.running = true
  return true
end

-- Keep each demo train shuttling. Called every tick, so it does little work.
function F.on_tick()
  local D = storage.demo_factory
  if not (D and D.trains[1]) then return end
  for i = #D.trains, 1, -1 do
    local t = D.trains[i]
    local train = t.train
    if not (train and train.valid) then
      table.remove(D.trains, i)
    elseif not D.running then
      train.speed = 0
    else
      local x = 0
      local carriages = train.carriages
      for _, c in pairs(carriages) do x = x + c.position.x end
      x = x / #carriages
      if t.speed > 0 and x > t.x_max then t.speed = -TRAIN_SPEED end
      if t.speed < 0 and x < t.x_min then t.speed = TRAIN_SPEED end
      train.speed = t.speed
    end
  end
end

-- Start or stop every machine of every demo factory. Returns how many it changed.
function F.set_running(running)
  local D = storage_table()
  D.running = running
  local n = 0
  for i = #D.entities, 1, -1 do
    local e = D.entities[i]
    if e.valid then
      if e.type ~= "straight-rail" and e.type ~= "substation" and e.type ~= "electric-pole" then
        e.disabled_by_script = not running
        n = n + 1
      end
    else
      table.remove(D.entities, i)
    end
  end
  return n
end

-- The demo factory's machines and whether each is working, for tests.
function F.status()
  local D = storage.demo_factory
  if not D then return {} end
  local out = {}
  local ws = defines.entity_status.working
  for _, e in pairs(D.entities) do
    if e.valid and (e.type == "assembling-machine" or e.type == "furnace" or e.type == "mining-drill"
                    or e.type == "boiler" or e.type == "generator") then
      local row = out[e.name] or {total = 0, working = 0}
      row.total = row.total + 1
      local working
      if e.type == "generator" then working = (e.energy_generated_last_tick or 0) > 0
      else working = e.status == ws end
      if working then row.working = row.working + 1 end
      out[e.name] = row
    end
  end
  local moving = 0
  for _, t in pairs(D.trains) do
    if t.train.valid and math.abs(t.train.speed) > 0.01 then moving = moving + 1 end
  end
  return {machines = out, trains_moving = moving, running = D.running}
end

return F
