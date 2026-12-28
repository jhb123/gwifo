--[[
The parts that let a detector use what its force has researched (parts/, shared/parts.lua).

Research sets what a detector could do (shared/techtree.lua detector_params). The hardware
built into it decides what it does: a finesse needs input test masses in the vertex chamber,
squeezing needs a squeezer in the laser, and so on. Without the part a parameter falls back to
what the detector had before, and the status panel says which part is missing. A kilometre
detector needs the whole initial LIGO configuration (2.2) before it can lock at all.

Each rule names the parameter, the value it falls back to, and how to tell whether the part
is there. Rules that a part satisfies as an alternative to research, such as the
superattenuator (2.11), lower a parameter instead.
]]

local Detectors = require("shared.detectors")
local S = require("scripts.detector.state")
local Noise = require("scripts.noise")
local LaserBay = require("scripts.detector.laser_bay")

local F = {}

local count_item = S.count_item

F.FREQUENCY_REFERENCE = "gw-frequency-reference"
F.MODE_CLEANER = "gw-mode-cleaner"
F.OUTPUT_MODE_CLEANER = "gw-output-mode-cleaner"
F.PHOTODETECTOR = "gw-photodetector"
F.INGAAS_PHOTODETECTOR = "gw-ingaas-photodetector"
F.PHOTODETECTORS = {F.PHOTODETECTOR, F.INGAAS_PHOTODETECTOR}
F.FILTER_CAVITY = "gw-filter-cavity"
F.KM_FILTER_CAVITY = "gw-km-filter-cavity"
F.SQUEEZER = "gw-squeezer"
F.POCKELS_CELL = "gw-pockels-cell"
F.LASER_SERVO = "gw-laser-servo"
F.SEISMOMETER = "gw-seismometer"
F.SUPERATTENUATOR = "gw-superattenuator"
F.GATE_VALVE = "gw-gate-valve"
F.INPUT_TEST_MASS = "gw-input-test-mass"
F.DELAY_LINE_MIRROR = "gw-delay-line-mirror"
F.POWER_RECYCLING_MIRROR = "gw-power-recycling-mirror"
F.SIGNAL_RECYCLING_MIRROR = "gw-signal-recycling-mirror"
-- The test masses an end station may hold. Only the low-loss ones let `susp` fall (1.27).
F.TEST_MASS = "gw-test-mass"
F.FUSED_SILICA_TEST_MASS = "gw-fused-silica-test-mass"
F.SAPPHIRE_TEST_MASS = "gw-sapphire-test-mass"
F.SILICON_TEST_MASS = "gw-silicon-test-mass"
F.TEST_MASSES = {F.TEST_MASS, F.FUSED_SILICA_TEST_MASS, F.SAPPHIRE_TEST_MASS, F.SILICON_TEST_MASS}
F.LOW_LOSS_TEST_MASSES = {F.FUSED_SILICA_TEST_MASS, F.SAPPHIRE_TEST_MASS, F.SILICON_TEST_MASS}

-- How many of a list of items an entity holds.
function F.count_any(entity, names)
  local n = 0
  for _, name in ipairs(names) do n = n + count_item(entity, name) end
  return n
end

-- Seismometers that make a full array round one test-mass station, and how far from the
-- station's edge they may stand (Driggers, Harms & Adhikari 2012 placed a few to a dozen).
F.SEISMOMETERS_PER_STATION = 4
F.SEISMOMETER_REACH = 6
-- The 300 m filter cavity of 2.27, as at the LIGO sites in O4, lets no more than 10 dB of
-- squeezing through; the kilometre one of 3.10 lets more.
F.SHORT_CAVITY_MAX_SQUEEZE_DB = 10
-- The standard photodetector's quantum efficiency, above which `readout_eff` needs the high
-- quantum efficiency InGaAs one (99 %, Vahlbruch et al. 2016 measured 15 dB with such
-- photodiodes).
F.STANDARD_QE = 0.9
-- DC readout works without an output mode cleaner, but then junk light reaches the
-- photodetector with the local oscillator: higher-order modes, from the two arms' beams not
-- matching (mirror figure errors, thermal lensing) and from light that the mirrors' rough or
-- flawed surfaces scatter into them, and the RF sidebands. It adds shot noise, carries no
-- signal, and is not squeezed (Fricke et al. 2012). It is not `scatter`, the stray light that
-- baffles catch and that re-enters the beam as noise of its own. Junk light half as strong as the local oscillator makes DC readout no better
-- than heterodyne.
-- A share chosen for the game; Fricke et al. 2012 give the power at the dark
-- port before and after Enhanced LIGO's output mode cleaner, from which it could be set.
F.JUNK_LIGHT = 0.5
-- The ground motion a superattenuator over every test-mass chamber leaves, as 2.12's
-- active platforms do (Braccini et al. 2005 measured more, but the game asks for parity).
F.SUPERATTENUATOR_GROUND = 0.01

local function box(entity, margin)
  local p, h = entity.position, entity.tile_width / 2 + margin
  return {{p.x - h, p.y - h}, {p.x + h, p.y + h}}
end

-- Entities of a name whose footprint comes within `margin` tiles of another's.
local function near(entity, name, margin)
  return entity.surface.find_entities_filtered{name = name, area = box(entity, margin + 0.4), force = entity.force}
end

------------------------------------------------------------------------------
-- The laser
------------------------------------------------------------------------------

--[[
The lasers that shine down an arm: each touches the vertex chamber opposite the arm and in
line with it. Returns a list of {laser = entity}. dirs: the arm directions to look along.
]]
function F.find_lasers(vertex, class, dirs)
  local surface = vertex.surface
  local found = {}
  local reach = class.reach + 6
  local area = {{vertex.position.x - reach, vertex.position.y - reach},
                {vertex.position.x + reach, vertex.position.y + reach}}
  local lasers = surface.find_entities_filtered{name = class.lasers, area = area}
  local vhalf = class.reach - 0.5
  for _, d in ipairs(dirs) do
    for _, l in pairs(lasers) do
      if Detectors.shines_down(vertex.position, vhalf, l.position, l.tile_width / 2, d) then
        found[#found + 1] = {laser = l}
      end
    end
  end
  return found
end

------------------------------------------------------------------------------
-- The argon-ion laser
------------------------------------------------------------------------------

-- An argon-ion laser turns a fraction of a percent of its input into light (techtree.md,
-- 1.10): 0.5 W of green light takes tens of kilowatts and a flow of cooling water. The
-- Nd:YAG ring laser (1.17) is efficient enough to need neither.
F.ARGON_LASER = "gw-prototype-laser"
F.ARGON_POWER_KW = 60
F.NDYAG_POWER_KW = 2
F.ARGON_WATER_PER_SECOND = 20
F.NDYAG_TECH = "gw-nd-yag-laser"

local function ndyag(force)
  local t = force.technologies[F.NDYAG_TECH]
  return t and t.researched
end

-- Set a prototype laser's power draw to the laser its force can build.
function F.set_laser_power(entity)
  if not (entity.valid and entity.name == F.ARGON_LASER) then return end
  local kw = ndyag(entity.force) and F.NDYAG_POWER_KW or F.ARGON_POWER_KW
  entity.power_usage = kw * 1000 / 60
  entity.electric_buffer_size = kw * 1000
end

function F.set_all_laser_power(force)
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = F.ARGON_LASER, force = force}) do
      F.set_laser_power(e)
    end
  end
end

-- Draw a second's cooling water for an argon laser from a pipe or tank touching it.
-- Returns whether it got enough. A Nd:YAG laser needs none.
function F.cool(laser, dt)
  if laser.name ~= F.ARGON_LASER or ndyag(laser.force) then return true end
  local need = F.ARGON_WATER_PER_SECOND * dt
  local box_ = box(laser, 0.6)
  for _, e in pairs(laser.surface.find_entities_filtered{area = box_, type = {"pipe", "pipe-to-ground", "storage-tank", "infinity-pipe"}}) do
    local fluid = e.get_fluid(1)
    if fluid and fluid.name == "water" then
      local got = e.remove_fluid_segment_fluid(1, need)
      if got and got.amount >= need * 0.99 then return true end
    end
  end
  return false
end

------------------------------------------------------------------------------
-- The rules
------------------------------------------------------------------------------

-- The test-mass stations of a detector: the vertex chamber and its end stations.
local function stations(vertex, arms)
  local list = {vertex}
  for _, arm in ipairs(arms) do list[#list + 1] = arm.end_station end
  return list
end

-- Whether a station has a superattenuator touching it.
local function attenuated(station)
  return #near(station, F.SUPERATTENUATOR, 0.5) > 0
end

--[[
Apply the parts to a detector's parameters p, in place. ev gains `notices`, the parts it is
missing, which do not stop it locking, and problems for what does. ctx: vertex, class, arms,
lasers (from find_lasers), scan_arm.
]]
function F.apply(p, ev, ctx)
  local vertex, class, arms = ctx.vertex, ctx.class, ctx.arms
  local notices = {}
  ev.notices = notices
  local function missing(key, ...) notices[#notices + 1] = {"gw.notice-" .. key, ...} end

  -- Input test masses: one for each arm makes it a Fabry-Perot cavity (1.13).
  local itm = count_item(vertex, F.INPUT_TEST_MASS)
  local prm = count_item(vertex, F.POWER_RECYCLING_MIRROR)
  if class.needs_configuration then
    -- Initial LIGO (2.2): a kilometre detector is built as a power-recycled Fabry-Perot
    -- Michelson, and does not lock without the parts of one.
    if itm < 2 then table.insert(ev.problems, {"gw.problem-input-test-mass"}) end
    if prm < 1 then table.insert(ev.problems, {"gw.problem-power-recycling-mirror"}) end
  end
  local cavities = p.finesse > 0
  if cavities and itm < 2 then
    p.finesse = 0
    missing("input-test-mass")
  end
  -- Without cavities, a prototype's arms can be delay lines (1.12), each folded between a
  -- near mirror here and its end test mass. The kilometre detector takes only cavities (2.2).
  if p.passes > 1 and p.finesse <= 0
      and (class.needs_configuration or count_item(vertex, F.DELAY_LINE_MIRROR) < 2) then
    p.passes = 1
    if not (class.needs_configuration or cavities) then missing("delay-line-mirror") end
  end
  if p.recycling > 1 and prm < 1 then
    p.recycling = 1
    missing("power-recycling-mirror")
  end
  -- The signal-recycling mirror sits at the dark port, in the vertex chamber (1.19, 2.25).
  if (p.signal_recycling > 1 or p.rse) and count_item(vertex, F.SIGNAL_RECYCLING_MIRROR) < 1 then
    p.signal_recycling, p.rse, p.sr_detuning = 1, false, false
    missing("signal-recycling-mirror")
  end

  -- A steel test mass rings with its own mechanical loss, whatever hangs it (1.27).
  if p.susp < 1 then
    for _, arm in pairs(arms) do
      if arm.end_station and F.count_any(arm.end_station, F.LOW_LOSS_TEST_MASSES) < 1 then
        p.susp = 1
        missing("fused-silica-test-mass")
        break
      end
    end
  end

  -- The laser's servo, in its bay, holds its amplitude and frequency steady (1.14): to the
  -- reference cavity in the bay with it, and by the prestabilised laser's loops (2.6). Its light passes
  -- the input mode cleaner in the vertex chamber (1.15).
  local referenced, servoed = false, false
  for _, l in ipairs(ctx.lasers or {}) do
    if LaserBay.count(l.laser, F.FREQUENCY_REFERENCE) > 0 then referenced = true end
    if LaserBay.count(l.laser, F.LASER_SERVO) > 0 then servoed = true end
  end
  local cleaned = count_item(vertex, F.MODE_CLEANER) > 0
  if p.freq < 1 and not (referenced and servoed) then
    p.freq = 1
    if not servoed then missing("laser-servo") end
    if not referenced then missing("frequency-reference") end
  end
  if p.mode_cleaner < 1 and not cleaned then
    p.mode_cleaner = 1
    missing("mode-cleaner")
  end

  -- DC readout (2.24) and balanced homodyne readout (2.32) work without an output mode
  -- cleaner, but the junk light it would have removed adds shot noise.
  if p.readout ~= "rf" and count_item(vertex, F.OUTPUT_MODE_CLEANER) < 1 then
    p.junk_light = F.JUNK_LIGHT
    missing("output-mode-cleaner")
  end
  -- A readout that keeps more than the standard photodetector turns into signal needs the
  -- high quantum efficiency InGaAs one (2.24).
  if p.readout_eff > F.STANDARD_QE and count_item(vertex, F.INGAAS_PHOTODETECTOR) < 1 then
    p.readout_eff = F.STANDARD_QE
    missing("ingaas-photodetector")
  end

  -- The squeezer goes in the laser, whose light pumps it (2.26), and a filter cavity in the
  -- vertex chamber rotates its squeezing with frequency (2.27); more than 10 dB needs the
  -- kilometre one (3.10).
  if p.squeeze_db > 0 then
    local squeezed = false
    for _, l in ipairs(ctx.lasers or {}) do
      if LaserBay.count(l.laser, F.SQUEEZER) > 0 then squeezed = true end
    end
    if not squeezed then
      p.squeeze_db, p.squeeze_fd = 0, false
      missing("squeezer")
    else
      local km = count_item(vertex, F.KM_FILTER_CAVITY) > 0
      local any = km or count_item(vertex, F.FILTER_CAVITY) > 0
      ev.filter_cavity = km and "km" or (any and "short" or nil)
      if p.squeeze_fd and not any then
        p.squeeze_fd = false
        missing("filter-cavity")
      end
      if p.squeeze_db > F.SHORT_CAVITY_MAX_SQUEEZE_DB and not km then
        p.squeeze_db = F.SHORT_CAVITY_MAX_SQUEEZE_DB
        missing("km-filter-cavity")
      end
    end
  end

  -- Seismometers round each test-mass station measure the ground whose pull they subtract
  -- (2.33). Each station's share of the subtraction grows with its array.
  if p.nn < 1 and #arms > 0 then
    local list = stations(vertex, arms)
    local coverage = 0
    for _, st in ipairs(list) do
      local n = #near(st, F.SEISMOMETER, F.SEISMOMETER_REACH)
      coverage = coverage + math.min(1, n / F.SEISMOMETERS_PER_STATION)
    end
    coverage = coverage / #list
    if coverage < 1 then missing("seismometers", F.SEISMOMETERS_PER_STATION) end
    p.nn = 1 - (1 - p.nn) * coverage
  end

  -- A superattenuator over every test-mass chamber does without power what active
  -- isolation (2.12) does (2.11).
  if p.superattenuator and #arms == 2 then
    local all = true
    for _, st in ipairs(stations(vertex, arms)) do
      if not attenuated(st) then all = false end
    end
    if all then p.ground = math.min(p.ground, F.SUPERATTENUATOR_GROUND) end
  end
  return p
end

------------------------------------------------------------------------------
-- Point absorbers (2.21)
------------------------------------------------------------------------------

F.CLEANROOM = "gw-cleanroom"
-- Advanced LIGO ran at about 200 to 400 kW in its arms in O3 and O4 rather than its
-- 750 kW design, held back by point absorbers (Brooks et al. 2021).
F.POINT_ABSORBER_ARM_W = 4e5
-- A cold test mass with point absorbers absorbs more of the beam too: see
-- POINT_ABSORBER_HEAT in scripts/detector/cryogenics.lua.

-- The optics point absorbers settle on: the test masses' coatings (Brooks et al. 2021).
local OPTICS = {[F.INPUT_TEST_MASS] = true}
for _, name in ipairs(F.TEST_MASSES) do OPTICS[name] = true end

local function contents_key(station)
  local inv = station.get_inventory(defines.inventory.chest)
  local parts = {}
  for _, item in pairs(inv and inv.get_contents() or {}) do
    if OPTICS[item.name] then parts[#parts + 1] = item.name .. ":" .. (item.quality or "") .. ":" .. item.count end
  end
  table.sort(parts)
  return table.concat(parts, ",")
end

--[[
Whether each test-mass station of a kilometre detector has point absorbers. A station whose
test masses change with no cleanroom against it has them, until its optics are put in again
with one. A detector built by /gw-demo starts clean (v.clean_install). Returns the set of
dirty station unit numbers, and records it in ev.dirty.
]]
function F.track_cleanliness(v, ev, stations)
  v.optics = v.optics or {}
  local dirty = {}
  for _, st in ipairs(stations) do
    local key = contents_key(st)
    local rec = v.optics[st.unit_number]
    if not rec or rec.key ~= key then
      local clean = #near(st, F.CLEANROOM, 0.6) > 0 or (not rec and v.clean_install)
      rec = {key = key, dirty = not clean}
      v.optics[st.unit_number] = rec
    end
    if rec.dirty then dirty[st.unit_number] = true end
  end
  ev.dirty = dirty
  return dirty
end

-- Hold the arm power to what optics with point absorbers can take. Runs once the
-- configuration is known.
function F.point_absorbers(p, ev, config, missing)
  if not (ev.dirty and next(ev.dirty)) then return end
  local o = Noise.optics(p, config)
  missing("point-absorbers", string.format("%.0f", F.POINT_ABSORBER_ARM_W / 1000))
  if o.arm_power > F.POINT_ABSORBER_ARM_W then
    p.laser_watts = p.laser_watts * F.POINT_ABSORBER_ARM_W / o.arm_power
    ev.absorber_cap = F.POINT_ABSORBER_ARM_W / o.arm_power
  end
end

return F
