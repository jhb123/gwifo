--[[
The mirror factory demo (/gw-demo-mirrors): a working line that makes a kilometre detector's
input test masses from rock, by the chain of mechanics.md, Making mirrors.

  stone      eight electric drills on a patch of stone, onto a belt
  sand       two grinding mills grind the stone into quartz sand, onto a second belt
  compound   a grinding mill grinds sand with iron into polishing compound
  blanks     a chemical plant fuses sand in a petroleum-gas flame into fused silica blanks
  annealing  an electric furnace anneals each blank
  polishing  a polishing machine laps it flat with the compound, and a second polishes it, which
             scratches one in five
  targets    a chemical plant makes sputtering targets from steel, sand and sulfuric acid
  coating    a coating chamber coats the polished substrates into input test masses, which
             an inserter puts in a chest

Machines pass their work on by inserters, down a column from the flame to the coating chamber,
and belts bring the compound and the targets to it. Infinity chests stand in for the iron and steel, infinity pipes for the
petroleum gas and sulfuric acid, and an infinite power source for the power plant, so the
line is everything from the rock up to the mirror and runs for as long as the stone lasts.
Building it researches the technologies that unlock its recipes.

Layout, in tiles from the origin, its top-left corner, with x east and y south:
  y 0 to 6     the drills, either side of the stone belt on y 3
  y 5 to 7     the sand mills, with the sand belt on y 9
  y 11 to 13   compound mill, blank plant and target plant
  y 15 to 29   down x 40: the annealing furnace, the lapping and polishing machines, and the
               coating chamber, with the compound belt on x 38 and the target belt on x 45
  y 31         the chest of test masses
]]

local Site = require("scripts.prologue_start")

local M = {}

M.WIDTH, M.HEIGHT = 50, 33
-- What it makes, and the chest that holds it.
M.PRODUCT = "gw-input-test-mass"
-- The technology whose recipe is the line's product: building researches it and all before it.
local TECH = "gw-fabry-perot-cavities"
-- The electric furnace that anneals the blanks.
local FURNACE_TECH = "advanced-material-processing-2"

local function research(force, name)
  local t = force.technologies[name]
  if not t or t.researched then return end
  for pre in pairs(t.prerequisites) do research(force, pre) end
  t.researched = true
end

-- Generate, clear and pave the site; nil and the blocker if the force has built there.
local function prepare(surface, force, ox, oy)
  local area = {{ox - 1, oy - 3}, {ox + M.WIDTH, oy + M.HEIGHT}}
  for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
    for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
      if not surface.is_chunk_generated({x, y}) then surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0) end
    end
  end
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered{area = area}) do
    if e.force == force and e.type ~= "character" then return nil, e end
  end
  for _, e in pairs(surface.find_entities_filtered{area = area}) do
    if e.type ~= "character" and e.force ~= force then e.destroy() end
  end
  local tiles, stone = {}, {}
  for x = area[1][1], area[2][1] - 1 do
    for y = area[1][2], area[2][2] - 1 do
      local patch = x >= ox + 10 and x <= ox + 23 and y >= oy - 2 and y <= oy + 6
      tiles[#tiles + 1] = {name = patch and "dirt-4" or "refined-concrete", position = {x, y}}
      if patch then stone[#stone + 1] = {x + 0.5, y + 0.5} end
    end
  end
  surface.set_tiles(tiles)
  for _, p in ipairs(stone) do surface.create_entity{name = "stone", position = p, amount = 50000} end
  return true
end

-- Build the factory with its top-left corner at origin. Returns a table of what it made and
-- what it could not place, or nil and the entity in the way.
function M.build(surface, force, origin)
  local ox, oy = math.floor(origin.x), math.floor(origin.y)
  local ok, blocker = prepare(surface, force, ox, oy)
  if not ok then return nil, blocker end
  research(force, TECH)
  research(force, FURNACE_TECH)
  local b = Site.builder(surface, force, {x = ox, y = oy})
  local N, S = defines.direction.north, defines.direction.south
  -- A 3x3 machine with its top-left tile at (x, y), set to a recipe.
  local function machine(name, x, y, recipe)
    local e = b.make(name, x + 1.5, y + 1.5)
    if e and recipe then e.set_recipe(recipe) end
    return e
  end
  local function at(x, y) return b.make("infinity-chest", x + 0.5, y + 0.5) end
  local labels = {}
  local function label(text, x, y)
    labels[#labels + 1] = rendering.draw_text{text = text, surface = surface, target = {ox + x, oy + y},
      color = {1, 1, 1}, scale = 1.1, alignment = "center"}
  end

  -- Stone: eight drills, four each side of the stone belt.
  for i = 0, 3 do
    b.make("electric-mining-drill", 13.5 + 3 * i, 1.5, {direction = S})
    b.make("electric-mining-drill", 13.5 + 3 * i, 5.5, {direction = N})
  end
  local stone_belt = Site.belt(b, Site.route({12, 3}, {31, 3}))
  label({"gw.mirror-factory-stone"}, 18, -2.5)

  -- Sand: two grinding mills, from the stone belt onto the sand belt.
  local sand_belt = Site.belt(b, Site.route({24, 9}, {46, 9}))
  for _, x in ipairs({24, 28}) do
    local mill = machine("gw-grinding-mill", x, 5, "gw-quartz-sand")
    -- A mill grinds two stone a second, faster than one inserter feeds it.
    for _, dx in ipairs({0, 2}) do
      Site.inserter(b, x + dx, 4, Site.belt_at(b, stone_belt, x + dx, 3), mill, "fast-inserter")
    end
    Site.inserter(b, x + 1, 8, mill, Site.belt_at(b, sand_belt, x + 1, 9))
  end
  label({"gw.mirror-factory-sand"}, 27.5, 4.6)

  -- Polishing compound, from sand and iron, down a belt to the lapping and polishing machines.
  local compound = machine("gw-grinding-mill", 32, 11, "gw-polishing-compound")
  Site.inserter(b, 33, 10, Site.belt_at(b, sand_belt, 33, 9), compound)
  local iron = at(30, 12)
  if iron then iron.set_infinity_container_filter(1, {name = "iron-plate", count = 50, mode = "exactly"}) end
  Site.inserter(b, 31, 12, iron, compound)
  local compound_belt = Site.belt(b, Site.route({33, 15}, {38, 15}, {38, 25}), S)
  Site.inserter(b, 33, 14, compound, Site.belt_at(b, compound_belt, 33, 15))

  -- The substrate, down a column: fused in a petroleum-gas flame, annealed in a furnace, lapped
  -- flat, polished, then coated.
  local blanks = machine("chemical-plant", 40, 11, "gw-fused-silica-blank")
  Site.inserter(b, 41, 10, Site.belt_at(b, sand_belt, 41, 9), blanks)
  local gas = b.make("infinity-pipe", 42.5, 10.5)
  if gas then gas.set_infinity_pipe_filter{name = "petroleum-gas", percentage = 1, mode = "exactly"} end
  local furnace = machine("electric-furnace", 40, 15)
  Site.inserter(b, 41, 14, blanks, furnace)
  local lapper = machine("gw-polishing-machine", 40, 19, "gw-lapped-fused-silica")
  Site.inserter(b, 41, 18, furnace, lapper)
  Site.inserter(b, 39, 20, Site.belt_at(b, compound_belt, 38, 20), lapper)
  local polisher = machine("gw-polishing-machine", 40, 23, "gw-polished-fused-silica")
  Site.inserter(b, 41, 22, lapper, polisher)
  Site.inserter(b, 39, 24, Site.belt_at(b, compound_belt, 38, 24), polisher)
  label({"gw.mirror-factory-substrates"}, 39.5, 10.4)
  label({"gw.mirror-factory-annealing"}, 35.5, 17.5)
  label({"gw.mirror-factory-polishing"}, 35.5, 22.5)

  -- Sputtering targets: steel, sand and sulfuric acid, down a belt to the coating chamber.
  local targets = machine("chemical-plant", 44, 11, "gw-sputtering-target")
  Site.inserter(b, 45, 10, Site.belt_at(b, sand_belt, 45, 9), targets)
  local acid = b.make("infinity-pipe", 46.5, 10.5)
  if acid then acid.set_infinity_pipe_filter{name = "sulfuric-acid", percentage = 1, mode = "exactly"} end
  local steel = at(48, 12)
  if steel then steel.set_infinity_container_filter(1, {name = "steel-plate", count = 50, mode = "exactly"}) end
  Site.inserter(b, 47, 12, steel, targets)

  -- The coating chamber, at the foot of the column.
  local coater = machine("gw-coating-chamber", 40, 27, M.PRODUCT)
  Site.inserter(b, 41, 26, polisher, coater)
  local target_belt = Site.belt(b, Site.route({45, 15}, {45, 28}, {44, 28}), S)
  Site.inserter(b, 45, 14, targets, Site.belt_at(b, target_belt, 45, 15))
  Site.inserter(b, 43, 28, Site.belt_at(b, target_belt, 44, 28), coater)
  local chest = b.make("steel-chest", 41.5, 31.5)
  Site.inserter(b, 41, 30, coater, chest)
  label({"gw.mirror-factory-coating"}, 36, 28.5)

  -- Power: an infinite source and five substations.
  b.make("electric-energy-interface", 19, 9)
  local subs = {b.make("substation", 21, 9), b.make("substation", 35, 7), b.make("substation", 47, 7),
                b.make("substation", 47, 20), b.make("substation", 47, 31)}
  for i = 2, #subs do
    if subs[i - 1] and subs[i] then
      subs[i - 1].get_wire_connector(defines.wire_connector_id.pole_copper, true)
        .connect_to(subs[i].get_wire_connector(defines.wire_connector_id.pole_copper, true), false)
    end
  end

  storage.mirror_factory = {chest = chest, labels = labels, entities = b.made}
  return {made = #b.made, failed = b.failed, chest = chest}
end

-- How many of its product the last mirror factory has made, and the state of each machine.
function M.status()
  local f = storage.mirror_factory
  if not f then return nil end
  local out = {made = f.chest and f.chest.valid and f.chest.get_item_count(M.PRODUCT) or 0, machines = {}}
  local names = {}
  for k, code in pairs(defines.entity_status) do names[code] = k end
  for _, e in pairs(f.entities or {}) do
    if e.valid and (e.type == "assembling-machine" or e.type == "furnace" or e.type == "mining-drill") then
      local crafts = e.type ~= "mining-drill"
      local recipe = crafts and e.get_recipe()
      out.machines[#out.machines + 1] = {name = e.name, recipe = recipe and recipe.name or nil,
                                         status = names[e.status], finished = crafts and e.products_finished or nil}
    end
  end
  return out
end

return M
