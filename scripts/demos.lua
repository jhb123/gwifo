--[[
Ready-made detectors for trying the mod and for the tests: a powered kilometre detector, a
prototype, the same with a running factory inside its L, and the kit to build one by hand.
]]

local T = require("shared.techtree")
local Factory = require("scripts.demo_factory")
local Envelope = require("scripts.detector.envelope")
local Fittings = require("scripts.detector.fittings")
local LaserBay = require("scripts.detector.laser_bay")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local KM, BENCH, register_vertex = S.KM, S.BENCH, S.register_vertex
local DEMO_AGE_HOURS = Envelope.DEMO_AGE_HOURS

local M = {}

-- Place n of a 1x1 entity round a station, ring by ring out to `gap` tiles from its edge,
-- wherever there is room, corners first.
local function place_around(surface, force, station, name, n, gap)
  local c, half = station.position, station.tile_width / 2
  local placed = 0
  for d = 1, gap or 4 do
    local r = half + d - 0.5
    local spots = {{r, r}, {-r, r}, {r, -r}, {-r, -r}}
    for t = -r + 1, r - 1 do
      spots[#spots + 1] = {t, -r}
      spots[#spots + 1] = {t, r}
      spots[#spots + 1] = {-r, t}
      spots[#spots + 1] = {r, t}
    end
    for _, o in ipairs(spots) do
      if placed >= n then return placed end
      local pos = {c.x + o[1], c.y + o[2]}
      if surface.can_place_entity{name = name, position = pos, force = force} then
        surface.create_entity{name = name, position = pos, force = force, raise_built = true}
        placed = placed + 1
      end
    end
  end
  return placed
end
M.place_around = place_around

-- Cooling water for a machine, as a player would bring it: a small pond dug beside it, an
-- offshore pump on its shore, and pipe from the pump to a tile touching the machine.
-- Returns the pump, or nil if there is no room within reach tiles.
local function water_supply(surface, force, machine, reach)
  local c = machine.position
  local half = machine.tile_width / 2
  local mx0, my0 = math.floor(c.x - half), math.floor(c.y - machine.tile_height / 2)
  local mx1, my1 = mx0 + machine.tile_width - 1, my0 + machine.tile_height - 1
  local function touching(x, y)
    return x >= mx0 - 1 and x <= mx1 + 1 and y >= my0 - 1 and y <= my1 + 1
      and not (x >= mx0 and x <= mx1 and y >= my0 and y <= my1)
  end
  local function free(x0, y0, x1, y1)
    for _, e in pairs(surface.find_entities_filtered{area = {{x0, y0}, {x1 + 1, y1 + 1}}}) do
      if e.type ~= "character" then return false end
    end
    return true
  end
  -- The pipe's way from the pump's outlet to the machine, over tiles a pipe can take.
  local function route(ox, oy)
    local key = function(x, y) return x .. "," .. y end
    local prev, queue, head = {[key(ox, oy)] = false}, {{ox, oy}}, 1
    while head <= #queue and head < 400 do
      local x, y = queue[head][1], queue[head][2]
      head = head + 1
      if touching(x, y) then
        local path, k = {}, key(x, y)
        while k do
          local cx, cy = k:match("(-?%d+),(-?%d+)")
          table.insert(path, 1, {tonumber(cx), tonumber(cy)})
          k = prev[k]
        end
        return path
      end
      for _, d in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
        local nx, ny = x + d[1], y + d[2]
        if prev[key(nx, ny)] == nil and math.abs(nx - c.x) <= reach + 2 and math.abs(ny - c.y) <= reach + 2
            and surface.can_place_entity{name = "pipe", position = {nx + 0.5, ny + 0.5}, force = force} then
          prev[key(nx, ny)] = key(x, y)
          queue[#queue + 1] = {nx, ny}
        end
      end
    end
  end
  for r = 2, reach do
    for dx = -r, r do
      for dy = -r, r do
        if math.max(math.abs(dx), math.abs(dy)) == r then
          -- The pump faces north: its pond is the 3x3 behind it, and its outlet the tile south.
          local px, py = math.floor(c.x) + dx, math.floor(c.y) + dy
          if free(px - 1, py - 3, px + 1, py + 1) and not touching(px, py - 1) then
            local water = {}
            for x = px - 1, px + 1 do
              for y = py - 3, py - 1 do water[#water + 1] = {name = "water", position = {x, y}} end
            end
            local path = (touching(px, py + 1) and {{px, py + 1}}) or route(px, py + 1)
            if path then
              surface.set_tiles(water)
              local pump = surface.create_entity{name = "offshore-pump", position = {px + 0.5, py + 0.5},
                                                 direction = defines.direction.north, force = force, raise_built = true}
              if pump then
                for _, t in ipairs(path) do
                  surface.create_entity{name = "pipe", position = {t[1] + 0.5, t[2] + 0.5}, force = force, raise_built = true}
                end
                return pump
              end
            end
          end
        end
      end
    end
  end
end
M.water_supply = water_supply

-- A KAGRA-type station: a cryogenic station holding a cryostat, a Type-A tower and two
-- cryocoolers (scripts/detector/cryogenics.lua), with cooling water piped against it.
local function kagra_station(surface, force, station)
  station.insert{name = "gw-cryostat", count = 1}
  station.insert{name = "gw-type-a-tower", count = 1}
  station.insert{name = "gw-cryocooler", count = 2}
  return water_supply(surface, force, station, 10)
end

-- opts.valves: tiles of the east arm, counted from the vertex, that hold gate valves.
-- opts.kagra: build it KAGRA-type, its arms buried in tunnel, with cryogenic stations that hold
-- cryostats, Type-A towers, cryocoolers and sapphire test masses, and drainage pumps along its
-- east arm.
-- opts.flip: turn the whole layout half round the vertex, so that its arms run west and
-- north, as a second detector on the same site needs (3.4).
local function build_demo(surface, origin, force, arm_tubes, opts)
  local kagra = opts and opts.kagra
  local valves = {}
  for _, k in ipairs(opts and opts.valves or {}) do valves[k] = true end
  arm_tubes = arm_tubes or KM.default_arm
  local REACH = KM.reach
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local O = {x = cx + 0.5, y = cy + 0.5}
  local span = arm_tubes + 6
  local flip = opts and opts.flip

  -- The site: a block round the vertex and a strip along each arm.
  local areas = {
    {{cx - 8, cy - 7}, {cx + 8, cy + 8}},
    {{cx + 2, cy - 3}, {cx + span + 3, cy + 4}},
    {{cx - 3, cy + 2}, {cx + 4, cy + span + 3}},
  }
  if flip then
    -- Tile ranges turn round the vertex's tile too.
    for _, area in ipairs(areas) do
      area[1], area[2] = {2 * cx - area[2][1], 2 * cy - area[2][2]}, {2 * cx - area[1][1], 2 * cy - area[1][2]}
    end
  end
  -- Generate every chunk the site touches first. Otherwise a chunk that generates
  -- later lays its own tiles and trees over the paving.
  for _, area in pairs(areas) do
    for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
      for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
        if not surface.is_chunk_generated({x, y}) then
          surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
        end
      end
    end
  end
  surface.force_generate_chunk_requests()
  -- Refuse to bulldoze anything the player built; clear trees and rocks.
  for _, area in pairs(areas) do
    for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
      if e.type ~= "character" then return nil, e end
    end
  end
  for _, area in pairs(areas) do
    for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
      e.destroy()
    end
    local tiles = {}
    for x = area[1][1], area[2][1] do
      for y = area[1][2], area[2][2] do
        tiles[#tiles + 1] = {name = kagra and "gw-tunnel" or "refined-concrete", position = {x, y}}
      end
    end
    surface.set_tiles(tiles)
  end

  local function make(name, x, y, direction)
    if flip then
      x, y = 2 * O.x - x, 2 * O.y - y
      direction = direction and (direction + 8) % 16
    end
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true,
                                 direction = direction}
  end

  local vertex = make(kagra and "gw-cryogenic-vertex-chamber" or KM.vertex, O.x, O.y)
  -- Each arm: beam tube, with a turbo pumping station in line every 10 tiles.
  local function lay_arm(dx, dy, direction)
    local i = 1
    while i <= arm_tubes do
      local x, y = O.x + (REACH - 1 + i) * dx, O.y + (REACH - 1 + i) * dy
      if i % 10 == 6 and i < arm_tubes then
        make("gw-pump-turbo", x + dx / 2, y + dy / 2, direction)
        i = i + 2
      elseif dx == 1 and valves[i] then
        make(Fittings.GATE_VALVE, x, y)
        i = i + 1
      else
        make(KM.tube, x, y)
        i = i + 1
      end
    end
  end
  lay_arm(1, 0, defines.direction.east)
  lay_arm(0, 1, defines.direction.north)
  local end_name = kagra and "gw-cryogenic-end-station" or KM.end_station
  local east = make(end_name, O.x + arm_tubes + 2 * REACH - 1, O.y)
  local south = make(end_name, O.x, O.y + arm_tubes + 2 * REACH - 1)

  -- West of the vertex chamber, firing down the east arm, with its frequency reference and
  -- the squeezer in its bay (scripts/detector/laser_bay.lua).
  local laser = make(KM.laser, cx - REACH, cy)
  local bay = LaserBay.bay(laser)
  if bay then
    for _, name in ipairs({Fittings.POCKELS_CELL, Fittings.LASER_SERVO, Fittings.FREQUENCY_REFERENCE, Fittings.SQUEEZER}) do
      bay.insert{name = name, count = 1}
    end
  end
  -- South-west of the vertex: the chamber's gantry would hide it to the north.
  make(KM.recorder, O.x - REACH, O.y + REACH)

  -- Power: an infinite source and two chains of substations.
  make("electric-energy-interface", cx - 7, cy + 4)
  local hub = make("substation", cx - 5, cy + 4)
  local function chain(points)
    local prev = hub
    for _, pt in ipairs(points) do
      local s = make("substation", pt[1], pt[2])
      local a = prev.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      local b = s.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      a.connect_to(b, false)
      prev = s
    end
  end
  local east_subs, south_subs = {}, {}
  for i = 5, arm_tubes + 2, 14 do
    table.insert(east_subs, {cx + i, cy + 3})
    -- A KAGRA-type vertex needs its south side for its cooling water: run that chain west.
    table.insert(south_subs, kagra and {cx - 3, cy + i + 2} or {cx + 3, cy + i})
  end
  if kagra then
    -- One more past each end station, for its cryocoolers' plant.
    table.insert(east_subs, {cx + arm_tubes + 6, cy + 6})
    table.insert(south_subs, {cx + 6, cy + arm_tubes + 6})
  end
  chain(east_subs)
  chain(south_subs)

  -- Fill the chambers, with enough isolation stacks for every research level.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 4}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = Fittings.INGAAS_PHOTODETECTOR, count = 1}
  vertex.insert{name = Fittings.INPUT_TEST_MASS, count = 2}
  vertex.insert{name = Fittings.POWER_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.SIGNAL_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.MODE_CLEANER, count = 1}
  vertex.insert{name = Fittings.OUTPUT_MODE_CLEANER, count = 1}
  vertex.insert{name = Fittings.KM_FILTER_CAVITY, count = 1}
  for _, es in pairs({east, south}) do
    es.insert{name = "gw-seismic-isolation-stack", count = 4}
    es.insert{name = kagra and Fittings.SAPPHIRE_TEST_MASS or Fittings.FUSED_SILICA_TEST_MASS, count = 1}
  end
  if kagra then
    for _, st in pairs({vertex, east, south}) do kagra_station(surface, force, st) end
    -- Drainage along the east arm, north of it, inside the substations' reach.
    local need = math.ceil((3 * 25 + 2 * arm_tubes) / 100) + 1
    for j = 0, need - 1 do
      make("gw-drainage-pump", O.x + REACH + 2 + math.floor(j * (arm_tubes - 4) / math.max(need - 1, 1)), O.y - 2)
    end
  end
  -- Seismometers round each test-mass chamber, for Newtonian noise subtraction.
  for _, st in pairs({vertex, east, south}) do
    place_around(surface, force, st, Fittings.SEISMOMETER, Fittings.SEISMOMETERS_PER_STATION)
  end
  register_vertex(vertex)
  -- Built conditioned: the arms have been under vacuum for a year, and its optics were put
  -- in clean (2.21).
  storage.vertices[vertex.unit_number].conditioned_hours = DEMO_AGE_HOURS
  storage.vertices[vertex.unit_number].clean_install = true
  return vertex
end


-- Demo builder for the prototype: a turbo pump at each chamber, the laser touching
-- the west side of the main chamber, in line with the east arm, the main chamber's pump
-- to the north, the data box beside it, and the laser's cooling water from a pond. from_air: let it pump down from air, as a
-- player's own does, instead of starting under vacuum.

local function build_prototype_demo(surface, origin, force, arm_tubes, from_air)
  local n = arm_tubes or BENCH.default_arm
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local x0, y0 = cx + 0.5, cy + 0.5
  local area = {{cx - 6, cy - 6}, {cx + n + 5, cy + n + 5}}
  surface.request_to_generate_chunks({cx + n / 2, cy + n / 2}, math.ceil((n + 12) / 64) + 1)
  surface.force_generate_chunk_requests()
  -- Two strips and a corner, as for the kilometre demo, not the whole square.
  local strips = {{area[1], {cx + n + 5, cy + 6}}, {area[1], {cx + 6, cy + n + 5}}}
  for _, a in pairs(strips) do
    for _, e in pairs(surface.find_entities_filtered{area = a, force = force}) do
      if e.type ~= "character" then return nil, e end
    end
  end
  for _, a in pairs(strips) do
    for _, e in pairs(surface.find_entities_filtered{area = a, type = {"tree", "simple-entity", "cliff", "fish"}}) do
      e.destroy()
    end
    local tiles = {}
    for x = a[1][1], a[2][1] do
      for y = a[1][2], a[2][2] do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end
    end
    surface.set_tiles(tiles)
  end
  local function make(name, x, y)
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true}
  end
  local vertex = make(BENCH.vertex, x0, y0)
  for i = 1, n do
    make(BENCH.tube, x0 + i, y0)
    make(BENCH.tube, x0, y0 + i)
  end
  local ends = {make(BENCH.end_station, x0 + n + 1, y0), make(BENCH.end_station, x0, y0 + n + 1)}
  local turbo = BENCH.chamber_pumps[1]
  make(turbo, x0, y0 - 1)
  make(turbo, x0 + n + 2, y0)
  make(turbo, x0, y0 + n + 2)
  -- The argon-ion laser touches the main chamber, with its frequency reference in its bay.
  local laser = make(BENCH.laser, x0 - 1, y0)
  local bench_bay = LaserBay.bay(laser)
  if bench_bay then bench_bay.insert{name = Fittings.FREQUENCY_REFERENCE, count = 1} end
  make(BENCH.recorder, x0 - 2, y0 - 1)
  make("electric-energy-interface", cx - 4, cy + 4)
  -- Its cooling water, from a pond with an offshore pump.
  water_supply(surface, force, laser, 5)
  local function connect(a, b)
    a.get_wire_connector(defines.wire_connector_id.pole_copper, true)
      .connect_to(b.get_wire_connector(defines.wire_connector_id.pole_copper, true), false)
  end
  local hub = make("substation", cx + 3, cy + 3)
  local east, south = hub, hub
  for i = 17, n + 14, 14 do
    local a, b = make("substation", cx + i, cy + 3), make("substation", cx + 3, cy + i)
    connect(east, a)
    connect(south, b)
    east, south = a, b
  end
  -- Two stacks a chamber: with the pendulum, every stage a prototype can use.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 2}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  local bay = LaserBay.bay(laser)
  if bay then
    bay.insert{name = Fittings.POCKELS_CELL, count = 1}
    bay.insert{name = Fittings.LASER_SERVO, count = 1}
  end
  -- Delay lines if they are the best arms its force knows (1.12), and otherwise cavities (1.13).
  local techs = force.technologies
  local delay = techs["gw-delay-lines-1"].researched and not techs["gw-fabry-perot-cavities"].researched
  vertex.insert{name = delay and Fittings.DELAY_LINE_MIRROR or Fittings.INPUT_TEST_MASS, count = 2}
  vertex.insert{name = Fittings.POWER_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.SIGNAL_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.MODE_CLEANER, count = 1}
  vertex.insert{name = Fittings.OUTPUT_MODE_CLEANER, count = 1}
  for _, e in pairs(ends) do
    e.insert{name = "gw-seismic-isolation-stack", count = 2}
    e.insert{name = Fittings.FUSED_SILICA_TEST_MASS, count = 1}
  end
  register_vertex(vertex)
  if not from_air then storage.vertices[vertex.unit_number].conditioned_hours = DEMO_AGE_HOURS end
  return vertex
end


-- Research every technology for a force. Milestones are left alone: they complete
-- themselves when a locked detector reaches their condition.
local function research_all(force)
  for _, t in ipairs(T.techs) do force.technologies[t.name].researched = true end
end

-- KAGRA's arms: 3 km, at 20 m a tube.
local KAGRA_ARM = 150

-- Research the KAGRA track (tech/kagra/) and everything it needs, and nothing else, so that
-- a KAGRA demo is what Kamioka built and not a detector of every era.
local function research_kagra(force)
  local function go(tech)
    if tech.researched then return end
    for _, p in pairs(tech.prerequisites) do go(p) end
    tech.researched = true
  end
  for _, t in ipairs(T.techs) do
    if t.era == "K" then go(force.technologies[t.name]) end
  end
end

-- A KAGRA-type demo: the KAGRA track researched, and a detector in tunnel with sapphire test
-- masses in cryostats, Type-A towers, cryocoolers and drainage (build_demo, opts.kagra).
local function build_kagra_demo(surface, origin, force, arm_tubes)
  research_kagra(force)
  return build_demo(surface, origin, force, arm_tubes or KAGRA_ARM, {kagra = true})
end

-- A demo detector with every technology researched and a running factory inside its L.
local function build_factory_demo(surface, origin, force, arm_tubes)
  local vertex, blocker = build_demo(surface, origin, force, arm_tubes)
  if not vertex then return nil, blocker end
  local ok
  ok, blocker = Factory.build(surface, force, vertex.position, arm_tubes)
  if not ok then return nil, blocker end
  research_all(force)
  return vertex
end

-- Everything needed to build one interferometer by hand with arms of `arm_tubes`,
-- including power: an infinite power source (a cheat item) and enough poles.
local function kit_contents(arm_tubes)
  local pumps = 2 * math.ceil(arm_tubes / 10)
  return {
    {KM.vertex, 1}, {KM.end_station, 2},
    {KM.tube, 2 * arm_tubes + 4}, {"gw-pump-turbo", pumps},
    {KM.laser, 1}, {KM.recorder, 1},
    {"gw-seismic-isolation-stack", 12}, {"gw-beam-splitter", 1},
    {Fittings.FUSED_SILICA_TEST_MASS, 2}, {Fittings.INGAAS_PHOTODETECTOR, 1},
    {Fittings.INPUT_TEST_MASS, 2}, {Fittings.POWER_RECYCLING_MIRROR, 1}, {Fittings.SIGNAL_RECYCLING_MIRROR, 1},
    {Fittings.MODE_CLEANER, 1}, {Fittings.OUTPUT_MODE_CLEANER, 1}, {Fittings.FREQUENCY_REFERENCE, 1},
    {Fittings.SQUEEZER, 1}, {Fittings.POCKELS_CELL, 1}, {Fittings.LASER_SERVO, 1}, {Fittings.KM_FILTER_CAVITY, 1},
    {Fittings.SEISMOMETER, 3 * Fittings.SEISMOMETERS_PER_STATION},
    {"electric-energy-interface", 1},
    {"substation", 2 * math.ceil((arm_tubes + 3) / 14) + 2},
    {"medium-electric-pole", 20},
    {"copper-cable", 100},
  }
end

-- An arm length from a command, within what a class allows.
function M.clamp_arm(class, n)
  return math.floor(math.max(class.min_arm, math.min(class.max_arm, n)))
end

M.build = build_demo
M.build_prototype = build_prototype_demo
M.build_factory = build_factory_demo
M.build_kagra = build_kagra_demo
M.research_kagra = research_kagra
M.KAGRA_ARM = KAGRA_ARM
M.research_all = research_all
M.kit_contents = kit_contents
return M
