--[[
Ready-made detectors for trying the mod and for the tests: a powered kilometre detector, a
prototype, the same with a running factory inside its L, and the kit to build one by hand.
]]

local T = require("shared.techtree")
local Factory = require("scripts.demo_factory")
local Envelope = require("scripts.detector.envelope")
local Fittings = require("scripts.detector.fittings")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local KM, BENCH, register_vertex = S.KM, S.BENCH, S.register_vertex
local DEMO_AGE_HOURS = Envelope.DEMO_AGE_HOURS

local M = {}

-- The tubes of a demo's filter cavity (scripts/detector/fittings.lua): long enough for the
-- kilometre filter cavity of 3.10.
local FILTER_CAVITY = Fittings.KM_FILTER_CAVITY_TUBES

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

-- Place a building of `size` tiles against a station's side, at the first free spot.
-- Returns it, or nil.
local function place_touching(surface, force, station, name, size)
  local c, reach = station.position, station.tile_width / 2 + size / 2
  local slide = station.tile_width / 2 + size / 2 - 1
  for _, side in ipairs({{0, -1}, {1, 0}, {0, 1}, {-1, 0}}) do
    for t = -slide, slide do
      local pos = {c.x + side[1] * reach + side[2] * t, c.y + side[2] * reach + side[1] * t}
      if surface.can_place_entity{name = name, position = pos, force = force} then
        return surface.create_entity{name = name, position = pos, force = force, raise_built = true}
      end
    end
  end
end
M.place_touching = place_touching

-- A KAGRA-type station: a cryostat, a Type-A tower, and a cryocooler with its cooling water.
local function kagra_station(surface, force, station)
  place_touching(surface, force, station, "gw-cryostat", 3)
  place_touching(surface, force, station, "gw-type-a-tower", 3)
  local cooler = place_touching(surface, force, station, "gw-cryocooler", 2)
  local water = cooler and place_touching(surface, force, cooler, "infinity-pipe", 1)
  if water then water.set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"} end
  return cooler and water
end

-- opts.valves: tiles of the east arm, counted from the vertex, that hold gate valves.
-- opts.kagra: build it KAGRA-type, underground with cryostats, Type-A towers, cryocoolers
-- and sapphire test masses, and drainage pumps along its east arm.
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
    {{cx - 3, cy - FILTER_CAVITY - 4}, {cx + 4, cy - 2}},   -- the filter cavity, north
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

  local vertex = make(KM.vertex, O.x, O.y)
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
  local east = make(KM.end_station, O.x + arm_tubes + 2 * REACH - 1, O.y)
  local south = make(KM.end_station, O.x, O.y + arm_tubes + 2 * REACH - 1)

  -- West of the vertex chamber, firing down the east arm through an input mode cleaner,
  -- with its frequency reference beside it.
  make(Fittings.MODE_CLEANER, cx - REACH, cy)
  make(KM.laser, cx - REACH - 2, cy)
  make(Fittings.FREQUENCY_REFERENCE, cx - REACH - 2.5, cy - 1.5)
  -- The squeezer against the chamber's north-west corner, and the filter cavity running
  -- north from its free side.
  make(Fittings.SQUEEZER, cx - 2, cy - 3)
  for i = 1, FILTER_CAVITY do make(KM.tube, O.x, O.y - (REACH - 1 + i)) end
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
    -- A KAGRA-type vertex needs its south side for a Type-A tower: run that chain west.
    table.insert(south_subs, kagra and {cx - 3, cy + i + 2} or {cx + 3, cy + i})
  end
  if kagra then
    -- One more past each end station, for its cryocooler.
    table.insert(east_subs, {cx + arm_tubes + 6, cy + 6})
    table.insert(south_subs, {cx + 6, cy + arm_tubes + 6})
  end
  chain(east_subs)
  chain(south_subs)

  -- Fill the chambers, with enough isolation stacks for every research level.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 4}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  vertex.insert{name = Fittings.INPUT_TEST_MASS, count = 2}
  vertex.insert{name = Fittings.POWER_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.SIGNAL_RECYCLING_MIRROR, count = 1}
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
-- to the north, the laser's cooling water in the corner between them, and the data box
-- beside that. from_air: let it pump down from air, as a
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
  -- The argon-ion laser touches the main chamber, with cooling water above it and its
  -- frequency reference nearby. A bench this small leaves no room for a mode cleaner.
  make(BENCH.laser, x0 - 1, y0)
  local water = make("infinity-pipe", x0 - 1, y0 - 1)
  if water then water.set_infinity_pipe_filter{name = "water", percentage = 1, mode = "at-least"} end
  make(Fittings.FREQUENCY_REFERENCE, x0 - 3, y0 - 1)
  make(BENCH.recorder, x0 - 2, y0 - 1)
  make("electric-energy-interface", cx - 4, cy + 4)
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
  vertex.insert{name = Fittings.INPUT_TEST_MASS, count = 2}
  vertex.insert{name = Fittings.POWER_RECYCLING_MIRROR, count = 1}
  vertex.insert{name = Fittings.SIGNAL_RECYCLING_MIRROR, count = 1}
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
    {Fittings.FUSED_SILICA_TEST_MASS, 2}, {"gw-photodetector", 1},
    {Fittings.INPUT_TEST_MASS, 2}, {Fittings.POWER_RECYCLING_MIRROR, 1}, {Fittings.SIGNAL_RECYCLING_MIRROR, 1},
    {Fittings.MODE_CLEANER, 1}, {Fittings.FREQUENCY_REFERENCE, 1}, {Fittings.SQUEEZER, 1},
    {Fittings.SEISMOMETER, 3 * Fittings.SEISMOMETERS_PER_STATION}, {KM.tube, FILTER_CAVITY},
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
M.research_all = research_all
M.kit_contents = kit_contents
return M
