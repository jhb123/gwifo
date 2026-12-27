--[[
Environmental noise, runtime: the factory as heard by each interferometer.

Every noisy entity is a source with a spectrum (scripts/sources.lua) at 10 m. The
ground carries it to the three test-mass stations of each detector, the vertex and
the two end stations (scripts/ground.lua), and noise.lua couples it into the curve.

Cost. A factory has tens of thousands of machines, so nothing here scans them
every second:
  - Sources are registered from build and removal events, and their distances to
    each station are computed once, when the source or the detector is built, and
    kept as a distance bucket and a projection on the arm.
  - A few hundred sources a tick, of those a detector or a survey hears, are sampled in turn for whether they are working,
    and at what speed, productivity, and power draw.
  - Sources with the same spectrum share a group, and each detector keeps, per group
    and distance bucket, the summed weight of its sources. Sampling changes a weight
    only when a source's state changes, and an update costs groups x buckets x grid
    points, whatever the number of machines.
Trains, rocket launches, and explosions are few at any time and are handled
directly each update.
]]

local N = require("scripts.noise")
local G = require("scripts.ground")
local S = require("scripts.sources")

local E = {}

E.SAMPLES_PER_TICK = 200
E.LOCK_LOSS_PPV = 1e-3      -- m/s at a station. LIGO loses lock to earthquakes at about
                            -- 1e-6 m/s near 0.05 Hz, where nothing isolates; blasts
                            -- shake at tens of Hz, where the suspensions do (game choice)
E.GLITCH_DECAY = 2          -- s, ring-down time of a transient's coda
E.MAX_TRANSIENTS = 30
E.GRAVITY_RANGE = 50        -- m; beyond this a carriage's own pull is out of band
E.CHORUS_RADIUS = 30        -- tiles within which nests beat in step
E.CARGO_SCALE = 10          -- Factorio's stacks are light: a full ore wagon is 4 t of
                            -- items, a real hopper wagon carries 100 t (game choice)
-- The grid point, near 30 Hz, at which a breakdown compares sources of one kind.
E.K_NOTE = 1
for k, f in ipairs(G.FREQS) do if f <= 30 then E.K_NOTE = k end end
E.TONNES_PER_WEIGHT = 0.05  -- rolling stock weight to tonnes: a locomotive's 2000 is 100 t

E.TYPES = {
  "assembling-machine", "furnace", "rocket-silo", "mining-drill", "generator", "boiler",
  "lab", "reactor", "pump", "offshore-pump", "unit-spawner", "turret",
}
local IS_TYPE = {}
for _, t in ipairs(E.TYPES) do IS_TYPE[t] = true end
-- Sources of other types, by name: the mod's own turbo pumping stations, which LIGO
-- runs only to pump down because they shake the ground.
E.NAMED = {["gw-pump-turbo"] = "turbo-pump", ["gw-pump-turbo-buried"] = "turbo-pump",
           ["gw-prototype-turbo-pump"] = "bench-turbo"}
-- Machines that make no noise of their own: a Weber bar is a quiet instrument
-- (scripts/weber_bars.lua), not a press.
E.QUIET = {["gw-weber-bar"] = true}

-- Rocket launch sequence: how hard the engines push the ground in each phase.
local LAUNCH_LEVEL

-- Sprite cycles and explosion yields from data-final-fixes.lua. Prototypes do not
-- change while a game runs, so this is read once per load.
local ENV_DATA
local function env_data()
  if not ENV_DATA then
    local md = prototypes.mod_data["gw-environment"]
    ENV_DATA = md and md.data or {sprite_hz = {}, explosion_kg = {}}
  end
  return ENV_DATA
end

function E.init()
  storage.env = storage.env or {}
  local s = storage.env
  s.sources = s.sources or {}
  s.groups = s.groups or {}
  s.vertices = s.vertices or {}
  s.transients = s.transients or {}
  s.hardness = s.hardness or {}
end

------------------------------------------------------------------------------
-- Classification and state
------------------------------------------------------------------------------

local function energy_kind(proto)
  if proto.burner_prototype then return "generic-burner" end
  return "generic-electric"
end

function E.kind_of(entity)
  local t, name, proto = entity.type, entity.name, entity.prototype
  if E.NAMED[name] then return E.NAMED[name] end
  if E.QUIET[name] then return nil end
  if t == "assembling-machine" then
    if name:find("^assembling%-machine") then return "assembler" end
    if name == "chemical-plant" or name == "oil-refinery" then return name end
    return energy_kind(proto)
  elseif t == "mining-drill" then
    local cats = proto.resource_categories
    if name == "pumpjack" or (cats and cats["basic-fluid"]) then return "pumpjack" end
    if proto.burner_prototype then return "burner-drill" end
    return "electric-drill"
  elseif t == "generator" then
    if name:find("turbine") then return "steam-turbine" end
    return "steam-engine"
  elseif t == "unit-spawner" then
    return "nest"
  elseif t == "turret" then
    if entity.force.name == "enemy" then return "worm" end
    return nil
  elseif t == "lab" then
    return "lab"
  elseif t == "rocket-silo" or t == "reactor" or t == "pump" or t == "offshore-pump" then
    return "generic-electric"
  elseif t == "furnace" or t == "boiler" then
    return energy_kind(proto)
  end
  return nil
end

local WORKING, LOW_POWER

local function bucket(x, step) return math.floor(x / step + 0.5) * step end

local function ore_hardness(target)
  if not (target and target.valid) then return 1 end
  local h = storage.env.hardness
  local name = target.name
  if not h[name] then h[name] = target.prototype.mineable_properties.mining_time or 1 end
  return h[name]
end

local MODULE_TYPES = {["assembling-machine"] = true, ["furnace"] = true, ["rocket-silo"] = true,
                      ["mining-drill"] = true, ["lab"] = true}

-- Sample one source: how active it is (0 to 1, a power weight) and the state of its
-- spectrum. Returns act, key, state.
local function sample(rec)
  local e = rec.e
  local kind = rec.kind
  WORKING = WORKING or defines.entity_status.working
  LOW_POWER = LOW_POWER or defines.entity_status.low_power
  local state = {name = rec.name, kind = kind, sprite = env_data().sprite_hz[rec.name]}
  local act = 0

  if kind == "nest" or kind == "worm" then
    local surface = e.surface
    local enemy = game.forces.enemy
    local evo = enemy and enemy.get_evolution_factor(surface) or 0
    state.evo = bucket(evo, 0.1)
    -- Agitation: pollution reaching the nest stirs it up (game choice: up to 5x).
    act = 1 + math.min(4, surface.get_pollution(e.position) / 50)
    if kind == "nest" then
      -- Chorus: nests close together phase-lock, as coupled oscillators do, so a
      -- cluster of n sums coherently, as n^2 in power, not n. Each nest carries n.
      act = act * surface.count_entities_filtered{type = "unit-spawner", position = e.position,
                                                  radius = E.CHORUS_RADIUS}
    end
  elseif kind == "turbo-pump" or kind == "bench-turbo" then
    -- Spinning whenever it has power.
    local cap = e.electric_buffer_size
    act = (cap and cap > 0 and e.energy / cap > 0.5) and 1 or 0
  elseif rec.type == "generator" then
    -- A generator disabled by script or circuit keeps its last tick's output.
    local max = rec.max_power or 0
    if max > 0 and e.active then act = math.min(1, (e.energy_generated_last_tick or 0) / max) end
    if act < 0.01 then act = 0 end
  else
    local status = e.status
    if status == WORKING then act = 1
    elseif status == LOW_POWER then act = 0.5
    elseif status == nil and rec.type == "reactor" then act = e.temperature > 500 and 1 or 0
    end
  end

  if act > 0 and MODULE_TYPES[rec.type] then
    -- Speed, productivity, and power draw, with every module, beacon, quality, and
    -- research bonus already in them. Guarded: modded entities of these types may not
    -- expose every field.
    pcall(function()
      if rec.base_speed and rec.base_speed > 0 then
        state.speed = bucket(e.crafting_speed / rec.base_speed, 0.05)
      else
        state.speed = bucket(1 + e.speed_bonus, 0.05)
      end
      state.prod = bucket(e.productivity_bonus, 0.05)
      state.power = bucket(math.max(0.2, 1 + e.consumption_bonus), 0.1)
    end)
    if kind == "electric-drill" or kind == "burner-drill" then
      state.hardness = ore_hardness(e.mining_target)
    end
  end
  state.kw = rec.kw

  if act <= 0 then return 0, nil, nil end
  local key = table.concat({kind, rec.name, state.speed or 1, state.prod or 0, state.power or 1,
                            state.hardness or 1, state.evo or 0}, "|")
  return act, key, state
end

------------------------------------------------------------------------------
-- Weights: per detector, per group, per distance bucket
------------------------------------------------------------------------------

local function add_weight(t, key, b, w)
  local row = t[key]
  if not row then row = {}; t[key] = row end
  local v = (row[b] or 0) + w
  if math.abs(v) < 1e-12 then v = nil end
  row[b] = v
  if next(row) == nil then t[key] = nil end
end

local function apply(rec, sign)
  if not rec.key or rec.act <= 0 then return end
  local w = sign * rec.act
  for vunit, links in pairs(rec.links) do
    local V = storage.env.vertices[vunit]
    if V then
      for _, L in ipairs(links) do
        add_weight(V.wd, rec.key, L.b, w * L.c2)
        add_weight(V.wu[L.st], rec.key, L.b, w)
      end
    end
  end
end

-- Distance buckets and arm projections from a source to each station of a detector.
local function links_for(rec, V)
  if rec.surface ~= V.surface then return nil end
  local links = {}
  for i, st in ipairs(V.stations) do
    local c2, r = G.projection2(rec, st, st.arms)
    if r <= G.R_MAX then links[#links + 1] = {st = i, b = G.bucket(r), c2 = c2} end
  end
  if #links == 0 then return nil end
  return links
end

------------------------------------------------------------------------------
-- Registration
------------------------------------------------------------------------------

function E.register(entity)
  if not (entity and entity.valid and (IS_TYPE[entity.type] or E.NAMED[entity.name])) then return end
  local unit = entity.unit_number
  if not unit or storage.env.sources[unit] then return end
  local kind = E.kind_of(entity)
  if not kind then return end
  local proto = entity.prototype
  local rec = {
    e = entity, unit = unit, kind = kind, name = entity.name, type = entity.type,
    surface = entity.surface.index, x = entity.position.x, y = entity.position.y,
    act = 0, links = {},
  }
  if entity.type == "generator" then rec.max_power = proto.get_max_power_output(entity.quality) or 0 end
  if entity.type == "assembling-machine" or entity.type == "furnace" or entity.type == "rocket-silo" then
    rec.base_speed = proto.get_crafting_speed()
  end
  local ok, usage = pcall(proto.get_max_energy_usage, entity.quality)
  if ok and usage and usage > 0 then rec.kw = usage * 60 / 1000 end -- J/tick to kW
  for vunit, V in pairs(storage.env.vertices) do rec.links[vunit] = links_for(rec, V) end
  storage.env.sources[unit] = rec
end

function E.unregister(unit)
  local s = storage.env
  local rec = unit and s.sources[unit]
  if not rec then return end
  apply(rec, -1)
  if s.cursor == unit then s.cursor = next(s.sources, unit) end
  s.sources[unit] = nil
end

function E.scan_all()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{type = E.TYPES}) do E.register(e) end
    for name in pairs(E.NAMED) do
      for _, e in pairs(surface.find_entities_filtered{name = name}) do E.register(e) end
    end
  end
end

-- A detector's stations: {x, y, arms = {unit vectors}}. Rebuilds this detector's
-- weights when the geometry changes.
function E.set_vertex(vunit, surface_index, stations)
  local s = storage.env
  local sig = {surface_index}
  for _, st in ipairs(stations) do sig[#sig + 1] = string.format("%.1f,%.1f", st.x, st.y) end
  sig = table.concat(sig, ";")
  local V = s.vertices[vunit]
  if V and V.sig == sig then return end
  V = {sig = sig, surface = surface_index, stations = stations, wd = {}, wu = {}}
  for i = 1, #stations do V.wu[i] = {} end
  s.vertices[vunit] = V
  for _, rec in pairs(s.sources) do
    rec.links[vunit] = links_for(rec, V)
    if rec.links[vunit] and rec.key and rec.act > 0 then
      for _, L in ipairs(rec.links[vunit]) do
        add_weight(V.wd, rec.key, L.b, rec.act * L.c2)
        add_weight(V.wu[L.st], rec.key, L.b, rec.act)
      end
    end
  end
end

function E.remove_vertex(vunit)
  local s = storage.env
  if not s.vertices[vunit] then return end
  s.vertices[vunit] = nil
  for _, rec in pairs(s.sources) do rec.links[vunit] = nil end
end

------------------------------------------------------------------------------
-- Sampling, a few sources a tick
------------------------------------------------------------------------------

function E.on_tick()
  local s = storage.env
  local sources = s.sources
  local unit = s.cursor
  local gone
  for _ = 1, E.SAMPLES_PER_TICK do
    if unit ~= nil and sources[unit] == nil then unit = nil end
    unit = next(sources, unit)
    if unit == nil then s.rounds = E.rounds() + 1 break end
    local rec = sources[unit]
    if not rec.e.valid then
      gone = gone or {}
      gone[#gone + 1] = unit
    elseif s.listening or next(rec.links) ~= nil then
      local act, key, state = sample(rec)
      if act ~= rec.act or key ~= rec.key then
        apply(rec, -1)
        rec.act, rec.key = act, key
        if key and not s.groups[key] then s.groups[key] = state end
        apply(rec, 1)
      end
    end
  end
  s.cursor = unit
  -- Removed after the walk, so the walk's position stays a valid key.
  if gone then
    for _, u in ipairs(gone) do E.unregister(u) end
  end
end

------------------------------------------------------------------------------
-- Spectra
------------------------------------------------------------------------------

-- Rendered spectra, by group key. Not in storage: each is a pure function of the
-- group's state, so it is rebuilt after loading.
local cache = {}

local function group_spectrum(key)
  local hit = cache[key]
  if hit then return hit end
  local state = storage.env.groups[key]
  local comps = state and S.components(state.kind, state) or {}
  hit = {psd = S.render(comps), probe = S.density(comps, N.CRAB_FREQ)}
  cache[key] = hit
  return hit
end

local function transient_spectrum(comps)
  return {psd = S.render(comps), probe = S.density(comps, N.CRAB_FREQ)}
end

local new_acc, accumulate = G.new_acc, G.accumulate

local function station_distance(st, x, y)
  local dx, dy = st.x - x, st.y - y
  return math.sqrt(dx * dx + dy * dy)
end

-- Direct Newtonian pull of a passing carriage of mass m (kg) at closest distance b,
-- speed v: the acceleration pulse's spectrum is about (2 G m / (v b)) exp(-2 pi f b / v)
-- (Weiss 5.8, "motions of existing inhomogeneities"; the exponential is the large-
-- argument form of the Bessel K1 the exact pulse gives). Spread over the window and
-- turned into displacement.
local G_NEWTON = 6.674e-11
local function add_gravity(grav, m, b, v, c2, window)
  b = math.max(b, 2)
  local amp = 2 * G_NEWTON * m / (v * b)
  for i, f in ipairs(N.FREQS) do
    local a = amp * math.exp(-2 * math.pi * f * b / v)
    grav[i] = grav[i] + c2 * 2 * a * a / window / (2 * math.pi * f) ^ 4
  end
end

local function carriage_state(c, train_speed, max_speed)
  local proto = c.prototype
  local mass = (proto.weight or 1000) * E.TONNES_PER_WEIGHT
  if c.type == "cargo-wagon" then
    local inv = c.get_inventory(defines.inventory.cargo_wagon)
    if inv then
      local grams = 0
      for _, item in pairs(inv.get_contents()) do
        local ip = prototypes.item[item.name]
        grams = grams + item.count * (ip and ip.weight or 0)
      end
      mass = mass + grams / 1e6 * E.CARGO_SCALE
    end
  elseif c.type == "fluid-wagon" then
    -- A unit of fluid taken as a litre of water (game choice).
    for _, amount in pairs(c.get_fluid_contents()) do mass = mass + amount / 1000 * E.CARGO_SCALE end
  end
  local loco = c.type == "locomotive"
  local throttle = loco and math.min(1, math.abs(train_speed) / math.max(max_speed, 1e-6)) or nil
  return {
    v = math.abs(train_speed) * 60,
    mass = bucket(mass, 5),
    length = (proto.joint_distance or 4) + (proto.connection_distance or 3),
    joint = proto.joint_distance or 4,
    loco = loco,
    throttle = throttle and bucket(throttle, 0.1),
  }
end

-- The functions below add to a detector's sums. into(label) gives the accumulator that a
-- contributor's noise goes to, and note, if given, hears of each one at each station:
-- note(label, station, distance, weight, what), what = {entity or nil, x, y, id}.
local function add_trains(into, V, surface, window, note)
  local per_update = {}
  for _, train in pairs(game.train_manager.get_trains{surface = surface, is_moving = true}) do
    local speed = train.speed
    local max = math.max(train.max_forward_speed or 0, train.max_backward_speed or 0, 1e-6)
    for _, c in pairs(train.carriages) do
      local pos = c.position
      local near = false
      for _, st in ipairs(V.stations) do
        if station_distance(st, pos.x, pos.y) <= G.R_MAX then near = true break end
      end
      if near then
        local state = carriage_state(c, speed, max)
        local key = string.format("train|%.1f|%g|%g|%s|%s|%s", state.v, state.mass, state.length,
                                  tostring(state.loco), tostring(state.throttle), state.joint)
        local spec = per_update[key]
        if not spec then
          spec = transient_spectrum(S.carriage(state))
          per_update[key] = spec
        end
        local label = "train|" .. c.name
        for i, st in ipairs(V.stations) do
          local c2, r = G.projection2(pos, st, st.arms)
          if r <= G.R_MAX then
            local acc = into(label)
            accumulate(acc, spec, G.bucket(r), c2, 1, i, label, N.CRAB_FREQ)
            if note then
              note(label, i, r, c2 * spec.psd[E.K_NOTE] * G.T2[G.bucket(r)][E.K_NOTE],
                   {entity = c, x = pos.x, y = pos.y, id = c.unit_number})
            end
            if r < E.GRAVITY_RANGE and state.v > 0.1 then
              add_gravity(acc.gravity, state.mass * 1000, r, state.v, c2, window)
            end
          end
        end
      end
    end
  end
end

local function launch_level(status)
  if not LAUNCH_LEVEL then
    local s = defines.rocket_silo_status
    LAUNCH_LEVEL = {
      [s.engine_starting] = 0.3, [s.launch_starting] = 0.3, [s.launch_started] = 1.0,
      [s.rocket_rising] = 1.0, [s.rocket_flying] = 0.4,
    }
  end
  return LAUNCH_LEVEL[status]
end

local launch_cache = {}

-- Returns the largest peak ground velocity at a station from a launch, for lock loss.
local function add_launches(into, V, note)
  local peak = 0
  local where
  for _, rec in pairs(storage.env.sources) do
    if rec.type == "rocket-silo" and rec.links[V.unit] and rec.e.valid then
      local level = launch_level(rec.e.rocket_silo_status)
      if level then
        local spec = launch_cache[level]
        if not spec then
          spec = transient_spectrum(S.launch(level))
          launch_cache[level] = spec
        end
        for _, L in ipairs(rec.links[V.unit]) do
          local label = "launch|" .. rec.name
          accumulate(into(label), spec, L.b, L.c2, 1, L.st, label, N.CRAB_FREQ)
          if note then
            note(label, L.st, G.bucket_distance(L.b), L.c2 * G.T2[L.b][E.K_NOTE], {entity = rec.e, x = rec.x, y = rec.y, id = rec.unit})
          end
          local r = G.bucket_distance(L.b)
          local v = 3 * S.LAUNCH_V * level * math.sqrt(G.transfer2(r, S.LAUNCH_F))
          if v > peak then peak, where = v, rec.e end
        end
      end
    end
  end
  return peak, where
end

------------------------------------------------------------------------------
-- Transients
------------------------------------------------------------------------------

-- An explosion or other blast of `kg` TNT-equivalent at `pos`.
function E.add_blast(surface_index, pos, kg, label)
  local s = storage.env
  local near = false
  for _, V in pairs(s.vertices) do
    if V.surface == surface_index then
      for _, st in ipairs(V.stations) do
        if station_distance(st, pos.x, pos.y) <= G.R_MAX then near = true break end
      end
    end
  end
  if not near then return end
  if #s.transients >= E.MAX_TRANSIENTS then table.remove(s.transients, 1) end
  s.transients[#s.transients + 1] = {surface = surface_index, x = pos.x, y = pos.y, kg = kg,
                                     tick = game.tick, label = label or "explosion", fresh = true}
end

function E.on_trigger(event)
  if event.effect_id ~= "gw-boom" then return end
  local kg = env_data().explosion_kg[event.source_entity and event.source_entity.name or ""]
  local pos = event.source_position or event.target_position
  if kg and pos then E.add_blast(event.surface_index, pos, kg, "explosion") end
end

local blast_cache = {}

-- Adds the transients' coda to the spectrum, drops those that have rung down, and
-- returns the largest fresh peak velocity at a station of this detector.
local function add_transients(into, V, window, note)
  local s = storage.env
  local peak, where = 0, nil
  for n, t in ipairs(s.transients) do
    if t.surface == V.surface then
      local age = (game.tick - t.tick) / 60
      local decay = math.exp(-age / E.GLITCH_DECAY)
      local key = string.format("%.4g", t.kg)
      local spec = blast_cache[key]
      if not spec then
        local comps, ppv, f_c = S.explosion(t.kg, window)
        spec = transient_spectrum(comps)
        spec.ppv, spec.f_c = ppv, f_c
        blast_cache[key] = spec
      end
      for i, st in ipairs(V.stations) do
        local c2, r = G.projection2(t, st, st.arms)
        if r <= G.R_MAX then
          local label = "blast|" .. t.label
          accumulate(into(label), spec, G.bucket(r), decay * c2, decay, i, label, N.CRAB_FREQ)
          if note then
            note(label, i, r, decay * c2 * spec.psd[E.K_NOTE] * G.T2[G.bucket(r)][E.K_NOTE], {x = t.x, y = t.y, id = -n})
          end
          if t.fresh then
            local v = spec.ppv * math.sqrt(G.transfer2(r, spec.f_c))
            if v > peak then peak, where = v, {x = t.x, y = t.y, kg = t.kg} end
          end
        end
      end
    end
  end
  return peak, where
end

function E.expire_transients()
  local s = storage.env
  local keep = {}
  for _, t in ipairs(s.transients) do
    t.fresh = false
    if (game.tick - t.tick) / 60 < 7 * E.GLITCH_DECAY then keep[#keep + 1] = t end
  end
  s.transients = keep
end

------------------------------------------------------------------------------
-- The detector's view
------------------------------------------------------------------------------

local function env_acc(nst)
  local acc = new_acc(nst)
  acc.gravity = {}
  for i = 1, #N.FREQS do acc.gravity[i] = 0 end
  return acc
end

-- Add all that a detector hears. Returns the largest peak velocities of launches and blasts.
local function gather(V, into, window, note)
  local s = storage.env
  local function label_of(key)
    local g = s.groups[key]
    return g and (g.kind .. "|" .. g.name) or key
  end
  for key, row in pairs(V.wd) do
    local spec, label = group_spectrum(key), label_of(key)
    local acc = into(label)
    for b, w in pairs(row) do accumulate(acc, spec, b, w, 0, 1, label, N.CRAB_FREQ) end
  end
  -- Scattered light sees each station's ground motion whatever its direction.
  for i = 1, #V.stations do
    for key, row in pairs(V.wu[i]) do
      local psd = group_spectrum(key).psd
      local low = into(label_of(key)).low[i]
      for b, w in pairs(row) do
        local t2 = G.T2[b]
        for k = 1, G.K_LOW do low[k] = low[k] + w * psd[k] * t2[k] end
      end
    end
  end
  local surface = game.get_surface(V.surface)
  if surface then add_trains(into, V, surface, window, note) end
  local launch_peak, launch_where = add_launches(into, V, note)
  local blast_peak, blast_where = add_transients(into, V, window, note)
  return launch_peak, launch_where, blast_peak, blast_where
end

-- c.env for noise.lua, plus what the status panel needs. `window` is the update
-- interval in seconds.
function E.spectrum(vunit, window)
  local V = storage.env.vertices[vunit]
  if not V then return nil end
  V.unit = vunit
  local acc = env_acc(#V.stations)
  local launch_peak, launch_where, blast_peak, blast_where = gather(V, function() return acc end, window)
  local env = G.to_env(acc, acc.gravity, N.CRAB_FREQ)

  local info = {}
  if blast_peak > E.LOCK_LOSS_PPV then info.lock_loss = {reason = "blast", where = blast_where, ppv = blast_peak} end
  if launch_peak > E.LOCK_LOSS_PPV and launch_peak > blast_peak then
    info.lock_loss = {reason = "launch", where = launch_where, ppv = launch_peak}
  end
  info.peak = math.max(blast_peak, launch_peak)
  return env, info
end

-- into = into + sign * from, no less than nothing.
local function combine(into, from, sign)
  local function each(a, b) for k = 1, #a do a[k] = math.max(0, a[k] + sign * b[k]) end end
  each(into.d, from.d)
  each(into.gravity, from.gravity)
  for i, low in ipairs(into.low) do each(low, from.low[i]) end
  into.probe = math.max(0, into.probe + sign * from.probe)
end

--[[
What a detector hears, taken apart by kind of source (scripts/detector/breakdown.lua). Returns
  total            c.env for noise.lua, with everything in it
  without(label)   the same with one kind silent
  list             {label, share, count, loudest = {entity, x, y, distance, station}}, the largest
                   share of the ground noise in band first; station is an index into V.stations
It walks every source, so it is only for when a player looks.
]]
function E.breakdown(vunit, window)
  local s = storage.env
  local V = s.vertices[vunit]
  if not V then return nil end
  V.unit = vunit
  local nst = #V.stations
  local parts, details = {}, {}
  local function into(label)
    parts[label] = parts[label] or env_acc(nst)
    return parts[label]
  end
  local function note(label, station, distance, weight, what)
    local d = details[label]
    if not d then d = {seen = {}, count = 0, best = -1}; details[label] = d end
    if not d.seen[what.id] then d.seen[what.id] = true; d.count = d.count + 1 end
    if weight > d.best then
      d.best = weight
      d.loudest = {entity = what.entity, x = what.x, y = what.y, distance = distance, station = station}
    end
  end
  gather(V, into, window, note)
  -- Every machine, by its loudest station. A factory has thousands, so this makes no tables but
  -- one for each kind, and works out distances only for the loudest.
  local loud = {}   -- [spectrum's group] = {[bucket] = its power there at K_NOTE}
  local kinds = {}  -- [kind][name] = {label, count, best, rec, link}
  for _, rec in pairs(s.sources) do
    local links = rec.links[vunit]
    local key = rec.key
    if links and key and rec.act > 0 then
      local by_bucket = loud[key]
      if not by_bucket then
        local psd = group_spectrum(key).psd[E.K_NOTE]
        by_bucket = {}
        for b = 1, G.NB do by_bucket[b] = psd * G.T2[b][E.K_NOTE] end
        loud[key] = by_bucket
      end
      local by_name = kinds[rec.kind]
      if not by_name then by_name = {}; kinds[rec.kind] = by_name end
      local d = by_name[rec.name]
      if not d then d = {label = rec.kind .. "|" .. rec.name, count = 0, best = -1}; by_name[rec.name] = d end
      d.count = d.count + 1
      for k = 1, #links do
        local L = links[k]
        local w = rec.act * L.c2 * by_bucket[L.b]
        if w > d.best then d.best, d.rec, d.link = w, rec, L end
      end
    end
  end
  for _, by_name in pairs(kinds) do
    for _, d in pairs(by_name) do
      local rec, st = d.rec, d.link.st
      details[d.label] = {count = d.count, loudest = {
        entity = rec.e.valid and rec.e or nil, x = rec.x, y = rec.y, station = st,
        distance = station_distance(V.stations[st], rec.x, rec.y)}}
    end
  end

  local sum, power, list = env_acc(nst), 0, {}
  for label, acc in pairs(parts) do
    combine(sum, acc, 1)
    power = power + (acc.shares[label] or 0)
  end
  for label, acc in pairs(parts) do
    local d = details[label]
    list[#list + 1] = {label = label, share = power > 0 and (acc.shares[label] or 0) / power or 0,
                       count = d and d.count or 1, loudest = d and d.loudest}
  end
  table.sort(list, function(a, b)
    if a.share ~= b.share then return a.share > b.share end
    return a.label < b.label
  end)
  return {
    total = G.to_env(sum, sum.gravity, N.CRAB_FREQ),
    without = function(label)
      local rest = env_acc(nst)
      combine(rest, sum, 1)
      combine(rest, parts[label], -1)
      return G.to_env(rest, rest.gravity, N.CRAB_FREQ)
    end,
    list = list,
  }
end

------------------------------------------------------------------------------
-- For the seismic survey (scripts/survey.lua)
------------------------------------------------------------------------------

-- While a survey is on, machines are sampled even if no detector hears them.
function E.set_listening(on) storage.env.listening = on or nil end

-- How many times the sampling has been round every source.
function E.rounds() return storage.env.rounds or 0 end

-- The running machines within reach of x, y, summed over squares of `bin` tiles: an array of
-- {x, y, w, key}, with the power weight w and the key of a spectrum for E.survey_psd.
function E.survey_sources(surface_index, x, y, reach, bin)
  local out, squares = {}, {}
  for _, rec in pairs(storage.env.sources) do
    local key = rec.key
    if key and rec.act > 0 and rec.surface == surface_index
        and math.abs(rec.x - x) <= reach and math.abs(rec.y - y) <= reach then
      local of_key = squares[key]
      if not of_key then of_key = {}; squares[key] = of_key end
      local square = math.floor(rec.x / bin) * 1e6 + math.floor(rec.y / bin)
      local s = of_key[square]
      if not s then
        s = {x = 0, y = 0, w = 0, key = key}
        of_key[square] = s
        out[#out + 1] = s
      end
      -- x and y hold the weighted sums until the end.
      s.x, s.y, s.w = s.x + rec.act * rec.x, s.y + rec.act * rec.y, s.w + rec.act
    end
  end
  for _, s in ipairs(out) do s.x, s.y = s.x / s.w, s.y / s.w end
  return out
end

-- The spectrum of a key from E.survey_sources, or of a carriage's state.
function E.survey_psd(key, carriage)
  if carriage then return S.render(S.carriage(carriage)) end
  return group_spectrum(key).psd
end

-- Call f(key, state, x, y) for each moving carriage, its state rounded so that few differ.
function E.each_moving_carriage(surface, f)
  for _, train in pairs(game.train_manager.get_trains{surface = surface, is_moving = true}) do
    local max = math.max(train.max_forward_speed or 0, train.max_backward_speed or 0, 1e-6)
    for _, c in pairs(train.carriages) do
      local state = carriage_state(c, train.speed, max)
      state.v, state.mass = math.max(5, bucket(state.v, 5)), math.max(25, bucket(state.mass, 25))
      state.throttle = state.throttle and bucket(state.throttle, 0.25)
      local pos = c.position
      f(string.format("carriage|%g|%g|%g|%g|%s", state.v, state.mass, state.length, state.joint, tostring(state.throttle)),
        state, pos.x, pos.y)
    end
  end
end

-- Ground displacement (m/sqrt(Hz)) at one frequency at a detector's first station, in
-- any direction, from the machines that are running, and the group of the loudest. The
-- Weber bars use it (scripts/weber_bars.lua): they ring far above the band of trains and
-- blasts, so only machines count.
function E.band(vunit, f)
  local s = storage.env
  local V = s.vertices[vunit]
  if not V then return 0, nil end
  local k = 1
  for i, fi in ipairs(G.FREQS) do
    if math.abs(math.log(fi / f)) < math.abs(math.log(G.FREQS[k] / f)) then k = i end
  end
  local total, loud, loud_p = 0, nil, 0
  for key, row in pairs(V.wu[1]) do
    local psd = group_spectrum(key).psd[k]
    local p = 0
    for b, w in pairs(row) do p = p + w * psd * G.T2[b][k] end
    total = total + p
    if p > loud_p then loud, loud_p = key, p end
  end
  return math.sqrt(total), loud and s.groups[loud]
end

-- The loudest source of a group near a detector, for a [gps] tag in the panel.
function E.loudest(vunit, kind, name)
  local best, best_w
  for _, rec in pairs(storage.env.sources) do
    local links = rec.links[vunit]
    if links and rec.kind == kind and rec.name == name and rec.act > 0 and rec.e.valid then
      local w = 0
      for _, L in ipairs(links) do w = w + rec.act * L.c2 * G.transfer2(G.bucket_distance(L.b), 30) end
      if not best_w or w > best_w then best, best_w = rec.e, w end
    end
  end
  return best
end

function E.stats()
  local s = storage.env
  local n, active, groups = 0, 0, 0
  for _, rec in pairs(s.sources) do
    n = n + 1
    if rec.act > 0 then active = active + 1 end
  end
  for _ in pairs(s.groups) do groups = groups + 1 end
  return {sources = n, active = active, groups = groups, transients = #s.transients}
end

return E
