--[[
Gravitational Wave Interferometer: runtime.

Once a second, each vertex chamber (the beam splitter) is evaluated as a
Michelson interferometer after Weiss (1972), Fig. 1:

  laser -> vertex chamber (beam splitter) -> two perpendicular arms of beam tube
        -> end stations (test masses)

The script:
  1. finds two straight, perpendicular arms of beam tube ending in end stations,
  2. pumps each arm down from atmosphere using the powered vacuum pumps along it,
  3. checks the laser, the chamber contents, and the data recorder,
  4. if all is well, locks the interferometer, computes its noise curve
     (scripts/noise.lua) and inspiral range, and rolls for detections. Each
     detection writes strain data (a science pack) into the data recorder,
  5. completes milestone technologies when the detector reaches their range.

The factory itself is a noise source: machines, trains, explosions, rocket launches,
and biter nests shake the ground under the test masses (scripts/environment.lua).

Detector parameters come from researched technologies (shared/techtree.lua).
]]

local T = require("shared.techtree")
local N = require("scripts.noise")
local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Factory = require("scripts.demo_factory")

local UPDATE_TICKS = 60
local DT = UPDATE_TICKS / 60

local MIN_ARM_TUBES = 8
-- From a chamber's centre to the centre of the first tile outside it: 3 for 5x5.
local REACH = (prototypes.entity["gw-vertex-chamber"].tile_width + 1) / 2
local MAX_ARM_TUBES = 2000      -- 40 km at 20 m a tile: Cosmic Explorer
local ATMOSPHERE = 760          -- Torr
local LOCK_PRESSURE = 1e-6      -- Torr; above this, residual gas spoils the fringe
local PUMP_SPEED = 2            -- tube volumes per second, per powered pump
local OUTGASSING = 2e-9         -- Torr * tube volume / s, per tube
local ROUGHING_PRESSURE = 1e-2  -- above this, pumping is much faster (viscous flow)
local RELOCK_TICKS = 600        -- time to reacquire lock after a parametric instability
local PI_LOCK_LOSS_RATE = 1 / 60

local DIRS = {{x = 0, y = -1}, {x = 1, y = 0}, {x = 0, y = 1}, {x = -1, y = 0}}
local DIR_NAMES = {"north", "east", "south", "west"}

local SOURCES = {
  {weight = 55, name = {"gw.source-bbh"}},
  {weight = 25, name = {"gw.source-bns"}},
  {weight = 12, name = {"gw.source-nsbh"}},
  {weight = 8,  name = {"gw.source-burst"}},
}

-- Detection rate goes as range cubed (volume of space surveyed), referred to the
-- unupgraded 24-tube demo at about 4 detections a minute.
local RATE_REF = 1 / 15
local RATE_CAP = 1.0
local RANGE_REF = N.range(N.curve(T.defaults,
  {length = 27, stages = 1, pressure = 1e-8, mismatch = 0, laser_fraction = 1}))

-- Crab pulsar (NP 0532) at 60.4 Hz: integrate 1/h^2 until the threshold. A fully
-- upgraded 1972-style detector with 24-tube arms takes about 10 minutes.
local CRAB_FREQ = N.CRAB_FREQ
local CRAB_THRESHOLD = 1.2e8

-- Small transients from the enemy, in kg TNT-equivalent of ground shaking (game choice).
local SPAWN_KG = 0.05       -- a biter born from a nest
local NEST_DEATH_KG = 5     -- a nest's death throes

------------------------------------------------------------------------------
-- Storage
------------------------------------------------------------------------------

local function init_storage()
  storage.vertices = storage.vertices or {}
  storage.detections = storage.detections or 0
  storage.detections_by_force = storage.detections_by_force or {}
  storage.first_detection_done = storage.first_detection_done or false
  Env.init()
end

local function register_vertex(entity)
  if not (entity and entity.valid and entity.name == "gw-vertex-chamber") then return end
  storage.vertices[entity.unit_number] = storage.vertices[entity.unit_number] or {
    entity = entity,
    unit = entity.unit_number,
    arms = {},             -- [dir index] = {pressure = Torr, tubes = n}
    locked = false,
    relock_until = 0,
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

local function params_for(force)
  local techs = force.technologies
  return T.detector_params(function(name)
    local t = techs[name]
    return t and t.researched
  end)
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
  local p = {x = vertex.position.x + REACH * d.x, y = vertex.position.y + REACH * d.y}
  local n = 0
  while n < MAX_ARM_TUBES and surface.find_entity("gw-beam-tube", p) do
    n = n + 1
    p = {x = p.x + d.x, y = p.y + d.y}
  end
  if n == 0 then return nil end

  local arm = {tubes = n}
  -- p is one past the last tube; the end station's centre is REACH past the last tube.
  local centre = {x = p.x + (REACH - 1) * d.x, y = p.y + (REACH - 1) * d.y}
  for _, es in pairs(surface.find_entities_filtered{name = "gw-end-station", area = tile_area(centre)}) do
    if math.abs(es.position.x - centre.x) < 0.1 and math.abs(es.position.y - centre.y) < 0.1 then
      arm.end_station = es
    end
  end
  arm.length = n + 2 * REACH - 1  -- centre of vertex to centre of end station, in tiles
  local first = {x = vertex.position.x + REACH * d.x, y = vertex.position.y + REACH * d.y}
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

local function pump_down(state, arm, pumps_power, p)
  local volume = arm.tubes + 2
  local speed = PUMP_SPEED * pumps_power * (p.uhv and 2 or 1)
  local floor = p.uhv and 1e-10 or 1e-9
  if speed <= 0 then
    state.pressure = math.min(ATMOSPHERE, state.pressure * 1.05 + OUTGASSING * arm.tubes)
    return
  end
  local equilibrium = math.max(floor, OUTGASSING * arm.tubes / speed)
  if state.pressure > ROUGHING_PRESSURE then speed = speed * 10 end
  state.pressure = equilibrium + (state.pressure - equilibrium) * math.exp(-speed * DT / volume)
end

------------------------------------------------------------------------------
-- Evaluation
------------------------------------------------------------------------------

local function evaluate(v)
  local vertex = v.entity
  local surface = vertex.surface
  local p = params_for(vertex.force)
  local ev = {problems = {}, p = p}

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
    for _, pump in pairs(surface.find_entities_filtered{name = "gw-vacuum-pump", area = arm.pump_area}) do
      if not used[pump.unit_number] then
        used[pump.unit_number] = true
        pumps = pumps + 1
        local f = power_fraction(pump)
        if f > 0.5 then pumps_power = pumps_power + f end
      end
    end
    pump_down(arm.state, arm, pumps_power, p)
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
    {vertex.position.x - REACH - 2.5, vertex.position.y - REACH - 2.5},
    {vertex.position.x + REACH + 2.5, vertex.position.y + REACH + 2.5},
  }
  local laser_power = 0
  for _, l in pairs(surface.find_entities_filtered{name = "gw-laser", area = near}) do
    laser_power = math.max(laser_power, power_fraction(l))
  end
  ev.laser_fraction = laser_power
  if laser_power <= 0.5 then
    table.insert(ev.problems, {"gw.problem-laser"})
  end

  -- Chamber contents. Effective isolation is set by the worst-isolated chamber.
  local stages = math.min(count_item(vertex, "gw-seismic-isolation-stack"), p.max_stages)
  if count_item(vertex, "gw-beam-splitter") < 1 then
    table.insert(ev.problems, {"gw.problem-beam-splitter"})
  end
  if count_item(vertex, "gw-photodetector") < 1 then
    table.insert(ev.problems, {"gw.problem-photodetector"})
  end
  for _, arm in pairs(arms) do
    local es = arm.end_station
    stages = math.min(stages, count_item(es, "gw-seismic-isolation-stack"), p.max_stages)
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

  -- Noise curve: computed whenever the arms exist, so the plot shows what the
  -- detector would do even while it is still pumping down.
  if #arms == 2 and (arms[1].dir - arms[2].dir) % 2 == 1 then
    local l1, l2 = arms[1].length, arms[2].length
    local length = (l1 + l2) / 2
    -- The factory's noise at the three test-mass stations: the vertex holds both
    -- input masses, each end station one end mass.
    local d1, d2 = DIRS[arms[1].dir], DIRS[arms[2].dir]
    local stations = {
      {x = vertex.position.x, y = vertex.position.y, arms = {d1, d2}},
      {x = arms[1].end_station.position.x, y = arms[1].end_station.position.y, arms = {d1}},
      {x = arms[2].end_station.position.x, y = arms[2].end_station.position.y, arms = {d2}},
    }
    Env.set_vertex(v.unit, surface.index, stations)
    ev.env, ev.env_info = Env.spectrum(v.unit, DT)
    ev.config = {
      length = length,
      mismatch = math.abs(l1 - l2) / length,
      stages = math.max(stages, 0),
      laser_fraction = math.max(laser_power, 0.01),
      pressure = math.max(worst_pressure, 1e-12),
      env = ev.env,
    }
    ev.curve = N.curve(p, ev.config)
    ev.range = N.range(ev.curve)
    ev.limit, ev.limit_freq = N.limiting_term(ev.curve)
    ev.rate = math.min(RATE_CAP, RATE_REF * (ev.range / RANGE_REF) ^ 3)
  else
    Env.remove_vertex(v.unit)
  end

  if #ev.problems == 0 and game.tick < v.relock_until then
    table.insert(ev.problems, {"gw.problem-relocking", math.ceil((v.relock_until - game.tick) / 60)})
  end
  return ev
end

------------------------------------------------------------------------------
-- Detections and milestones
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

local function record(ev, amount)
  if ev.recorder and ev.recorder.valid then
    return ev.recorder.insert{name = "gw-strain-data", count = amount}
  end
  return 0
end

local function detect(v, ev)
  -- Sources uniform in volume: P(SNR > x) ~ (8/x)^3 above an SNR-8 threshold.
  local snr = 8 / (math.max(1e-6, math.random())) ^ (1 / 3)
  local data = 1 + math.floor(snr / 16)
  local got = record(ev, data)
  local vertex = v.entity
  local force = vertex.force
  storage.detections = storage.detections + 1
  storage.detections_by_force[force.index] = (storage.detections_by_force[force.index] or 0) + 1
  local source = pick_source()

  -- One label at a time: at high rates new detections arrive before old labels fade.
  if v.label and v.label.valid then v.label.destroy() end
  v.label = rendering.draw_text{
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
    force.print({"gw.first-detection", source, string.format("%.1f", snr), gps(vertex)})
  elseif snr >= 30 then
    force.print({"gw.loud-detection", source, string.format("%.1f", snr), gps(vertex)})
  end
  if got < data then
    force.print({"gw.data-lost", gps(vertex)})
  end
end

local function integrate_pulsar(v, ev)
  if v.crab_detected or not ev.p.pulsar then return end
  -- A narrow-band search: the noise at exactly the pulsar's frequency, so a spectral
  -- line from the factory counts only as far as its tail reaches 60.4 Hz.
  local h = N.total_at(CRAB_FREQ, ev.p, ev.config, ev.curve.optics)
  v.cw_integration = v.cw_integration + DT / (h * h)
  if v.cw_integration >= CRAB_THRESHOLD then
    v.crab_detected = true
    record(ev, 50)
    v.entity.force.print({"gw.crab-detected", gps(v.entity)})
  end
end

local function prerequisites_done(tech)
  for _, pre in pairs(tech.prerequisites) do
    if not pre.researched then return false end
  end
  return true
end

-- Complete any milestone whose condition the force now meets.
local function check_milestones(force, best_range)
  for _, m in ipairs(T.milestones) do
    local tech = force.technologies[m.name]
    if tech and not tech.researched and prerequisites_done(tech) then
      local met
      if m.first_detection then
        met = (storage.detections_by_force[force.index] or 0) > 0
      else
        met = best_range and best_range >= m.range
      end
      if met then
        tech.researched = true
        force.print({"gw.milestone-reached", {"technology-name." .. m.name}})
      end
    end
  end
end

------------------------------------------------------------------------------
-- Visuals
------------------------------------------------------------------------------

-- Status lamps on top of the beam tubes: steady green while the detector is locked,
-- flashing red while it is not. One every LAMP_SPACING tubes, and on the first and
-- last tube of each arm.
local LAMP_SPACING = 10
local LAMP_OFFSETS = prototypes.mod_data["gw-lamp-offsets"].data
local LAMP_COLOURS = {green = {0.2, 1, 0.3}, red = {1, 0.15, 0.1}}

-- Each entry of v.lamps.objects is a {lamp, light} pair. Saves from before the off
-- lamp hold the render objects themselves. Test with object_name: indexing a render
-- object with a key it lacks, such as lamp, is an error.
local function is_render_object(obj)
  return obj.object_name == "LuaRenderObject"
end

local function clear_lamps(v)
  for _, obj in pairs(v.lamps and v.lamps.objects or {}) do
    for _, o in pairs(is_render_object(obj) and {obj} or {obj.lamp, obj.light}) do
      if o.valid then o.destroy() end
    end
  end
  v.lamps = nil
end

local function update_lamps(v, ev)
  local vertex = v.entity
  local colour = v.locked and "green" or "red"
  local key = colour
  for _, arm in pairs(ev.arms) do key = key .. ";" .. arm.dir .. ":" .. arm.tubes end
  local stale = v.lamps and v.lamps.objects[1] and is_render_object(v.lamps.objects[1])
  if stale or not (v.lamps and v.lamps.key == key) then
    clear_lamps(v)
    local objects = {}
    for _, arm in pairs(ev.arms) do
      local d = DIRS[arm.dir]
      for k = 0, arm.tubes - 1 do
        if k == 0 or k == arm.tubes - 1 or k % LAMP_SPACING == math.floor(LAMP_SPACING / 2) then
          local p = {x = vertex.position.x + (REACH + k) * d.x, y = vertex.position.y + (REACH + k) * d.y}
          local tube = vertex.surface.find_entity("gw-beam-tube", p)
          if tube then
            table.insert(objects, {
              lamp = rendering.draw_sprite{
                sprite = "gw-arm-lamp-" .. colour, target = tube, surface = vertex.surface,
                render_layer = "higher-object-under"},
              light = rendering.draw_light{
                sprite = "utility/light_small", target = {entity = tube, offset = LAMP_OFFSETS[colour]},
                surface = vertex.surface, color = LAMP_COLOURS[colour], intensity = 0.9, scale = 0.7,
                minimum_darkness = 0.2}})
          end
        end
      end
    end
    v.lamps = {key = key, objects = objects}
  end
  -- Red lamps flash, a second on and a second off. Between flashes the lamp shows
  -- unlit rather than vanishing.
  local on = colour == "green" or math.floor(game.tick / UPDATE_TICKS) % 2 == 0
  local sprite = on and "gw-arm-lamp-" .. colour or "gw-arm-lamp-off"
  for _, obj in pairs(v.lamps.objects) do
    if obj.lamp.valid then obj.lamp.sprite = sprite end
    if obj.light.valid then obj.light.visible = on end
  end
end

------------------------------------------------------------------------------
-- GUI: a panel beside the vertex chamber's inventory
------------------------------------------------------------------------------

local PANEL = "gw_status_panel"

local function fmt_range(mpc)
  if mpc >= 1000 then return string.format("%.2f Gpc", mpc / 1000) end
  if mpc >= 1 then return string.format("%.0f Mpc", mpc) end
  if mpc >= 1e-3 then return string.format("%.0f kpc", mpc * 1000) end
  return string.format("%.1f kpc", mpc * 1000)
end

-- A contributor's label, "kind|name", as a localised name.
local function source_name(label)
  local kind, name = label:match("^([^|]+)|(.*)$")
  if kind == "blast" then return {"gw.pem-" .. name} end
  if kind == "launch" then return {"gw.pem-launch"} end
  if name and prototypes.entity[name] then return prototypes.entity[name].localised_name end
  return label
end

-- Physical environment monitoring, as LIGO calls it: what in the factory the
-- detector hears, and where. Returns the panel's captions, title first.
local function pem_rows(v, ev)
  local env = ev.env
  if not env then return nil end
  local rows = {{"gw.pem-title", string.format("%.2g", env.v_rms * 1e6)}}
  if #env.top == 0 then
    rows[2] = {"gw.pem-quiet"}
    return rows
  end
  for _, t in ipairs(env.top) do
    local kind, name = t.label:match("^([^|]+)|(.*)$")
    local where = ""
    if kind and kind ~= "blast" and kind ~= "launch" and kind ~= "train" then
      local e = Env.loudest(v.unit, kind, name)
      if e then where = gps(e) end
    end
    rows[#rows + 1] = {"gw.pem-line", source_name(t.label), string.format("%.0f", 100 * t.share), where}
  end
  return rows
end

local function add_pem(frame, line, v, ev)
  local rows = pem_rows(v, ev)
  if not rows then return end
  frame.add{type = "line"}
  for i, caption in ipairs(rows) do line(frame, caption, i == 1 and "default-bold" or nil) end
end

local function build_panel(player, frame, v)
  frame.clear()
  local ev = v.last
  if not ev then
    frame.add{type = "label", caption = {"gw.status-waiting"}}
    return
  end
  local function line(parent, caption, font, color)
    local l = parent.add{type = "label", caption = caption}
    l.style.single_line = false
    l.style.maximal_width = Plot.CAMERA_WIDTH
    if font then l.style.font = font end
    if color then l.style.font_color = color end
    return l
  end

  if #ev.problems == 0 then
    line(frame, {"gw.status-locked"}, "default-bold")
  else
    line(frame, {"gw.status-unlocked"}, "default-bold")
    for _, pr in pairs(ev.problems) do
      line(frame, {"", "[color=1,0.4,0.3]- [/color]", pr})
    end
  end

  if ev.curve then
    local surface_index, position = Plot.camera_target(v.unit)
    -- The camera's size is in GUI pixels, which the display scale enlarges, but its
    -- zoom is in screen pixels. Scale the zoom too, or a high-DPI screen shows twice
    -- the area and the plot shrinks into the middle.
    local cam = frame.add{type = "camera", surface_index = surface_index, position = position,
                          zoom = Plot.CAMERA_ZOOM * player.display_scale}
    cam.style.width = Plot.CAMERA_WIDTH
    cam.style.height = Plot.CAMERA_HEIGHT

    local legend = frame.add{type = "table", column_count = 3}
    for _, k in ipairs(N.TERMS) do
      line(legend, {"gw.term-" .. k}, nil, N.COLORS[k])
    end
    line(frame, {"gw.term-total"}, nil, N.COLORS.total)

    frame.add{type = "line"}
    line(frame, {"gw.range-line", fmt_range(ev.range)}, "default-bold")
    line(frame, {"gw.limit-line", {"gw.term-" .. ev.limit}, string.format("%.0f", ev.limit_freq)})
    if #ev.problems == 0 then
      line(frame, {"gw.rate-line", string.format("%.1f", ev.rate * 60)})
    end
    local o = ev.curve.optics
    line(frame, {"gw.optics-line", string.format("%.3g", o.arm_power), string.format("%.3g", o.gain),
                 ev.stages, ev.p.max_stages})
    if o.pi_unstable then line(frame, {"gw.pi-warning"}, nil, {1, 0.6, 0.3}) end
    if ev.p.pulsar then
      local pct = v.crab_detected and 100 or math.min(100, 100 * v.cw_integration / CRAB_THRESHOLD)
      line(frame, {"gw.pulsar-line", string.format("%.0f", pct)})
    end
    add_pem(frame, line, v, ev)
  end

  frame.add{type = "line"}
  for _, arm in pairs(ev.arms or {}) do
    line(frame, {"gw.arm-line", DIR_NAMES[arm.dir], arm.length, string.format("%.1e", arm.state.pressure),
                 arm.pumps, string.format("%.1f", arm.pumps_power)})
  end
  line(frame, {"gw.total-line", storage.detections})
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
  local v = storage.vertices[entity.unit_number]
  if v then
    if v.last and v.last.curve then Plot.draw(v.unit, v.last.curve) end
    build_panel(player, frame, v)
  end
end

local function refresh_panels()
  local drawn = {}
  for _, player in pairs(game.connected_players) do
    local frame = player.gui.relative[PANEL]
    local opened = player.opened
    if frame and opened and opened.object_name == "LuaEntity" and opened.valid
      and opened.name == "gw-vertex-chamber" then
      local v = storage.vertices[opened.unit_number]
      if v then
        if not drawn[v.unit] and v.last and v.last.curve then
          Plot.draw(v.unit, v.last.curve)
          drawn[v.unit] = true
        end
        build_panel(player, frame, v)
      end
    end
  end
end

------------------------------------------------------------------------------
-- Main loop
------------------------------------------------------------------------------

local function update()
  local best_range = {}
  for id, v in pairs(storage.vertices) do
    if not v.entity.valid then
      clear_lamps(v)
      Plot.clear(id)
      Env.remove_vertex(id)
      storage.vertices[id] = nil
    else
      local ev = evaluate(v)
      v.last = ev
      local force = v.entity.force
      local was_locked = v.locked
      v.locked = #ev.problems == 0
      local loss = ev.env_info and ev.env_info.lock_loss
      if v.locked and loss then
        -- Ground motion beyond what the servos can follow, as an earthquake does at LIGO.
        v.locked = false
        v.relock_until = game.tick + RELOCK_TICKS
        local where, tag = loss.where, ""
        if where and where.object_name then          -- an entity: a rocket silo
          if where.valid then tag = gps(where) end
        elseif where then                            -- a position: a blast
          tag = string.format("[gps=%d,%d,%s]", where.x, where.y, v.entity.surface.name)
        end
        force.print({"gw.env-lock-loss-" .. loss.reason, string.format("%.2g", loss.ppv * 1000), tag})
      end
      if v.locked then
        if not was_locked then force.print({"gw.locked", gps(v.entity)}) end
        if ev.curve.optics.pi_unstable and math.random() < PI_LOCK_LOSS_RATE * DT then
          v.locked = false
          v.relock_until = game.tick + RELOCK_TICKS
          force.print({"gw.pi-lock-loss", gps(v.entity)})
        else
          if math.random() < 1 - math.exp(-ev.rate * DT) then detect(v, ev) end
          integrate_pulsar(v, ev)
          best_range[force.index] = math.max(best_range[force.index] or 0, ev.range)
        end
      end
    end
  end
  for _, v in pairs(storage.vertices) do
    if v.entity.valid and v.last then update_lamps(v, v.last) end
  end
  Env.expire_transients()
  for _, force in pairs(game.forces) do
    check_milestones(force, best_range[force.index])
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

  -- The site: a block round the vertex and a strip along each arm.
  local areas = {
    {{cx - 8, cy - 7}, {cx + 8, cy + 8}},
    {{cx + 2, cy - 3}, {cx + span + 3, cy + 4}},
    {{cx - 3, cy + 2}, {cx + 4, cy + span + 3}},
  }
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
        tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}}
      end
    end
    surface.set_tiles(tiles)
  end

  local function make(name, x, y)
    return surface.create_entity{name = name, position = {x, y}, force = force, raise_built = true}
  end

  local vertex = make("gw-vertex-chamber", O.x, O.y)
  for i = 1, arm_tubes do
    make("gw-beam-tube", O.x + REACH - 1 + i, O.y)   -- east arm
    make("gw-beam-tube", O.x, O.y + REACH - 1 + i)   -- south arm
  end
  local east = make("gw-end-station", O.x + arm_tubes + 2 * REACH - 1, O.y)
  local south = make("gw-end-station", O.x, O.y + arm_tubes + 2 * REACH - 1)

  make("gw-laser", cx - REACH, cy)
  -- South-west of the vertex: the chamber's gantry would hide it to the north.
  make("gw-data-recorder", O.x - REACH, O.y + REACH)

  -- Vacuum pumps every 10 tiles, beside each arm.
  for i = 6, arm_tubes, 10 do
    make("gw-vacuum-pump", cx + 2 + i, cy - 1)
    make("gw-vacuum-pump", cx - 1, cy + 2 + i)
  end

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
    table.insert(east_subs, {cx + i, cy + 2})
    table.insert(south_subs, {cx + 2, cy + i})
  end
  chain(east_subs)
  chain(south_subs)

  -- Fill the chambers, with enough isolation stacks for every research level.
  vertex.insert{name = "gw-seismic-isolation-stack", count = 4}
  vertex.insert{name = "gw-beam-splitter", count = 1}
  vertex.insert{name = "gw-photodetector", count = 1}
  for _, es in pairs({east, south}) do
    es.insert{name = "gw-seismic-isolation-stack", count = 4}
    es.insert{name = "gw-test-mass", count = 1}
  end
  register_vertex(vertex)
  return vertex
end

------------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------------

-- Beam tubes may only run in straight lines. A tube (or tube ghost) is refused if
-- it would join tubes on both axes, or turn a neighbouring tube into a corner or T.
-- The detector's arm walk is straight anyway, so this only stops players building
-- arms that look connected but can never work.
local TUBE = "gw-beam-tube"
local AXES = {{{x = 1, y = 0}, {x = -1, y = 0}}, {{x = 0, y = 1}, {x = 0, y = -1}}}

local function tube_at(surface, p)
  return surface.find_entity(TUBE, p)
    or surface.find_entities_filtered{position = p, ghost_name = TUBE, limit = 1}[1]
end

-- Which axes (1 = east-west, 2 = north-south) have a tube beside position p.
local function tube_axes(surface, p)
  local axes = {}
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      if tube_at(surface, {x = p.x + d.x, y = p.y + d.y}) then axes[a] = true end
    end
  end
  return axes
end

local function makes_kink(entity)
  local surface, p = entity.surface, entity.position
  local axes = tube_axes(surface, p)
  if axes[1] and axes[2] then return true end
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      local q = {x = p.x + d.x, y = p.y + d.y}
      if tube_at(surface, q) and tube_axes(surface, q)[3 - a] then return true end
    end
  end
  return false
end

-- Undo a kinked tube: give the item back to whoever placed it, or spill it.
local function refuse_tube(event, entity)
  local surface, position, force = entity.surface, entity.position, entity.force
  local ghost = entity.type == "entity-ghost"
  local stack = {name = TUBE, count = 1, quality = entity.quality.name}
  local player = event.player_index and game.get_player(event.player_index)
  entity.destroy()
  if player then
    player.create_local_flying_text{text = {"gw.tube-kink"}, create_at_cursor = true}
    player.play_sound{path = "utility/cannot_build"}
  elseif not ghost then
    force.print({"gw.tube-kink-robot", string.format("[gps=%d,%d,%s]", position.x, position.y, surface.name)})
  end
  if ghost then return end
  local inserted = 0
  if player then
    inserted = player.insert(stack)
  elseif event.robot and event.robot.valid then
    local cargo = event.robot.get_inventory(defines.inventory.robot_cargo)
    inserted = cargo and cargo.insert(stack) or 0
  end
  if inserted == 0 then
    surface.spill_item_stack{position = position, stack = stack, force = force, allow_belts = false}
  end
end

local function on_built(event)
  local e = event.entity
  if not (e and e.valid) then return end
  if e.name == TUBE or (e.type == "entity-ghost" and e.ghost_name == TUBE) then
    if makes_kink(e) then refuse_tube(event, e) end
    return
  end
  register_vertex(e)
  Env.register(e)
end

local build_filter = {{filter = "name", name = "gw-vertex-chamber"}}
for _, t in ipairs(Env.TYPES) do build_filter[#build_filter + 1] = {filter = "type", type = t} end
-- Built events also see beam tubes and their ghosts, to refuse kinks.
local built_filter = {{filter = "name", name = TUBE}, {filter = "ghost_name", name = TUBE}}
for _, f in ipairs(build_filter) do built_filter[#built_filter + 1] = f end

local function on_removed(event)
  local e = event.entity
  if e and e.valid and e.unit_number then Env.unregister(e.unit_number) end
end

script.on_event(defines.events.on_player_mined_entity, on_removed, build_filter)
script.on_event(defines.events.on_robot_mined_entity, on_removed, build_filter)
script.on_event(defines.events.script_raised_destroy, on_removed, build_filter)
script.on_event(defines.events.on_entity_died, function(event)
  local e = event.entity
  if not (e and e.valid) then return end
  if e.type == "unit-spawner" then
    Env.add_blast(e.surface.index, e.position, NEST_DEATH_KG, "nest-death")
  end
  on_removed(event)
end, build_filter)
script.on_event(defines.events.on_biter_base_built, function(event) Env.register(event.entity) end)
script.on_event(defines.events.on_entity_spawned, function(event)
  local s = event.spawner
  if s and s.valid then Env.add_blast(s.surface.index, s.position, SPAWN_KG, "nest-birth") end
end)
script.on_event(defines.events.on_script_trigger_effect, Env.on_trigger)
script.on_event(defines.events.on_tick, function(event)
  Env.on_tick(event)
  Factory.on_tick()
end)

script.on_init(function()
  init_storage()
  scan_all_vertices()
  Env.scan_all()
end)

script.on_configuration_changed(function()
  init_storage()
  -- Vertices saved by 0.1.0 before the noise curve lack these fields.
  for id, v in pairs(storage.vertices) do
    v.unit = v.unit or id
    v.relock_until = v.relock_until or 0
  end
  scan_all_vertices()
  Env.scan_all()
end)

script.on_event(defines.events.on_built_entity, on_built, built_filter)
script.on_event(defines.events.on_robot_built_entity, on_built, built_filter)
script.on_event(defines.events.script_raised_built, on_built, built_filter)
script.on_event(defines.events.script_raised_revive, on_built, built_filter)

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
  n = math.floor(math.max(MIN_ARM_TUBES, math.min(MAX_ARM_TUBES, n)))
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_demo(player.surface, pos, player.force, n)
  if vertex then
    player.print({"gw.demo-built", gps(vertex)})
  else
    player.print({"gw.demo-blocked", gps(blocker)})
  end
end)

commands.add_command("gw-fast", {"gw.command-fast"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not (player and player.character) then return end
  local bonus = math.max(0, math.min(50, tonumber(cmd.parameter) or 4))
  player.character_running_speed_modifier = bonus
  player.print({"gw.fast-set", string.format("%g", bonus + 1)})
end)

-- Research every gw technology for a force. Milestones are left alone: they
-- complete themselves when a locked detector reaches their range.
local function research_all(force)
  force.technologies["gw-interferometry"].researched = true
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

commands.add_command("gw-demo-factory", {"gw.command-demo-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or 200
  n = math.floor(math.max(MIN_ARM_TUBES, math.min(MAX_ARM_TUBES, n)))
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_factory_demo(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  player.print({"gw.demo-factory-built", n, gps(vertex)})
end)

commands.add_command("gw-factory", {"gw.command-factory"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local arg = (cmd.parameter or ""):lower()
  local running
  if arg == "on" then running = true
  elseif arg == "off" then running = false
  else running = not (storage.demo_factory and storage.demo_factory.running) end
  local n = Factory.set_running(running)
  player.print({running and "gw.factory-on" or "gw.factory-off", n})
end)

commands.add_command("gw-demo-max", {"gw.command-demo-max"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or MAX_ARM_TUBES
  n = math.floor(math.max(MIN_ARM_TUBES, math.min(MAX_ARM_TUBES, n)))
  local pos = {x = player.position.x + 6, y = player.position.y + 4}
  local vertex, blocker = build_demo(player.surface, pos, player.force, n)
  if not vertex then
    player.print({"gw.demo-blocked", gps(blocker)})
    return
  end
  research_all(player.force)
  player.print({"gw.demo-max-built", n, gps(vertex)})
end)

-- Everything needed to build one interferometer by hand with arms of `arm_tubes`,
-- including power: an infinite power source (a cheat item) and enough poles.
local function kit_contents(arm_tubes)
  local pumps = 2 * math.ceil(arm_tubes / 10)
  return {
    {"gw-vertex-chamber", 1}, {"gw-end-station", 2},
    {"gw-beam-tube", 2 * arm_tubes + 4}, {"gw-vacuum-pump", pumps},
    {"gw-laser", 1}, {"gw-data-recorder", 1},
    {"gw-seismic-isolation-stack", 12}, {"gw-beam-splitter", 1},
    {"gw-test-mass", 2}, {"gw-photodetector", 1},
    {"electric-energy-interface", 1},
    {"substation", 2 * math.ceil((arm_tubes + 3) / 14) + 2},
    {"medium-electric-pole", 20},
    {"copper-cable", 100},
  }
end

commands.add_command("gw-kit", {"gw.command-kit"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local n = tonumber(cmd.parameter) or 24
  n = math.floor(math.max(MIN_ARM_TUBES, math.min(MAX_ARM_TUBES, n)))
  local spilled = false
  for _, entry in ipairs(kit_contents(n)) do
    local name, count = entry[1], entry[2]
    local got = player.insert{name = name, count = count}
    if got < count then
      player.surface.spill_item_stack{position = player.position, stack = {name = name, count = count - got},
                                      enable_looted = true, force = player.force}
      spilled = true
    end
  end
  player.print({"gw.kit-given", n})
  if spilled then player.print({"gw.kit-spilled"}) end
end)

commands.add_command("gw-env", {"gw.command-env"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if not player then return end
  local st = Env.stats()
  player.print({"gw.env-stats", st.sources, st.active, st.groups, st.transients})
end)

-- The largest value of a curve term, for tests.
local function term_max(curve, k)
  local m = 0
  for _, h in ipairs(curve.terms[k]) do m = math.max(m, h) end
  return m
end

remote.add_interface("gwifo", {
  kit_contents = function(arm_tubes) return kit_contents(arm_tubes) end,
  research_all = function(force_name) research_all(game.forces[force_name or "player"]) end,
  build_demo = function(surface_index, x, y, arm_tubes)
    local vertex = build_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex.unit_number
  end,
  -- Draw a vertex's plot without a player, for tests and screenshots.
  draw_plot = function(unit)
    local v = storage.vertices[unit]
    if not (v and v.last and v.last.curve) then return nil end
    Plot.draw(unit, v.last.curve)
    local surface_index, position = Plot.camera_target(unit)
    return {surface_index = surface_index, position = position, zoom = Plot.CAMERA_ZOOM,
            camera_width = Plot.CAMERA_WIDTH, camera_height = Plot.CAMERA_HEIGHT,
            objects = #storage.plot_objects[unit]}
  end,
  status = function()
    local out = {}
    for id, v in pairs(storage.vertices) do
      local ev = v.last
      out[id] = ev and {
        locked = v.locked,
        problems = #ev.problems,
        pressure = ev.pressure,
        range = ev.range,
        rate = ev.rate,
        limit = ev.limit,
        stages = ev.stages,
        arm_power = ev.curve and ev.curve.optics.arm_power,
        env_seismic = ev.curve and term_max(ev.curve, "env_seismic"),
        env_newtonian = ev.curve and term_max(ev.curve, "env_newtonian"),
        scatter = ev.curve and term_max(ev.curve, "scatter"),
        v_rms = ev.env and ev.env.v_rms,
        top = ev.env and ev.env.top[1] and ev.env.top[1].label,
        relocking = game.tick < v.relock_until,
      } or {}
    end
    return {vertices = out, detections = storage.detections, env = Env.stats()}
  end,
  -- The status panel's environment rows for a vertex, for tests.
  pem = function(unit)
    local v = storage.vertices[unit]
    return v and v.last and pem_rows(v, v.last)
  end,
  -- Set off a blast of `kg` TNT-equivalent, as if an explosion had happened there.
  build_factory_demo = function(surface_index, x, y, arm_tubes)
    local vertex = build_factory_demo(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex and vertex.unit_number
  end,
  factory_running = function(running) return Factory.set_running(running) end,
  factory_status = function() return Factory.status() end,
  blast = function(surface_index, x, y, kg)
    Env.add_blast(surface_index, {x = x, y = y}, kg, "explosion")
  end,
})
