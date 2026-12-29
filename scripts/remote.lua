--[[
The remote interface "gwifo", which the headless tests (tests/gwifo-test*/) use to build
detectors and read their state, and the prologue scenario (scenarios/prologue/) uses to
build its starter factory.
]]

local T = require("shared.techtree")
local Plot = require("scripts.plot")
local Env = require("scripts.environment")
local Factory = require("scripts.demo_factory")
local MirrorFactory = require("scripts.mirror_factory")
local Gallery = require("scripts.gallery")
local Vac = require("scripts.vacuum")
local Strain = require("shared.strain_data")
local Demos = require("scripts.demos")
local Envelope = require("scripts.detector.envelope")
local StatusPanel = require("scripts.gui.status_panel")
local VacuumPanel = require("scripts.gui.vacuum_panel")
local Stats = require("scripts.stats")
local Observatory = require("scripts.gui.observatory")
local NetworkPanel = require("scripts.gui.network_panel")
local Fittings = require("scripts.detector.fittings")
local LaserBay = require("scripts.detector.laser_bay")
local Breakdown = require("scripts.detector.breakdown")
local Survey = require("scripts.survey")
local Catalogue = require("scripts.catalogue")
local VacuumOutlook = require("scripts.detector.vacuum_outlook")
local FacilityWindow = require("scripts.gui.facility")
local TechRuntime = require("scripts.tech_runtime")
local Sequence = require("scripts.sequence")
local PartsRuntime = require("scripts.parts_runtime")
local PrologueStart = require("scripts.prologue_start")
local S = require("scripts.detector.state")
local class_of = S.class_of

-- The largest value of a curve term, for tests.
local function term_max(curve, k)
  local m = 0
  for _, h in ipairs(curve.terms[k]) do m = math.max(m, h) end
  return m
end

remote.add_interface("gwifo", {
  -- Build the art gallery with its corner at (x, y); returns how many entities and
  -- render objects it made, and which placements failed.
  gallery_build = function(surface_index, x, y)
    local g, blocker = Gallery.build(game.surfaces[surface_index], {x = x, y = y}, game.forces.player)
    if not g then return {blocked = blocker.name} end
    return {entities = #g.entities, renders = #g.renders, failed = g.failed, names = g.names}
  end,
  gallery_clear = function() return Gallery.clear() end,
  -- Build the prologue scenario's starter factory around (x, y) (scripts/prologue_start.lua).
  build_prologue_start = function(surface_index, x, y, force_name, opts)
    return PrologueStart.build(game.surfaces[surface_index], game.forces[force_name or "player"], {x = x, y = y}, opts)
  end,
  kit_contents = function(arm_tubes) return Demos.kit_contents(arm_tubes) end,
  research_all = function(force_name) Demos.research_all(game.forces[force_name or "player"]) end,
  -- Research the KAGRA track and build a KAGRA-type demo (/gw-demo-kagra); returns its unit number.
  build_kagra_demo = function(surface_index, x, y, arm_tubes, force_name)
    local vertex = Demos.build_kagra(game.surfaces[surface_index], {x = x, y = y}, game.forces[force_name or "player"],
                                     arm_tubes)
    return vertex and vertex.unit_number
  end,
  -- The mirror factory (scripts/mirror_factory.lua): what it could not place, or what blocks it.
  build_mirror_factory = function(surface_index, x, y, force_name)
    local f, blocker = MirrorFactory.build(game.surfaces[surface_index], game.forces[force_name or "player"], {x = x, y = y})
    if not f then return {blocked = blocker and blocker.name} end
    return {made = f.made, failed = f.failed}
  end,
  mirror_factory_status = function() return MirrorFactory.status() end,
  -- Whether something below ground has its picture drawn on the ground (scripts/detector/tunnel_tubes.lua).
  has_ground_art = function(unit)
    local r = storage.ground_art and storage.ground_art[unit]
    return r ~= nil and r.valid
  end,
  build_demo = function(surface_index, x, y, arm_tubes, opts)
    local vertex = Demos.build(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes, opts)
    return vertex.unit_number
  end,
  build_prototype_demo = function(surface_index, x, y, arm_tubes, from_air)
    local vertex = Demos.build_prototype(game.surfaces[surface_index], {x = x, y = y}, game.forces.player,
                                        arm_tubes, from_air)
    return vertex and vertex.unit_number
  end,
  -- Draw a vertex's plot without a player, for tests and screenshots.
  draw_plot = function(unit)
    local v = storage.vertices[unit]
    if not (v and v.last and v.last.curve) then return nil end
    Plot.draw(unit, v.last.curve, v.last.hidden, v.before)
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
        name = v.name,
        class = class_of(v).key,
        -- The range before its parts last changed, which the plot draws dashed.
        before_range = v.before and v.before.range,
        problems = #ev.problems,
        hidden = ev.hidden,
        -- The keys of the parts it is missing (scripts/detector/fittings.lua).
        problems_full = ev.problems, notices_full = ev.notices,
        notices = (function()
          local keys = {}
          for _, n in ipairs(ev.notices or {}) do keys[#keys + 1] = n[1] end
          return keys
        end)(),
        problem_keys = (function()
          local keys = {}
          for _, pr in ipairs(ev.problems) do keys[#keys + 1] = pr[1] end
          return keys
        end)(),
        -- Underground and cold (scripts/detector/underground.lua, cryogenics.lua).
        kagra = ev.site and ev.site.kagra or false,
        xylophone = ev.xylophone and ev.xylophone.alone,
        triangle = v.network and v.network.triangle or false,
        tunnel = ev.site and ev.site.tiles or 0,
        drainage = ev.site and {ev.site.pumps, ev.site.need},
        ground = ev.p.ground, nn = ev.p.nn, mass = ev.p.mass, laser_watts = ev.p.laser_watts,
        temperature = ev.p.temperature, passes = ev.p.passes, finesse = ev.p.finesse,
        cryo = ev.cryo and {temperature = ev.cryo.temperature, absorbed = ev.cryo.absorbed, capped = ev.cryo.capped},
        lock_seconds = v.lock_seconds,
        pressure = ev.pressure,
        range = ev.range,
        rate = ev.rate,
        basic_rate = ev.basic_rate,
        basic = ev.recorder and ev.recorder.valid and ev.recorder.get_item_count(Strain.BASIC),
        intermediate = ev.recorder and ev.recorder.valid and ev.recorder.get_item_count(Strain.INTERMEDIATE),
        cosmological = ev.recorder and ev.recorder.valid and ev.recorder.get_item_count(Strain.COSMOLOGICAL),
        limit = ev.limit,
        stages = ev.stages,
        arm_power = ev.curve and ev.curve.optics.arm_power,
        env_seismic = ev.curve and term_max(ev.curve, "env_seismic"),
        env_newtonian = ev.curve and term_max(ev.curve, "env_newtonian"),
        scatter = ev.curve and term_max(ev.curve, "scatter"),
        v_rms = ev.env and ev.env.v_rms,
        top = ev.env and ev.env.top[1] and ev.env.top[1].label,
        relocking = game.tick < v.relock_until,
        detections = v.detections or 0,
        bonus = v.network and v.network.bonus,
        network_size = v.network and v.network.size,
        partners = v.network and #v.network.partners,
        gas = ev.config and ev.config.gas,
        chamber = ev.vacuum and ev.vacuum.chamber,
        gas_term = ev.curve and term_max(ev.curve, "gas"),
        gas_damping = ev.curve and term_max(ev.curve, "gas_damping"),
      } or {}
    end
    return {vertices = out, detections = storage.detections,
            coincidences = storage.coincidences_by_force or {}, env = Env.stats()}
  end,
  -- Take an item out of the bay of each laser that shines into a vertex, for tests: returns
  -- how many were taken.
  laser_bay_take = function(unit, name)
    local v = storage.vertices[unit]
    if not (v and v.entity.valid) then return 0 end
    local taken = 0
    for _, l in ipairs(Fittings.find_lasers(v.entity, S.class_of(v), S.DIRS)) do
      local bay = LaserBay.bay(l.laser)
      if bay then taken = taken + bay.remove_item{name = name, count = 100} end
    end
    return taken
  end,
  -- Put an item in the bay of a laser, for tests: returns how many went in.
  laser_bay_give = function(laser, name, count)
    local bay = laser and laser.valid and LaserBay.bay(laser)
    return bay and bay.insert{name = name, count = count or 1} or 0
  end,
  -- Rename a detector as its name field does, for tests: returns its name after.
  rename = function(unit, text)
    local v = storage.vertices[unit]
    if not v then return nil end
    StatusPanel.rename(v, text)
    return v.name
  end,
  -- Handle a GUI event as the game would send it, for tests, which cannot raise one: event holds
  -- the element, the player's index, and what else its kind has.
  gui_event = function(kind, event)
    if kind == "click" then return Survey.on_click(event) or FacilityWindow.on_click(event) or NetworkPanel.on_click(event)
    elseif kind == "inventory" then return FacilityWindow.on_inventory_action(event)
    elseif kind == "checked" then return NetworkPanel.on_checked(event)
    elseif kind == "tab" then return NetworkPanel.on_tab_changed(event) end
  end,
  -- Open the window of a laser, which a click opens in play, for tests.
  open_laser = function(player_index, laser) FacilityWindow.open(game.get_player(player_index), laser) end,
  -- Open or close the detector network window, at a tab if one is named, for tests.
  toggle_network = function(player_index, tab) NetworkPanel.toggle(game.get_player(player_index), tab) end,
  -- Draw the network window's map of a force's detectors on a surface, for tests: returns how
  -- many partnerships it drew.
  network_map = function(force_index, surface_index)
    return NetworkPanel.draw_map(20000 + force_index, game.forces[force_index], surface_index)
  end,
  -- The observatory's statistics for a force, for tests: each kind's series with its total
  -- (a flow) or its latest one-minute reading (a gauge), and how many segments of data the
  -- graph of each kind draws at the 10-minute scale.
  observatory_stats = function(force_index)
    local out = {}
    for kind, how in pairs(Stats.KINDS) do
      local list = {}
      for name, s in pairs(Stats.list(force_index, kind)) do
        if how == "flow" then
          list[tostring(name)] = s.total
        else
          local values = Stats.values(s, 1)
          list[tostring(name)] = values[#values] or 0
        end
      end
      local _, segments = Observatory.draw_graph(10000 + force_index, force_index, {tab = kind, scale = 2, hidden = {}})
      out[kind] = {series = list, segments = segments}
    end
    return out
  end,
  -- The vacuum along a vertex's envelope, for tests: the profile, and each pump
  -- chamber's local total pressure and state.
  vacuum = function(unit)
    local v = storage.vertices[unit]
    if not (v and v.last and v.last.vacuum) then return nil end
    local pumps = {}
    for u, pm in pairs(v.last.vacuum.pumps) do
      local p = 0
      for _, c in ipairs(pm.cells) do p = p + Vac.total(c.state) / #pm.cells end
      pumps[u] = {name = pm.e.valid and pm.e.name, pressure = p, running = pm.ps.running,
                  regen = pm.ps.regen, powered = pm.powered, dir = pm.dir}
    end
    -- What gate valves keep: sections cut off behind a closed valve, and the valves shut.
    local stash, stash_max = 0, 0
    for _, rec in pairs(v.vac_stash or {}) do
      stash = stash + 1
      stash_max = math.max(stash_max, Vac.total(rec.state))
    end
    return {profile = Envelope.vacuum_profile(v), pumps = pumps, arms = v.last.vacuum.arms,
            chamber = v.last.vacuum.chamber, chamber_worst = v.last.vacuum.chamber_worst,
            cells = #v.vac.cells, stash = stash, stash_max = stash_max, closed = #(v.vac.closed or {})}
  end,
  -- What a pump chamber's or beam tube's vacuum panel shows, by its unit number.
  vacuum_info = function(unit)
    local e = game.get_entity_by_unit_number(unit)
    return e and e.valid and VacuumPanel.info(e) or nil
  end,
  -- The status panel's environment rows for a vertex, for tests.
  pem = function(unit)
    local v = storage.vertices[unit]
    return v and v.last and StatusPanel.pem_rows(v, v.last)
  end,
  -- Turn random earthquakes off, for tests. /gw-event earthquake still makes one.
  stop_random_earthquakes = function() storage.no_random_earthquakes = true end,
  -- A vertex's vacuum as its window sums it up (scripts/detector/vacuum_outlook.lua), for tests.
  -- afresh: work the forecast out now, whole.
  vacuum_outlook = function(unit, afresh)
    local v = storage.vertices[unit]
    if not v then return nil end
    if afresh then
      v.forecast = nil
      VacuumOutlook.advance(v, math.huge)
    end
    return VacuumOutlook.summary(v)
  end,
  -- A force's catalogue of events (scripts/catalogue.lua), for tests.
  catalogue = function(force_name) return Catalogue.of(game.forces[force_name]) end,
  -- The seismic survey (scripts/survey.lua): turn a player's on or off, what it draws, and the
  -- share of its range a class of detector keeps at some positions, for tests.
  toggle_survey = function(player_index) Survey.toggle(game.get_player(player_index)) end,
  survey = function(player_index)
    local u = storage.surveys and storage.surveys[player_index]
    if not u then return nil end
    local out = {class = u.class, manual = u.manual, held = u.held, cells = {}}
    for id, cell in pairs(u.cells) do out.cells[id] = cell.share end
    return out
  end,
  survey_at = function(surface_index, force_name, class, positions, listen)
    return Survey.at(surface_index, game.forces[force_name], class, positions, listen)
  end,
  -- What the factory costs a vertex's detector (scripts/detector/breakdown.lua), for tests.
  breakdown = function(unit)
    local v = storage.vertices[unit]
    return v and Breakdown.get(v)
  end,
  -- The status panel's network rows for a vertex, for tests.
  network = function(unit)
    local v = storage.vertices[unit]
    return v and StatusPanel.network_rows(v)
  end,
  -- Set off a blast of `kg` TNT-equivalent, as if an explosion had happened there.
  build_factory_demo = function(surface_index, x, y, arm_tubes)
    local vertex = Demos.build_factory(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, arm_tubes)
    return vertex and vertex.unit_number
  end,
  factory_running = function(running) return Factory.set_running(running) end,
  factory_status = function() return Factory.status() end,
  -- The tech tree as the tests see it: each technology's state for a force, and /gw-next.
  techs = function(force_name)
    local force = game.forces[force_name or "player"]
    local out = {}
    for _, t in ipairs(T.all) do
      local tech = force.technologies[t.name]
      out[t.name] = {enabled = tech.enabled, researched = tech.researched}
    end
    return out
  end,
  tech_stats = function(force_name) return TechRuntime.stats(game.forces[force_name or "player"]) end,
  -- For tests: set one of a force's statistics (scripts/tech_runtime.lua).
  set_tech_stat = function(force_name, key, value)
    TechRuntime.stats(game.forces[force_name or "player"])[key] = value
  end,
  -- Whether a force's gamma-ray burst monitor is in orbit, and, for tests, setting it.
  grb_in_orbit = function(force_name, set)
    local force = game.forces[force_name or "player"]
    storage.grb_in_orbit = storage.grb_in_orbit or {}
    if set ~= nil then storage.grb_in_orbit[force.index] = set or nil end
    return storage.grb_in_orbit[force.index] == true
  end,
  sequence = function(force_name, arg)
    local lines = {}
    Sequence.command(game.forces[force_name or "player"], {print = function(m) lines[#lines + 1] = m end}, arg)
    return lines
  end,
  event = function(force_name, arg)
    local lines = {}
    Sequence.event(game.forces[force_name or "player"], {print = function(m) lines[#lines + 1] = m end}, arg)
    return lines
  end,
  parts_gallery = function(surface_index, x, y)
    local g, blocker = PartsRuntime.build(game.surfaces[surface_index], {x = x, y = y}, game.forces.player, PartsRuntime.list)
    if not g then return {blocked = blocker.name} end
    return {entities = #g.entities, renders = #g.renders}
  end,
  blast = function(surface_index, x, y, kg)
    Env.add_blast(surface_index, {x = x, y = y}, kg, "explosion")
  end,
})
