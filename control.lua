--[[
Gravitational Wave Interferometer: runtime. This file only wires events to the modules that
do the work.

Once a second, each vertex chamber (the beam splitter) is evaluated as a Michelson
interferometer after Weiss (1972), Fig. 1:

  laser -> vertex chamber (beam splitter) -> two perpendicular arms of beam tube
        -> end stations (test masses)

  scripts/detector/       the detectors: state and storage, finding the arms, the vacuum
                          envelope, evaluating one detector, observing, lamps, the main loop
  scripts/tech_runtime.lua  the tech tree at run time: reveals, completions, milestones and
                          each technology's hooks (tech/)
  scripts/parts_runtime.lua the parts that technologies unlock (parts/)
  scripts/weber_bars.lua  the Weber bars of the prologue: noise, partners and the trickle
  scripts/gui/            the windows: chambers, vacuum, and the detector network
  scripts/catalogue.lua   the catalogue of events detected
  scripts/lock_alerts.lua the alert when a detector loses lock
  scripts/survey.lua      the seismic survey, which colours the ground by how quiet it is
  scripts/sequence.lua    /gw-next: every event of the mod in order
  scripts/commands.lua    console commands
  scripts/remote.lua      the remote interface the tests use
  scripts/tube_rules.lua  beam tubes run straight

The factory itself is a noise source: machines, trains, explosions, rocket launches, and
biter nests shake the ground under the test masses (scripts/environment.lua).
]]

local Env = require("scripts.environment")
local Factory = require("scripts.demo_factory")
local Vac = require("scripts.vacuum")
local S = require("scripts.detector.state")
local update = require("scripts.detector.update")
local TechRuntime = require("scripts.tech_runtime")
local PartsRuntime = require("scripts.parts_runtime")
local Fittings = require("scripts.detector.fittings")
local Cryo = require("scripts.detector.cryogenics")
local Tuning = require("scripts.gui.tuning")
local TubeRules = require("scripts.tube_rules")
local StatusPanel = require("scripts.gui.status_panel")
local FacilityWindow = require("scripts.gui.facility")
local VacuumPanel = require("scripts.gui.vacuum_panel")
local NetworkPanel = require("scripts.gui.network_panel")
local LaserBay = require("scripts.detector.laser_bay")
local TunnelTubes = require("scripts.detector.tunnel_tubes")
local Bars = require("scripts.weber_bars")
local Survey = require("scripts.survey")
local VacuumOutlook = require("scripts.detector.vacuum_outlook")

require("scripts.commands")
require("scripts.remote")

local SPAWN_KG = 0.05       -- a biter born from a nest
local NEST_DEATH_KG = 5     -- a nest's death throes

------------------------------------------------------------------------------
-- Building and removing
------------------------------------------------------------------------------

local function on_built(event)
  local e = event.entity
  if not (e and e.valid) then return end
  -- A beam tube the rules allow, built on tunnel, is buried: a new entity takes its place.
  if TubeRules.check(event, e) then
    if e.valid then TunnelTubes.on_built(e) end
    return
  end
  -- A pump chamber on tunnel is buried the same way.
  e = TunnelTubes.on_built(e)
  if not (e and e.valid) then return end
  Cryo.on_built(e)
  S.register_vertex(e)
  Env.register(e)
  Bars.register(e)
  PartsRuntime.on_built(e)
  Fittings.set_laser_power(e)
  LaserBay.on_built(e)
end

local build_filter = {}
for _, name in ipairs(S.VERTEX_NAMES) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
-- Cryogenic stations, for their plants (scripts/detector/cryogenics.lua), and every station and
-- tube, for the strips of buried tubes beside them (scripts/detector/tunnel_tubes.lua).
for _, name in ipairs(Cryo.STATIONS) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
for _, class in pairs(require("shared.detectors").classes) do
  for _, name in ipairs(class.end_stations) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
  for _, name in ipairs(class.tubes) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
end
for _, t in ipairs(Env.TYPES) do build_filter[#build_filter + 1] = {filter = "type", type = t} end
for _, order in ipairs({Vac.PUMP_ORDER, Vac.BENCH_PUMP_ORDER}) do
  for _, name in ipairs(order) do build_filter[#build_filter + 1] = {filter = "name", name = name} end
end
for _, name in pairs(Vac.BURIED) do build_filter[#build_filter + 1] = {filter = "name", name = name} end

-- A pump buried or unburied when tunnel is laid or taken up keeps making its noise as the
-- same source under its new unit number.
TunnelTubes.on_swap = function(old_unit, new)
  Env.unregister(old_unit)
  Env.register(new)
end
-- Built events also see beam tubes and their ghosts, to refuse kinks, and parts, for
-- their hooks.
local built_filter = {}
for _, name in ipairs(S.TUBE_NAMES) do
  built_filter[#built_filter + 1] = {filter = "name", name = name}
  built_filter[#built_filter + 1] = {filter = "ghost_name", name = name}
end
for _, f in ipairs(build_filter) do built_filter[#built_filter + 1] = f end
for _, f in ipairs(PartsRuntime.filter) do built_filter[#built_filter + 1] = f end
built_filter[#built_filter + 1] = {filter = "name", name = Fittings.ARGON_LASER}
-- Lasers, for their bays (scripts/detector/laser_bay.lua).
for _, name in ipairs(LaserBay.LASERS) do
  built_filter[#built_filter + 1] = {filter = "name", name = name}
  build_filter[#build_filter + 1] = {filter = "name", name = name}
end

local function on_removed(event)
  local e = event.entity
  if e and e.valid and e.unit_number then
    Env.unregister(e.unit_number)
    if storage.pumps then storage.pumps[e.unit_number] = nil end
    LaserBay.on_removed(e, event.buffer)
    Cryo.on_removed(e)
  end
  if e and e.valid then TunnelTubes.on_removed(e) end
end

-- Tunnel laid or taken up under beam tubes buries or unburies them.
local function on_tiles(event)
  local surface = game.surfaces[event.surface_index]
  if surface then TunnelTubes.on_tiles(surface, event.tiles) end
end
for _, ev in ipairs({"on_player_built_tile", "on_robot_built_tile", "on_player_mined_tile", "on_robot_mined_tile",
                     "script_raised_set_tiles"}) do
  script.on_event(defines.events[ev], on_tiles)
end

script.on_event(defines.events.on_built_entity, on_built, built_filter)
script.on_event(defines.events.on_robot_built_entity, on_built, built_filter)
script.on_event(defines.events.script_raised_built, on_built, built_filter)
script.on_event(defines.events.script_raised_revive, on_built, built_filter)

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

------------------------------------------------------------------------------
-- The factory's noise
------------------------------------------------------------------------------

script.on_event(defines.events.on_biter_base_built, function(event) Env.register(event.entity) end)
script.on_event(defines.events.on_entity_spawned, function(event)
  local s = event.spawner
  if s and s.valid then Env.add_blast(s.surface.index, s.position, SPAWN_KG, "nest-birth") end
end)
script.on_event(defines.events.on_script_trigger_effect, Env.on_trigger)
script.on_event(defines.events.on_tick, function(event)
  Env.on_tick(event)
  Survey.on_tick()
  VacuumOutlook.on_tick()
  Factory.on_tick()
end)

------------------------------------------------------------------------------
-- Research
------------------------------------------------------------------------------

script.on_event(defines.events.on_rocket_launched, PartsRuntime.on_rocket_launched)

script.on_event(defines.events.on_research_finished, function(event)
  TechRuntime.on_researched(event.research.force, event.research.name)
  if event.research.name == Fittings.NDYAG_TECH then Fittings.set_all_laser_power(event.research.force) end
end)
script.on_event(defines.events.on_research_reversed, function(event)
  TechRuntime.on_reversed(event.research.force, event.research.name)
  if event.research.name == Fittings.NDYAG_TECH then Fittings.set_all_laser_power(event.research.force) end
end)
script.on_event(defines.events.on_force_reset, function(event) TechRuntime.sync_reveals(event.force) end)
script.on_event(defines.events.on_forces_merged, function(event) TechRuntime.sync_reveals(event.destination) end)

------------------------------------------------------------------------------
-- Starting and loading
------------------------------------------------------------------------------

script.on_init(function()
  S.init_storage()
  Bars.init()
  TechRuntime.sync_all_reveals()
  S.scan_all_vertices()
  Env.scan_all()
  Bars.scan_all()
end)

script.on_configuration_changed(function()
  S.init_storage()
  Survey.stop_all()
  -- Windows left open in the save may be laid out as an older version laid them out.
  for _, player in pairs(game.players) do
    FacilityWindow.close(player)
    NetworkPanel.close(player)
    for _, old in ipairs({player.gui.relative.gw_status_panel or false, player.gui.screen.gw_observatory or false}) do
      if old then old.destroy() end
    end
  end
  TechRuntime.sync_all_reveals()
  -- Vertices saved by 0.1.0 before the noise curve lack these fields.
  for id, v in pairs(storage.vertices) do
    v.unit = v.unit or id
    if v.entity.valid then v.name = v.name or S.next_name(v.class or "km", v.entity.force) end
    v.relock_until = v.relock_until or 0
    -- 0.2.0 replaced each arm's single pressure with the vacuum model's cells. The old
    -- pumps beside the arms are gone (migrations/gwifo_0.2.0.json): the arms start again
    -- from air.
    v.arms = nil
  end
  S.scan_all_vertices()
  Env.scan_all()
  Bars.init()
  Bars.scan_all()
  -- 0.x: the argon-ion laser draws its power by research (scripts/detector/fittings.lua).
  for _, force in pairs(game.forces) do Fittings.set_all_laser_power(force) end
  -- Lasers built before they had a bay for the squeezer get one.
  LaserBay.scan_all()
  LaserBay.give_legacy_parts()
  Cryo.scan_all()
  TunnelTubes.scan_all()
end)

script.on_nth_tick(S.UPDATE_TICKS, function()
  update()
  Bars.update()
end)

------------------------------------------------------------------------------
-- GUI
------------------------------------------------------------------------------

script.on_event(defines.events.on_gui_opened, function(event)
  local e = event.entity
  -- A chamber's own window takes the place of the container's. A /gw-gallery chamber is no
  -- detector, and keeps the container's.
  if FacilityWindow.is_target(e) then
    FacilityWindow.open(game.get_player(event.player_index), e)
  elseif VacuumPanel.is_target(e) then
    -- A beam tube is a pipe, whose own GUI shows nothing useful: show the vacuum instead.
    VacuumPanel.open(game.get_player(event.player_index), e)
  end
end)

-- Pump chambers open no GUI of their own, so clicking one is caught here
-- (prototypes/inputs.lua).
script.on_event("gw-open-vacuum-panel", function(event)
  local player = game.get_player(event.player_index)
  if not player or player.cursor_stack and player.cursor_stack.valid_for_read or player.cursor_ghost then return end
  local e = player.selected
  if VacuumPanel.is_target(e) and player.can_reach_entity(e) then VacuumPanel.open(player, e) end
  -- A laser opens the window with its parts (scripts/detector/laser_bay.lua).
  if LaserBay.is_laser(e) and player.can_reach_entity(e) then FacilityWindow.open(player, e) end
end)

script.on_event(defines.events.on_gui_click, function(event)
  if event.element.valid and event.element.name == VacuumPanel.PANEL .. "_close" then
    VacuumPanel.close(game.get_player(event.player_index))
    return
  end
  if Survey.on_click(event) or FacilityWindow.on_click(event) then return end
  NetworkPanel.on_click(event)
end)

-- SHIFT and CTRL clicks in the inventory pane of a chamber's window.
script.on_event(defines.events.on_gui_inventory_action, FacilityWindow.on_inventory_action)

script.on_event(defines.events.on_gui_checked_state_changed, function(event)
  NetworkPanel.on_checked(event)
end)
script.on_event(defines.events.on_gui_selected_tab_changed, NetworkPanel.on_tab_changed)

-- The detector network window, from the shortcut bar or its keys (prototypes/inputs.lua).
script.on_event(defines.events.on_lua_shortcut, function(event)
  local player = game.get_player(event.player_index)
  if event.prototype_name == NetworkPanel.SHORTCUT then NetworkPanel.toggle(player) end
  if event.prototype_name == Survey.SHORTCUT then Survey.toggle(player) end
end)
-- The seismic survey, from the shortcut bar, its keys, or a vertex chamber in hand.
script.on_event("gw-toggle-survey", function(event) Survey.toggle(game.get_player(event.player_index)) end)
script.on_event(defines.events.on_player_cursor_stack_changed, function(event)
  Survey.on_cursor(game.get_player(event.player_index))
end)
script.on_event("gw-toggle-network", function(event)
  NetworkPanel.toggle(game.get_player(event.player_index))
end)
script.on_event("gw-toggle-observatory", function(event)
  NetworkPanel.toggle(game.get_player(event.player_index), "statistics")
end)

-- The detector's name, in its window or in the network window.
script.on_event(defines.events.on_gui_text_changed, function(event)
  StatusPanel.on_text_changed(event)
end)
script.on_event(defines.events.on_gui_confirmed, function(event)
  StatusPanel.on_confirmed(event)
end)

script.on_event(defines.events.on_gui_value_changed, function(event)
  Tuning.on_value_changed(event.element)
end)

script.on_event(defines.events.on_gui_closed, function(event)
  local e, player = event.element, game.get_player(event.player_index)
  if not (e and e.valid) then return end
  if e.name == VacuumPanel.PANEL then
    VacuumPanel.close(player)
  elseif e.name == FacilityWindow.WINDOW then
    FacilityWindow.close(player)
  elseif e.name == NetworkPanel.WINDOW then
    NetworkPanel.close(player)
  end
end)
