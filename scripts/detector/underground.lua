--[[
Detectors underground, and the KAGRA type (techtree.md, the KAGRA track; 3.2).

A detector's tunnel is the gw-tunnel floor under its stations and arms. A station on tunnel
hears less of the ground and the factory, and a detector that is underground from end to end
also hears less of the moving rock round it (Newtonian noise), as at Kamioka and for the
Einstein Telescope. Water seeps from the rock, so a detector with any tunnel needs a
powered drainage pump on its tunnel for every DRAINAGE_TILES tiles of it, or it floods.

A kilometre detector is KAGRA-type once K.6 is researched and each of its test-mass stations
stands on tunnel holding a cryostat and a Type-A tower. Its force's KAGRA research
(class_detector.kagra) then applies to it, and the track's gates hold it: iKAGRA (K.11) to lock
at all, bKAGRA (K.12) to lock with cold test masses, and no damaged tower after an earthquake
(K.15).

The stations stand above ground, on the rock over the tunnel. A beam tube on tunnel is
buried, drawn as terrain (scripts/detector/tunnel_tubes.lua).
]]

local S = require("scripts.detector.state")

local U = {}

U.TUNNEL = "gw-tunnel"
U.DRAINAGE_PUMP = "gw-drainage-pump"
U.TYPE_A_TOWER = "gw-type-a-tower"
U.DAMAGED_TOWER = "gw-type-a-tower-damaged"
U.CRYOSTAT = "gw-cryostat"
U.LCGT_TECH = "gw-lcgt"
U.IKAGRA_TECH = "gw-ikagra"
U.BKAGRA_TECH = "gw-bkagra"
U.UNDERGROUND_ARMS_TECHS = {"gw-underground-arms", "gw-underground-siting"}
U.KILOMETRE_TUBE_TECH = "gw-kilometre-beam-tube"
U.TAMA_TECH = "gw-tama300"

-- Kamioka's ground moves about a hundred times less than a surface site's at 1 Hz in
-- power (Akutsu et al. 2019a), so a tenth in amplitude; rock all round cuts Newtonian
-- noise by about three (Harms 2019 for the Einstein Telescope). Game choices, both.
U.GROUND_FACTOR = 0.1
U.NN_FACTOR = 0.3
-- Tiles of tunnel one drainage pump keeps dry.
U.DRAINAGE_TILES = 100
-- How far from a station's edge, or an arm's side, a drainage pump may stand.
U.DRAINAGE_REACH = 3
-- TAMA300's 300 m arms are 15 tiles: longer ones need the kilometre beam tube (2.1).
U.TAMA_ARM = 15

local function researched(force, name)
  local t = force.technologies[name]
  return t and t.researched
end

function U.any_researched(force, names)
  for _, name in ipairs(names) do
    if researched(force, name) then return true end
  end
  return false
end

local function box(entity, margin)
  local p, h = entity.position, entity.tile_width / 2 + margin
  return {{p.x - h, p.y - h}, {p.x + h, p.y + h}}
end

-- Whether every tile under an entity is tunnel, and how many tiles of tunnel it covers.
local function tunnel_under(entity)
  local area = box(entity, 0)
  local n = entity.surface.count_tiles_filtered{area = area, name = U.TUNNEL}
  return n >= entity.tile_width * entity.tile_height, n
end

-- The strip of tiles an arm covers, from the vertex's edge to the end station's.
local function arm_area(vertex, class, arm)
  local d = S.DIRS[arm.dir]
  local p, r = vertex.position, class.reach - 0.5
  local x1, y1 = p.x + d.x * r, p.y + d.y * r
  local x2, y2 = p.x + d.x * (r + arm.tubes), p.y + d.y * (r + arm.tubes)
  return {{math.min(x1, x2) - (d.x == 0 and 0.5 or 0), math.min(y1, y2) - (d.y == 0 and 0.5 or 0)},
          {math.max(x1, x2) + (d.x == 0 and 0.5 or 0), math.max(y1, y2) + (d.y == 0 and 0.5 or 0)}}
end

local function grow(area, margin)
  return {{area[1][1] - margin, area[1][2] - margin}, {area[2][1] + margin, area[2][2] + margin}}
end

--[[
The detector's site. Returns
  tiles         tiles of tunnel under its stations and arms
  stations      whether every station stands on tunnel
  all           whether its arms are dug too, from end to end
  pumps, need   powered drainage pumps on its tunnel, and how many it needs
  kagra         whether it is KAGRA-type
  towers_hurt   a station of a KAGRA-type detector that holds a damaged Type-A tower
  hurt_names    what every such station is called
]]
function U.survey(vertex, class, arms)
  local site = {tiles = 0, stations = true, all = true, pumps = 0, need = 0, kagra = false}
  local stations = {vertex}
  for _, arm in ipairs(arms) do stations[#stations + 1] = arm.end_station end
  local areas = {}
  for _, st in ipairs(stations) do
    local under, n = tunnel_under(st)
    site.tiles = site.tiles + n
    site.stations = site.stations and under
    areas[#areas + 1] = grow(box(st, 0), U.DRAINAGE_REACH)
  end
  for _, arm in ipairs(arms) do
    local area = arm_area(vertex, class, arm)
    local n = vertex.surface.count_tiles_filtered{area = area, name = U.TUNNEL}
    site.tiles = site.tiles + n
    if n < arm.tubes then site.all = false end
    areas[#areas + 1] = grow(area, U.DRAINAGE_REACH)
  end
  site.all = site.all and site.stations and #arms > 0
  if site.tiles == 0 then site.stations = false return site end

  -- Drainage: powered pumps standing on tunnel, near a station or an arm.
  local seen = {}
  for _, area in ipairs(areas) do
    for _, pump in pairs(vertex.surface.find_entities_filtered{name = U.DRAINAGE_PUMP, area = area, force = vertex.force}) do
      if not seen[pump.unit_number] then
        seen[pump.unit_number] = true
        if S.power_fraction(pump) > 0.5 and tunnel_under(pump) then site.pumps = site.pumps + 1 end
      end
    end
  end
  site.need = math.ceil(site.tiles / U.DRAINAGE_TILES)

  -- The KAGRA type: underground stations, each holding a cryostat and a Type-A tower. A
  -- damaged tower still counts, and stops the lock until it is repaired.
  if class.key == "km" and site.stations and researched(vertex.force, U.LCGT_TECH) then
    site.kagra = true
    for _, st in ipairs(stations) do
      local towers = S.count_item(st, U.TYPE_A_TOWER) + S.count_item(st, U.DAMAGED_TOWER)
      if towers == 0 or S.count_item(st, U.CRYOSTAT) == 0 then
        site.kagra = false
        break
      end
      if S.count_item(st, U.DAMAGED_TOWER) > 0 then
        site.towers_hurt = st
        site.hurt_names = site.hurt_names or {}
        table.insert(site.hurt_names, S.chamber_name(vertex, arms, st))
      end
    end
  end
  return site
end

-- What the site does to the detector, once its parameters are known: the quieter rock, the
-- drainage, the length of a TAMA300's arms, and the gates of the KAGRA track.
function U.apply(p, ev, site, ctx)
  local force, problems = ctx.vertex.force, ev.problems
  ev.site = site
  if site.stations then p.ground = p.ground * U.GROUND_FACTOR end
  if site.all then p.nn = p.nn * U.NN_FACTOR end
  if site.tiles > 0 and site.pumps < site.need then
    table.insert(problems, {"gw.problem-drainage", site.pumps, site.need, site.tiles})
  end
  -- A force that has the kilometre parts from TAMA300 (K.1) alone builds short arms.
  if ctx.class.key == "km" and researched(force, U.TAMA_TECH) and not researched(force, U.KILOMETRE_TUBE_TECH) then
    for _, arm in ipairs(ctx.arms) do
      if arm.tubes > U.TAMA_ARM then
        table.insert(problems, {"gw.problem-tama-arm", U.TAMA_ARM})
        break
      end
    end
  end
  if site.kagra then
    if not researched(force, U.IKAGRA_TECH) then table.insert(problems, {"gw.problem-ikagra"}) end
    if site.towers_hurt then table.insert(problems, {"gw.problem-tower-damaged", S.gps(site.towers_hurt),
      S.name_list(site.hurt_names)}) end
  end
end

-- Whether a beam tube may stand on tunnel: once underground arms (K.7) or underground
-- siting (3.2) is researched. scripts/tube_rules.lua refuses one before.
function U.tube_allowed(entity)
  local tile = entity.surface.get_tile(entity.position.x, entity.position.y)
  if not (tile and tile.valid and tile.name == U.TUNNEL) then return true end
  return U.any_researched(entity.force, U.UNDERGROUND_ARMS_TECHS)
end

------------------------------------------------------------------------------
-- Earthquakes (K.15)
------------------------------------------------------------------------------

-- On 1 January 2024 the Noto earthquake left KAGRA's vibration isolation systems "severely
-- affected" and delayed its return to observing (ICRR news, 15 January 2024,
-- gwcenter.icrr.u-tokyo.ac.jp/en/archives/1942). In the game an
-- earthquake strikes a force with KAGRA-type detectors about once in EARTHQUAKE_HOURS hours
-- of play. It knocks them out of lock and damages their Type-A towers: each tower in a
-- struck station becomes a damaged one, which the player takes out, repairs by hand
-- (prototypes/recipes.lua) and puts back. With earthquake recovery (K.15) the towers of the
-- end stations ride it out, so that only the vertex's need repair, and the detector relocks
-- in half the time.
U.EARTHQUAKE_TECH = "gw-earthquake-recovery"
U.EARTHQUAKE_HOURS = 3
U.EARTHQUAKE_RELOCK_S = 120

-- The KAGRA-type detectors of each force.
local function kagra_by_force()
  local by_force = {}
  for _, v in pairs(storage.vertices or {}) do
    if v.entity.valid and v.last and v.last.site and v.last.site.kagra then
      local index = v.entity.force.index
      by_force[index] = by_force[index] or {}
      table.insert(by_force[index], v)
    end
  end
  return by_force
end

-- Strike a force's KAGRA-type detectors. Returns how many it struck.
function U.earthquake(force)
  local list = kagra_by_force()[force.index] or {}
  local recovery = researched(force, U.EARTHQUAKE_TECH)
  for _, v in ipairs(list) do
    if v.locked then S.record_lock_loss(v, v.last, {{"gw.earthquake", S.gps(v.entity)}}) end
    v.locked = false
    v.relock_until = game.tick + math.floor(U.EARTHQUAKE_RELOCK_S * (recovery and 0.5 or 1) * 60)
    local stations = {v.entity}
    if not recovery then
      for _, arm in ipairs(v.last.arms or {}) do stations[#stations + 1] = arm.end_station end
    end
    for _, st in ipairs(stations) do
      if st.valid then
        local inv = st.get_inventory(defines.inventory.chest)
        local n = inv and inv.remove{name = U.TYPE_A_TOWER, count = 1000} or 0
        if n > 0 then inv.insert{name = U.DAMAGED_TOWER, count = n} end
      end
    end
    force.print({"gw.earthquake", S.gps(v.entity)})
  end
  if #list > 0 then
    storage.earthquakes = (storage.earthquakes or 0) + 1
  end
  return #list
end

-- Roll for an earthquake, once an update. Tests turn these off (scripts/remote.lua), so that none
-- strikes but those they ask for.
function U.maybe_earthquake(dt)
  if storage.no_random_earthquakes then return end
  local chance = dt / (U.EARTHQUAKE_HOURS * 3600)
  for index in pairs(kagra_by_force()) do
    if math.random() < chance then U.earthquake(game.forces[index]) end
  end
end

return U
