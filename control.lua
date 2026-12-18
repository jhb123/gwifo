--[[
Gravitational Wave Interferometer: runtime.

Once a second, each vertex chamber (the beam splitter) is evaluated as a
Michelson interferometer after Weiss (1972), Fig. 1:

  laser -> vertex chamber (beam splitter) -> two perpendicular arms of beam tube
        -> end stations (test masses)

The script:
  1. finds two straight, perpendicular arms of beam tube ending in end stations,
  2. pumps each arm down from atmosphere using the powered vacuum pumps along it,
  3. checks the laser, the chamber contents and the data recorder,
  4. if all is well, "locks" the interferometer, adds up the noise budget from the
     paper's section 5, and rolls for detections. Each detection writes strain
     data (a science pack) into the data recorder.
]]

local UPDATE_TICKS = 60
local DT = UPDATE_TICKS / 60

local MIN_ARM_TUBES = 8
local ATMOSPHERE = 760          -- Torr
local LOCK_PRESSURE = 1e-6      -- Torr; above this, residual gas spoils the fringe
local PUMP_SPEED = 2            -- tube volumes per second, per powered pump
local OUTGASSING = 2e-9         -- Torr * tube volume / s, per tube
local ROUGHING_PRESSURE = 1e-2  -- above this, pumping is much faster (viscous flow)
local MIRROR_R = 0.995          -- delay-line mirror reflectivity, as in the paper

local DIRS = {{x = 0, y = -1}, {x = 1, y = 0}, {x = 0, y = 1}, {x = -1, y = 0}}
local DIR_NAMES = {"north", "east", "south", "west"}

local SOURCES = {
  {weight = 55, name = {"gw.source-bbh"}},
  {weight = 25, name = {"gw.source-bns"}},
  {weight = 12, name = {"gw.source-nsbh"}},
  {weight = 8,  name = {"gw.source-burst"}},
}

------------------------------------------------------------------------------
-- Storage
------------------------------------------------------------------------------

local function init_storage()
  storage.vertices = storage.vertices or {}
  storage.detections = storage.detections or 0
  storage.first_detection_done = storage.first_detection_done or false
end

local function register_vertex(entity)
  if not (entity and entity.valid and entity.name == "gw-vertex-chamber") then return end
  storage.vertices[entity.unit_number] = storage.vertices[entity.unit_number] or {
    entity = entity,
    arms = {},             -- [dir index] = {pressure = Torr, tubes = n}
    locked = false,
    cw_integration = 0,
    crab_detected = false,
    last = nil,            -- last evaluation, for the GUI
  }
end

local function scan_all_vertices()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = "gw-vertex-chamber"}) do
      register_vertex(e)
    end
  end
end

------------------------------------------------------------------------------
-- Tech levels
------------------------------------------------------------------------------

local function researched(force, name)
  local t = force.technologies[name]
  return t and t.researched
end

local function upgrades(force)
  local passes = 1
  if researched(force, "gw-delay-lines-3") then passes = 64
  elseif researched(force, "gw-delay-lines-2") then passes = 16
  elseif researched(force, "gw-delay-lines-1") then passes = 4 end

  local max_stages = 1
  if researched(force, "gw-seismic-isolation-2") then max_stages = 3
  elseif researched(force, "gw-seismic-isolation-1") then max_stages = 2 end

  return {
    passes = passes,
    max_stages = max_stages,
    uhv = researched(force, "gw-ultra-high-vacuum"),
    laser_watts = researched(force, "gw-high-power-laser") and 2.0 or 0.5,
    pulsar = researched(force, "gw-pulsar-search"),
  }
end

------------------------------------------------------------------------------
-- Geometry
------------------------------------------------------------------------------

local function tile_area(p, r)
  r = r or 0.3
  return {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
end

-- Walk outward from the vertex along one direction, counting beam tubes, and
-- look for an end station centred on the axis just past the last tube.
local function scan_arm(vertex, d)
  local surface = vertex.surface
  local p = {x = vertex.position.x + 2 * d.x, y = vertex.position.y + 2 * d.y}
  local n = 0
  while n < 2000 and surface.find_entity("gw-beam-tube", p) do
    n = n + 1
    p = {x = p.x + d.x, y = p.y + d.y}
  end
  if n == 0 then return nil end

  local arm = {tubes = n}
  local centre = {x = p.x + d.x, y = p.y + d.y}
  for _, es in pairs(surface.find_entities_filtered{name = "gw-end-station", area = tile_area(p)}) do
    if math.abs(es.position.x - centre.x) < 0.1 and math.abs(es.position.y - centre.y) < 0.1 then
      arm.end_station = es
    end
  end
  -- Arm length, centre of vertex to centre of end station, in tiles.
  arm.length = n + 3
  -- Rectangle covering the tubes, widened to catch pumps placed beside them.
  local first = {x = vertex.position.x + 2 * d.x, y = vertex.position.y + 2 * d.y}
  local last = {x = p.x - d.x, y = p.y - d.y}
  arm.pump_area = {
    {math.min(first.x, last.x) - 2.5, math.min(first.y, last.y) - 2.5},
    {math.max(first.x, last.x) + 2.5, math.max(first.y, last.y) + 2.5},
  }
  return arm
end

local function power_fraction(entity)
  local cap = entity.electric_buffer_size
  if not cap or cap <= 0 then return 0 end
  return math.min(1, entity.energy / cap)
end

local function count_item(entity, name)
  local inv = entity.get_inventory(defines.inventory.chest)
  return inv and inv.get_item_count(name) or 0
end

------------------------------------------------------------------------------
-- Vacuum
------------------------------------------------------------------------------

-- Integrate one arm's pressure over DT. Returns the pump count used.
local function pump_down(state, arm, pumps_power, up)
  local volume = arm.tubes + 2
  local speed = PUMP_SPEED * pumps_power * (up.uhv and 2 or 1)
  local floor = up.uhv and 1e-10 or 1e-9
  if speed <= 0 then
    -- No pumping: the arm slowly leaks back up.
    state.pressure = math.min(ATMOSPHERE, state.pressure * 1.05 + OUTGASSING * arm.tubes)
    return
  end
  local equilibrium = math.max(floor, OUTGASSING * arm.tubes / speed)
  if state.pressure > ROUGHING_PRESSURE then speed = speed * 10 end
  state.pressure = equilibrium + (state.pressure - equilibrium) * math.exp(-speed * DT / volume)
end

------------------------------------------------------------------------------
-- Noise budget (Weiss 1972, section 5). Terms are strain x tiles, in arbitrary
-- units; dividing by the mean arm length gives a strain-noise index.
------------------------------------------------------------------------------

local function noise_budget(ev, up)
  local b = up.passes
  local terms = {}
  -- 5.1 Amplitude (shot) noise: dx^2 ~ 1 / (P b^2 e^{-b(1-R)})
  terms.shot = 6.0 / (b * math.exp(-b * (1 - MIRROR_R) / 2) * math.sqrt(ev.laser_watts / 0.5))
  -- 5.2 Laser frequency noise couples through unequal arm lengths.
  terms.phase = 40 * ev.mismatch
  -- 5.3 Thermal noise of the suspended masses: a fixed floor in this model.
  terms.thermal = 0.5
  -- 5.5 Seismic noise; each isolation stage in series multiplies isolation.
  terms.seismic = 6.0 * 0.1 ^ (ev.stages - 1)
  -- 5.6 Residual gas (thermal-gradient and index-fluctuation noise).
  terms.gas = 2.0 * math.sqrt(ev.pressure / 1e-7)

  local sum, worst, worst_v = 0, nil, -1
  for k, v in pairs(terms) do
    sum = sum + v * v
    if v > worst_v then worst, worst_v = k, v end
  end
  local h = math.sqrt(sum) / ev.length
  return h, terms, worst
end

-- Detection rate scales with the volume of space surveyed: (1/h)^3.
local H_REF = 0.44       -- index of a basic 20-tile build
local RATE_REF = 1 / 40  -- events per second at H_REF
local RATE_CAP = 1.0

local function event_rate(h)
  return math.min(RATE_CAP, RATE_REF * (H_REF / h) ^ 3)
end

------------------------------------------------------------------------------
-- Evaluation
------------------------------------------------------------------------------

local function evaluate(v)
  local vertex = v.entity
  local surface = vertex.surface
  local force = vertex.force
  local up = upgrades(force)
  local ev = {problems = {}, up = up}

  -- Arms
  local arms = {}
  for i, d in ipairs(DIRS) do
    local arm = scan_arm(vertex, d)
    local state = v.arms[i]
    if arm and arm.end_station and arm.tubes >= MIN_ARM_TUBES then
      if not state or state.tubes ~= arm.tubes then
        state = {pressure = ATMOSPHERE, tubes = arm.tubes} -- new or rebuilt: vented
        v.arms[i] = state
      end
      arm.dir = i
      arm.state = state
      table.insert(arms, arm)
    else
      v.arms[i] = nil
    end
  end

  if #arms < 2 then
    table.insert(ev.problems, {"gw.problem-arms", MIN_ARM_TUBES})
  elseif #arms > 2 then
    table.insert(ev.problems, {"gw.problem-too-many-arms"})
  elseif (arms[1].dir - arms[2].dir) % 2 == 0 then
    table.insert(ev.problems, {"gw.problem-not-perpendicular"})
  end
  ev.arms = arms

  -- Vacuum, per arm. Each pump serves only one arm.
  local used = {}
  local worst_pressure = 0
  for _, arm in pairs(arms) do
    local pumps_power, pumps = 0, 0
    for _, p in pairs(surface.find_entities_filtered{name = "gw-vacuum-pump", area = arm.pump_area}) do
      if not used[p.unit_number] then
        used[p.unit_number] = true
        pumps = pumps + 1
        local f = power_fraction(p)
        if f > 0.5 then pumps_power = pumps_power + f end
      end
    end
    pump_down(arm.state, arm, pumps_power, up)
    arm.pumps = pumps
    arm.pumps_power = pumps_power
    worst_pressure = math.max(worst_pressure, arm.state.pressure)
  end
  ev.pressure = worst_pressure
  if #arms > 0 and worst_pressure > LOCK_PRESSURE then
    table.insert(ev.problems, {"gw.problem-vacuum", string.format("%.1e", worst_pressure)})
  end

  -- Laser
  local near = {
    {vertex.position.x - 4.5, vertex.position.y - 4.5},
    {vertex.position.x + 4.5, vertex.position.y + 4.5},
  }
  local laser_power = 0
  for _, l in pairs(surface.find_entities_filtered{name = "gw-laser", area = near}) do
    laser_power = math.max(laser_power, power_fraction(l))
  end
  ev.laser_watts = up.laser_watts * laser_power
  if laser_power <= 0.5 then
    table.insert(ev.problems, {"gw.problem-laser"})
  end

  -- Chamber contents. Effective isolation is set by the worst-isolated chamber.
  local stages = math.min(count_item(vertex, "gw-seismic-isolation-stack"), up.max_stages)
  if count_item(vertex, "gw-beam-splitter") < 1 then
    table.insert(ev.problems, {"gw.problem-beam-splitter"})
  end
  if count_item(vertex, "gw-photodetector") < 1 then
    table.insert(ev.problems, {"gw.problem-photodetector"})
  end
  for _, arm in pairs(arms) do
    local es = arm.end_station
    stages = math.min(stages, count_item(es, "gw-seismic-isolation-stack"), up.max_stages)
    if count_item(es, "gw-test-mass") < 1 then
      table.insert(ev.problems, {"gw.problem-test-mass", DIR_NAMES[arm.dir]})
    end
  end
  ev.stages = stages
  if stages < 1 then
    table.insert(ev.problems, {"gw.problem-isolation"})
  end

  -- Recorder
  ev.recorder = surface.find_entities_filtered{name = "gw-data-recorder", area = near}[1]
  if not ev.recorder then
    table.insert(ev.problems, {"gw.problem-recorder"})
  end

  if #ev.problems == 0 then
    local l1, l2 = arms[1].length, arms[2].length
    ev.length = (l1 + l2) / 2
    ev.mismatch = math.abs(l1 - l2) / ev.length
    ev.h, ev.terms, ev.limit = noise_budget(ev, up)
    ev.rate = event_rate(ev.h)
  end
  return ev
end

------------------------------------------------------------------------------
-- Detections
------------------------------------------------------------------------------

local function pick_source()
  local total = 0
  for _, s in pairs(SOURCES) do total = total + s.weight end
  local r = math.random() * total
  for _, s in pairs(SOURCES) do
    r = r - s.weight
    if r <= 0 then return s.name end
  end
  return SOURCES[1].name
end

local function gps(entity)
  return string.format("[gps=%d,%d,%s]", entity.position.x, entity.position.y, entity.surface.name)
end

local function record(v, ev, amount)
  local inserted = 0
  if ev.recorder and ev.recorder.valid then
    inserted = ev.recorder.insert{name = "gw-strain-data", count = amount}
  end
  return inserted
end

local function detect(v, ev)
  -- Sources uniform in volume: P(SNR > x) ~ (8/x)^3 above an SNR-8 threshold.
  local snr = 8 / (math.max(1e-6, math.random())) ^ (1 / 3)
  local data = 1 + math.floor(snr / 16)
  local got = record(v, ev, data)
  storage.detections = storage.detections + 1
  local vertex = v.entity
  local source = pick_source()

  rendering.draw_text{
    text = {"gw.flash", source, string.format("%.0f", snr)},
    surface = vertex.surface,
    target = {entity = vertex, offset = {0, -2.5}},
    color = {0.4, 1, 0.6},
    scale = 1.4,
    alignment = "center",
    time_to_live = 180,
  }

  if not storage.first_detection_done then
    storage.first_detection_done = true
    vertex.force.print({"gw.first-detection", source, string.format("%.1f", snr), gps(vertex)})
  elseif snr >= 30 then
    vertex.force.print({"gw.loud-detection", source, string.format("%.1f", snr), gps(vertex)})
  end
  if got < data then
    vertex.force.print({"gw.data-lost", gps(vertex)})
  end
end

-- Continuous-wave search: integrate signal power; the Crab pulsar shows up once
-- enough integration is banked (Weiss: about a day with a 1 km arm).
local CRAB_THRESHOLD = 1e6  -- about 10 minutes for a fully upgraded 24-tube demo

local function integrate_pulsar(v, ev)
  if v.crab_detected or not ev.up.pulsar then return end
  v.cw_integration = v.cw_integration + DT / (ev.h * ev.h)
  if v.cw_integration >= CRAB_THRESHOLD then
    v.crab_detected = true
    record(v, ev, 50)
    v.entity.force.print({"gw.crab-detected", gps(v.entity)})
  end
end

------------------------------------------------------------------------------
-- Visuals
------------------------------------------------------------------------------

local function draw_beams(v, ev)
  local vertex = v.entity
  for _, arm in pairs(ev.arms) do
    rendering.draw_line{
      surface = vertex.surface,
      from = vertex,
      to = arm.end_station,
      color = {0.2, 1, 0.3, 0.5},
      width = 3,
      time_to_live = UPDATE_TICKS + 2,
    }
  end
end

------------------------------------------------------------------------------
-- GUI: a panel beside the vertex chamber's inventory
------------------------------------------------------------------------------

local PANEL = "gw_status_panel"

local function fmt_terms(terms)
  local order = {"shot", "seismic", "gas", "phase", "thermal"}
  local out = {}
  for _, k in ipairs(order) do
    table.insert(out, {"", {"gw.term-" .. k}, string.format(": %.2f", terms[k])})
  end
  return out
end

local function fill_panel(frame, v)
  frame.clear()
  local ev = v.last
  if not ev then
    frame.add{type = "label", caption = {"gw.status-waiting"}}
    return
  end
  local function line(caption, style)
    local l = frame.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = 320
    if style then l.style.font = style end
    return l
  end

  if #ev.problems == 0 then
    line({"gw.status-locked"}, "default-bold")
  else
    line({"gw.status-unlocked"}, "default-bold")
    for _, p in pairs(ev.problems) do
      line({"", "[color=1,0.4,0.3]- [/color]", p})
    end
  end

  frame.add{type = "line"}
  for _, arm in pairs(ev.arms or {}) do
    line({"gw.arm-line", DIR_NAMES[arm.dir], arm.length, string.format("%.1e", arm.state.pressure),
          arm.pumps, string.format("%.1f", arm.pumps_power)})
  end
  line({"gw.config-line", ev.up.passes, ev.stages or 0, ev.up.max_stages,
        string.format("%.1f", ev.laser_watts or 0)})

  if ev.h then
    frame.add{type = "line"}
    line({"gw.sensitivity-line", string.format("%.1e", ev.h * 1e-19)})
    line({"gw.limit-line", {"gw.term-" .. ev.limit}})
    for _, t in pairs(fmt_terms(ev.terms)) do line({"", "    ", t}) end
    line({"gw.rate-line", string.format("%.1f", ev.rate * 60)})
    if ev.up.pulsar then
      local pct = v.crab_detected and 100 or math.min(100, 100 * v.cw_integration / CRAB_THRESHOLD)
      line({"gw.pulsar-line", string.format("%.0f", pct)})
    end
  end
  frame.add{type = "line"}
  line({"gw.total-line", storage.detections})
end

local function open_panel(player, entity)
  local rel = player.gui.relative
  if rel[PANEL] then rel[PANEL].destroy() end
  local frame = rel.add{
    type = "frame",
    name = PANEL,
    direction = "vertical",
    caption = {"gw.panel-title"},
    anchor = {
      gui = defines.relative_gui_type.container_gui,
      position = defines.relative_gui_position.right,
      name = "gw-vertex-chamber",
    },
  }
  frame.tags = {unit = entity.unit_number}
  local v = storage.vertices[entity.unit_number]
  if v then fill_panel(frame, v) end
end

local function refresh_panels()
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.relative[PANEL]
    if frame then
      local opened = player.opened
      if opened and opened.object_name == "LuaEntity" and opened.valid
        and opened.name == "gw-vertex-chamber" then
        local v = storage.vertices[opened.unit_number]
        if v then fill_panel(frame, v) end
      end
    end
  end
end

------------------------------------------------------------------------------
-- Main loop
------------------------------------------------------------------------------

local function update()
  for id, v in pairs(storage.vertices) do
    if not v.entity.valid then
      storage.vertices[id] = nil
    else
      local ev = evaluate(v)
      v.last = ev
      local was_locked = v.locked
      v.locked = #ev.problems == 0
      if v.locked then
        if not was_locked then
          v.entity.force.print({"gw.locked", gps(v.entity)})
        end
        draw_beams(v, ev)
        -- Poisson arrivals over DT
        if math.random() < 1 - math.exp(-ev.rate * DT) then
          detect(v, ev)
        end
        integrate_pulsar(v, ev)
      end
    end
  end
  refresh_panels()
end

------------------------------------------------------------------------------
-- Demo builder: a complete, powered interferometer beside the player.
------------------------------------------------------------------------------

local function build_demo(surface, origin, force, arm_tubes)
  arm_tubes = arm_tubes or 24
  local cx, cy = math.floor(origin.x), math.floor(origin.y)
  local O = {x = cx + 0.5, y = cy + 0.5}
  local span = arm_tubes + 6

  -- Refuse to bulldoze anything the player built; clear trees and rocks.
  local area = {{cx - 8, cy - 7}, {cx + span + 3, cy + span + 3}}
  for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
    if e.type ~= "character" then return nil, e end
  end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    e.destroy()
  end
  local tiles = {}
  for x = area[1][1], area[2][1] do
    for y = area[1][2], area[2][2] do
      table.insert(tiles, {name = "refined-concrete", position = {x, y}})
    end
  end
  surface.set_tiles(tiles)

  local function make(name, x, y)
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true}
  end

  local vertex = make("gw-vertex-chamber", O.x, O.y)
  for i = 1, arm_tubes do
    make("gw-beam-tube", O.x + 1 + i, O.y)   -- east arm
    make("gw-beam-tube", O.x, O.y + 1 + i)   -- south arm
  end
  local east = make("gw-end-station", O.x + arm_tubes + 3, O.y)
  local south = make("gw-end-station", O.x, O.y + arm_tubes + 3)

  make("gw-laser", cx - 2, cy)
  make("gw-data-recorder", O.x, O.y - 2)

  -- Vacuum pumps every 10 tiles, beside each arm.
  for i = 6, arm_tubes, 10 do
    make("gw-vacuum-pump", cx + 2 + i, cy - 1)
    make("gw-vacuum-pump", cx - 1, cy + 2 + i)
  end

  -- Power: an infinite source and two chains of substations.
  make("electric-energy-interface", cx - 4, cy - 3)
  local hub = make("substation", cx - 2, cy - 3)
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
    table.insert(east_subs, {cx + i, cy + 2})
    table.insert(south_subs, {cx + 2, cy + i})
  end
  chain(east_subs)
  chain(south_subs)

  -- Fill the chambers.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 3}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  for _, es in pairs({east, south}) do
    es.insert{name = "gw-seismic-isolation-stack", count = 3}
    es.insert{name = "gw-test-mass", count = 1}
  end
  register_vertex(vertex)
  return vertex
end

------------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------------

local function on_built(event)
  register_vertex(event.entity)
end

local build_filter = {{filter = "name", name = "gw-vertex-chamber"}}

script.on_init(function()
  init_storage()
  scan_all_vertices()
end)

script.on_configuration_changed(function()
  init_storage()
  scan_all_vertices()
end)

script.on_event(defines.events.on_built_entity, on_built, build_filter)
script.on_event(defines.events.on_robot_built_entity, on_built, build_filter)
script.on_event(defines.events.script_raised_built, on_built, build_filter)
script.on_event(defines.events.script_raised_revive, on_built, build_filter)

script.on_nth_tick(UPDATE_TICKS, update)

script.on_event(defines.events.on_gui_opened, function(event)
  local e = event.entity
  if e and e.valid and e.name == "gw-vertex-chamber" then
    register_vertex(e)
    open_panel(game.get_player(event.player_index), e)
  end
end)

script.on_event(defines.events.on_gui_closed, function(event)
  local e = event.entity
  if e and e.valid and e.name == "gw-vertex-chamber" then
    local frame = game.get_player(event.player_index).gui.relative[PANEL]
    if frame then frame.destroy() end
  end
end)

commands.add_command("gw-demo", {"gw.command-demo"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or 24
  n = math.max(MIN_ARM_TUBES, math.min(200, n))
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_demo(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-kit", {"gw.command-kit"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  for name, count in pairs({
    ["gw-beam-tube"] = 100, ["gw-vacuum-pump"] = 6, ["gw-laser"] = 1,
    ["gw-vertex-chamber"] = 1, ["gw-end-station"] = 2, ["gw-data-recorder"] = 1,
    ["gw-seismic-isolation-stack"] = 9, ["gw-beam-splitter"] = 1,
    ["gw-test-mass"] = 2, ["gw-photodetector"] = 1,
  }) do
    player.insert{name = name, count = count}
  end
end)

remote.add_interface("gwifo", {
  build_demo = function(surface_index, x, y, arm_tubes)
    local vertex = build_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex.unit_number
  end,
  status = function()
    local out = {}
    for id, v in pairs(storage.vertices) do
      local ev = v.last
      out[id] = ev and {
        locked = v.locked,
        problems = #ev.problems,
        pressure = ev.pressure,
        h = ev.h,
        rate = ev.rate,
        limit = ev.limit,
        passes = ev.up.passes,
        stages = ev.stages,
      } or {}
    end
    return {vertices = out, detections = storage.detections}
  end,
})
