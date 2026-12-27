--[[
Cold test masses: cryocoolers, cryostats, the cool-down and the heat budget (techtree.md, the
KAGRA track, K.3 to K.14; 2.40 to 2.43).

Research sets the temperature a detector's test masses could reach (`temperature`). They get
there only if
  - each end station holds a test mass that can be cold: sapphire, or silicon (fused silica
    loses its low mechanical loss when cold);
  - each test-mass station is a cryogenic one (the cryogenic vertex chamber and end station)
    holding a cryocooler, with power and cooling water from a pipe or tank against it;
  - below CRYOSTAT_BELOW, it holds a cryostat too, or radiation from the warm chamber holds
    the mass at RADIATIVE_FLOOR.
A cryogenic station is a chamber, which takes no power, so each has a hidden companion,
gw-cryo-plant (prototypes/entities.lua), made with it and removed with it, that draws
COOLER_KW for each cryocooler the station holds.
A cooled station falls towards its temperature over COOL_TAU seconds and warms the same way
when its cooler stops. Changing what a cold station's chamber holds means warming it first:
it is back at room temperature, and cools down again.

The heat budget (Aso et al. 2013): a cold mass absorbs part of the arm power and sheds it
through its suspension. What the suspension carries grows as the square of its temperature,
from HEAT_LINK_W at 20 K with sapphire fibres (2.42) or BARE_LINK_W without, so a mass that
absorbs more settles warmer. K.13 has a KAGRA-type detector lower its laser power instead,
to keep its masses at their floor.
]]

local N = require("scripts.noise")
local S = require("scripts.detector.state")
local Detectors = require("shared.detectors")

local C = {}

C.CRYOCOOLER = "gw-cryocooler"
C.CRYOSTAT = "gw-cryostat"
C.PLANT = "gw-cryo-plant"
C.STATIONS = {"gw-cryogenic-vertex-chamber", "gw-cryogenic-end-station"}
C.COOLER_KW = 100
-- How many cryocoolers a cryogenic station can run: its plant's buffer is sized for them.
C.MAX_COOLERS = 2
local IS_CRYO = {}
for _, name in ipairs(C.STATIONS) do IS_CRYO[name] = true end
C.SAPPHIRE = "gw-sapphire-test-mass"
C.SILICON = "gw-silicon-test-mass"
C.BKAGRA_TECH = "gw-bkagra"

C.ROOM = 300
-- A cooled station's temperature closes on its target by 1/e in this many seconds, and a
-- station below WARM counts as cold. KAGRA takes about a month to cool (Akutsu et al.
-- 2021); the game's are minutes.
C.COOL_TAU = 60
C.WARM = 280
C.CRYOSTAT_BELOW = 100
C.RADIATIVE_FLOOR = 123
C.COOLER_WATER_PER_SECOND = 10
-- The share of the arm power a cold test mass absorbs, in its coating and substrate: about
-- 1 W of KAGRA's 400 kW (Akutsu et al. 2019a). Silicon is opaque at 1064 nm.
C.ABSORPTION = 2.5e-6
C.SILICON_1064 = 400
C.HEAT_LINK_W = 1
C.BARE_LINK_W = 0.05
-- Each quality level of a sapphire test mass cuts what it absorbs by this factor (K.14).
C.QUALITY_ABSORPTION = 0.8
-- How much more a mass with point absorbers absorbs (2.21; scripts/detector/fittings.lua).
C.POINT_ABSORBER_HEAT = 3

local function box(entity, margin)
  local p, h = entity.position, entity.tile_width / 2 + margin
  return {{p.x - h, p.y - h}, {p.x + h, p.y + h}}
end

function C.is_cryogenic(entity)
  return entity and entity.valid and IS_CRYO[entity.name] or false
end

-- A cryogenic station's plant, made if it has none.
function C.plant(station)
  if not C.is_cryogenic(station) then return nil end
  storage.cryo_plants = storage.cryo_plants or {}
  local plant = storage.cryo_plants[station.unit_number]
  if plant and plant.valid then return plant end
  plant = station.surface.create_entity{name = C.PLANT, position = station.position, force = station.force}
  storage.cryo_plants[station.unit_number] = plant
  return plant
end

function C.on_built(entity)
  if C.is_cryogenic(entity) then C.plant(entity) end
end

function C.on_removed(entity)
  if not C.is_cryogenic(entity) then return end
  local plant = storage.cryo_plants and storage.cryo_plants[entity.unit_number]
  if plant and plant.valid then plant.destroy() end
  if storage.cryo_plants then storage.cryo_plants[entity.unit_number] = nil end
end

-- Give every cryogenic station its plant, as after a save from before plants.
function C.scan_all()
  for _, surface in pairs(game.surfaces) do
    for _, st in pairs(surface.find_entities_filtered{name = C.STATIONS}) do C.plant(st) end
  end
end

-- Draw cooling water for the cryocoolers' compressors from a pipe or tank touching the
-- station: n coolers' worth over dt seconds.
local function watered(station, dt, n)
  local need = C.COOLER_WATER_PER_SECOND * dt * n
  for _, e in pairs(station.surface.find_entities_filtered{area = box(station, 0.6),
      type = {"pipe", "pipe-to-ground", "storage-tank", "infinity-pipe"}}) do
    local fluid = e.get_fluid(1)
    if fluid and fluid.name == "water" then
      local got = e.remove_fluid_segment_fluid(1, need)
      if got and got.amount >= need * 0.99 then return true end
    end
  end
  return false
end

-- Whether a cryogenic station's cryocoolers run: it holds at least one, its plant has the
-- power for them, and it has their water. The plant draws power only for the coolers inside.
-- If they do not run, the second result says why: "chamber", "none", "power" or "water".
local function cooled(station, dt)
  local n = math.min(C.MAX_COOLERS, S.count_item(station, C.CRYOCOOLER))
  local plant = C.plant(station)
  if plant then plant.power_usage = n * C.COOLER_KW * 1000 / 60 end
  if not plant then return false, "chamber" end
  if n == 0 then return false, "none" end
  if S.power_fraction(plant) <= 0.5 then return false, "power" end
  if not watered(station, dt, n) then return false, "water" end
  return true
end

-- The absorption of a station's cold test mass, as a share of KAGRA's: the best mass it
-- holds, sapphire better for each quality level, silicon far worse at 1064 nm.
local function absorption_of(station, p)
  local inv = station.get_inventory(defines.inventory.chest)
  local best
  for _, item in pairs(inv and inv.get_contents() or {}) do
    local a
    if item.name == C.SAPPHIRE then
      local q = item.quality and prototypes.quality[item.quality]
      a = C.QUALITY_ABSORPTION ^ (q and q.level or 0)
    elseif item.name == C.SILICON then
      a = (p.wavelength or 0) < 1.5e-6 and C.SILICON_1064 or 1
    end
    if a and (not best or a < best) then best = a end
  end
  return best
end

-- What a suspension carries away at temperature t.
local function capacity(p, t)
  return (p.cold_suspension and C.HEAT_LINK_W or C.BARE_LINK_W) * (t / 20) ^ 2
end

--[[
Settle the temperature of a detector's test masses, and what follows from it. Runs once the
detector's configuration is known, before its noise curve. ctx: vertex, arms, config, kagra.
Sets p.temperature, the sapphire mass cap and, with K.13, the laser power; adds notices and
problems; and leaves the state in ev.cryo for the status panel, and in ev.lacking the stations
that a notice about a cryostat or a cryocooler asks to fit one, by unit number.
]]
function C.apply(v, p, ev, ctx, missing)
  local vertex = ctx.vertex
  local stations = {vertex}
  for _, arm in ipairs(ctx.arms) do stations[#stations + 1] = arm.end_station end
  v.cryo = v.cryo or {}
  local state = v.cryo

  -- Sapphire grows only so large: a detector with sapphire masses has their mass.
  local sapphire, cold_masses = false, true
  for i = 2, #stations do
    local st = stations[i]
    if S.count_item(st, C.SAPPHIRE) > 0 then sapphire = true end
    if S.count_item(st, C.SAPPHIRE) + S.count_item(st, C.SILICON) < 1 then cold_masses = false end
  end
  if sapphire then p.mass = math.min(p.mass, p.sapphire_mass) end

  -- Cryocoolers shake the masses they cool, until K.4.
  local running, stopped = {}, {}
  for _, st in ipairs(stations) do running[st.unit_number], stopped[st.unit_number] = cooled(st, S.DT) end
  if not p.cooler_damping then
    for _, on in pairs(running) do
      if on then ctx.config.cooler_vibration = 1 break end
    end
  end

  local target = p.temperature
  local function room()
    for _, st in ipairs(stations) do state[st.unit_number] = nil end
    p.temperature = math.max(target, C.ROOM)
    ev.cryo = nil
  end
  if target >= C.ROOM then return room() end
  if not cold_masses then
    missing("cold-test-mass")
    return room()
  end

  local o = N.optics(p, ctx.config)
  local cap_factor, report = 1, {stations = {}}
  local plans = {}
  local lacking, uncooled, unshielded = {cryocooler = {}, cryostat = {}}, {}, {}
  ev.lacking = lacking
  for i, st in ipairs(stations) do
    local floor = target
    if target < C.CRYOSTAT_BELOW and S.count_item(st, C.CRYOSTAT) == 0 then
      floor = math.max(floor, C.RADIATIVE_FLOOR)
      unshielded[#unshielded + 1] = S.chamber_name(vertex, ctx.arms, st)
      lacking.cryostat[st.unit_number] = true
    end
    -- The vertex holds both input masses.
    local masses = i == 1 and 2 or 1
    local a = i == 1 and 1 or (absorption_of(st, p) or 1)
    -- Point absorbers (2.21) heat a cold mass too.
    if ev.dirty and ev.dirty[st.unit_number] then a = a * C.POINT_ABSORBER_HEAT end
    local absorbed = o.arm_power * C.ABSORPTION * p.absorption * a * masses
    local heat_t = 20 * math.sqrt(absorbed / capacity(p, 20))
    if p.heat_cap and heat_t > floor and absorbed > 0 then
      cap_factor = math.min(cap_factor, capacity(p, floor) / absorbed)
    end
    plans[i] = {st = st, floor = floor, absorbed = absorbed, heat_t = heat_t}
    if not running[st.unit_number] then
      local why = stopped[st.unit_number]
      uncooled[#uncooled + 1] = {"gw.cooler-" .. why, S.chamber_name(vertex, ctx.arms, st)}
      if why == "none" then lacking.cryocooler[st.unit_number] = true end
    end
  end
  if #unshielded > 0 then missing("cryostat", C.CRYOSTAT_BELOW, C.RADIATIVE_FLOOR, S.name_list(unshielded)) end
  if #uncooled > 0 then missing("cryocooler", S.name_list(uncooled)) end
  if cap_factor < 1 then
    p.laser_watts = p.laser_watts * cap_factor
    report.capped = cap_factor
  end

  local warmest, decay = 0, 1 - math.exp(-S.DT / C.COOL_TAU)
  for _, plan in ipairs(plans) do
    local unit = plan.st.unit_number
    local s = state[unit] or {t = C.ROOM}
    state[unit] = s
    local goal = plan.floor
    if not report.capped then goal = math.max(goal, plan.heat_t) end
    if not running[unit] then goal = C.ROOM end
    goal = math.min(goal, C.ROOM)
    s.t = s.t + (goal - s.t) * decay
    warmest = math.max(warmest, s.t)
    local absorbed = plan.absorbed * (report.capped or 1)
    report.stations[#report.stations + 1] = {t = s.t, goal = goal, absorbed = absorbed}
    report.absorbed = math.max(report.absorbed or 0, absorbed)
  end
  p.temperature = warmest
  report.temperature = warmest
  ev.cryo = report

  -- bKAGRA (K.12): a KAGRA-type detector learns to hold lock with its masses cold.
  if ctx.kagra and warmest < C.WARM then
    local t = vertex.force.technologies[C.BKAGRA_TECH]
    if not (t and t.researched) then table.insert(ev.problems, {"gw.problem-bkagra"}) end
  end
end

------------------------------------------------------------------------------
-- Opening a cold chamber
------------------------------------------------------------------------------

local function station_of(entity)
  if Detectors.is_station(entity.name) then return entity end
end

local function contents_key(station)
  local inv = station.get_inventory(defines.inventory.chest)
  local parts = {}
  for _, item in pairs(inv and inv.get_contents() or {}) do
    parts[#parts + 1] = item.name .. ":" .. (item.quality or "") .. ":" .. item.count
  end
  table.sort(parts)
  return table.concat(parts, ",")
end

local function cold_state(station)
  for _, v in pairs(storage.vertices or {}) do
    local s = v.cryo and v.cryo[station.unit_number]
    if s then return s end
  end
end

-- Opening a cold station's chamber is allowed, to see the status panel, but changing what
-- it holds means warming it first: the station is back at room temperature when the
-- chamber closes, and cools down again from there.
function C.on_gui_opened(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end
  local station = station_of(entity)
  local s = station and cold_state(station)
  if not (s and s.t < C.WARM) then return end
  s.opened = {player = event.player_index, contents = contents_key(station)}
  game.get_player(event.player_index).create_local_flying_text{
    text = {"gw.cryostat-cold", math.floor(s.t)}, create_at_cursor = true}
end

function C.on_gui_closed(event)
  local entity = event.entity
  if not (entity and entity.valid) then return end
  local station = station_of(entity)
  local s = station and cold_state(station)
  if not (s and s.opened and s.opened.player == event.player_index) then return end
  local changed = contents_key(station) ~= s.opened.contents
  s.opened = nil
  if changed then
    s.t = C.ROOM
    station.force.print({"gw.cryostat-warmed", S.gps(station)})
  end
end

return C
