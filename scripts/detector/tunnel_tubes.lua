--[[
Buried beam tubes. KAGRA's arms run inside the mountain, so a beam tube on tunnel
(gw-tunnel, scripts/detector/underground.lua) is buried: it becomes gw-tunnel-tube
(prototypes/entities.lua), which is drawn as terrain at ground level, a strip of packed rock
over the tube, and can be walked over. It is still a tube of the arm (shared/detectors.lua,
`underground_tube`), and mining it gives back the beam tube.

  - A beam tube built on tunnel is buried as it is built.
  - Tunnel laid under a beam tube buries it; tunnel taken up unburies it.
  - A buried tube shows a strip along its arm: east-west, north-south, or a patch alone
    (its graphics variation, set from its neighbours).
  - A pump chamber wholly on tunnel is buried too: it becomes its twin (scripts/vacuum.lua,
    V.BURIED), which pumps the same, keeps its vacuum state, and shows only an access hatch.
  - A buried pump, and a buried part such as the drainage pump, has no picture of its own:
    T.decorate draws its sprite on the ground, under the player, who walks over it.

The swap neither raises events nor vents the arm: a tube built just now holds no vacuum,
and one under new tunnel keeps its arm's.
]]

local Detectors = require("shared.detectors")
local Vac = require("scripts.vacuum")

local T = {}

T.TUNNEL = "gw-tunnel"
local KM = Detectors.classes.km
T.TUBE = KM.tube
T.BURIED = KM.underground_tube

-- The graphics variations of gw-tunnel-tube, in the order of its pictures.
T.EAST_WEST, T.NORTH_SOUTH, T.ALONE = 1, 2, 3

local function on_tunnel(surface, p)
  local tile = surface.get_tile(p.x, p.y)
  return tile and tile.valid and tile.name == T.TUNNEL
end

-- Whether a name is one an arm's strip runs to: a tube, a chamber, or a pump chamber.
local function arm_part(name)
  return Detectors.by_tube[name] or Detectors.is_station(name) or name:find("^gw%-pump%-")
end

-- Whether an arm's strip runs to p: something there that is part of an arm, other than
-- `gone`, which is being removed.
local function joins(surface, p, force, gone)
  for _, e in pairs(surface.find_entities_filtered{position = p, force = force}) do
    if e ~= gone and arm_part(e.name) then return true end
  end
  return false
end

-- Turn a buried tube's strip along its arm.
function T.refresh(entity, gone)
  if not (entity and entity.valid and entity.name == T.BURIED) then return end
  local s, p, f = entity.surface, entity.position, entity.force
  local ew = joins(s, {x = p.x + 1, y = p.y}, f, gone) or joins(s, {x = p.x - 1, y = p.y}, f, gone)
  local ns = joins(s, {x = p.x, y = p.y + 1}, f, gone) or joins(s, {x = p.x, y = p.y - 1}, f, gone)
  local v = (ew and T.EAST_WEST) or (ns and T.NORTH_SOUTH) or T.ALONE
  if entity.graphics_variation ~= v then entity.graphics_variation = v end
end

local function refresh_around(surface, p, gone)
  for _, d in ipairs({{0, 0}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
    local q = {x = p.x + d[1], y = p.y + d[2]}
    for _, e in pairs(surface.find_entities_filtered{position = q, name = T.BURIED}) do
      if e ~= gone then T.refresh(e, gone) end
    end
  end
end

-- Refresh the strips round everything an entity's box touches.
local function refresh_box(entity, gone)
  local b = entity.bounding_box
  for x = math.floor(b.left_top.x) - 1, math.ceil(b.right_bottom.x) do
    for y = math.floor(b.left_top.y) - 1, math.ceil(b.right_bottom.y) do
      refresh_around(entity.surface, {x = x + 0.5, y = y + 0.5}, gone)
    end
  end
end

-- Put `name` in place of `entity`, keeping its place, force and quality. Returns the new one.
-- What is buried on tunnel, and what each buried thing is above ground: the beam tube, and each
-- pump chamber (scripts/vacuum.lua, V.BURIED).
local BURY, UNBURY = {[T.TUBE] = T.BURIED}, {[T.BURIED] = T.TUBE}
for name, buried in pairs(Vac.BURIED) do BURY[name], UNBURY[buried] = buried, name end
local NAMES = {}
for name in pairs(BURY) do NAMES[#NAMES + 1] = name end
for name in pairs(UNBURY) do NAMES[#NAMES + 1] = name end

-- Whether every tile under an entity is tunnel.
local function all_tunnel(entity)
  local b = entity.bounding_box
  for x = math.floor(b.left_top.x), math.ceil(b.right_bottom.x) - 1 do
    for y = math.floor(b.left_top.y), math.ceil(b.right_bottom.y) - 1 do
      if not on_tunnel(entity.surface, {x = x + 0.5, y = y + 0.5}) then return false end
    end
  end
  return true
end

------------------------------------------------------------------------------
-- Ground art: what a buried pump chamber or a buried part, such as the drainage pump, shows on
-- the ground. It has no picture of its own, and the script draws its sprite under the player.
------------------------------------------------------------------------------

local function ground_sprite(entity)
  local surface_name = Vac.SURFACE[entity.name]
  if surface_name then
    local d = entity.direction
    local way = (d == defines.direction.east or d == defines.direction.west) and "east-west" or "north-south"
    return "gw-buried-pump-" .. surface_name:match("^gw%-pump%-(.+)$") .. "-" .. way
  end
  local name = "gw-ground-" .. entity.name
  if helpers.is_valid_sprite_path(name) then return name end
end

-- Draw an entity's ground art, if it has any and has none yet.
function T.decorate(entity)
  if not (entity and entity.valid and entity.unit_number) then return end
  local sprite = ground_sprite(entity)
  if not sprite then return end
  storage.ground_art = storage.ground_art or {}
  local old = storage.ground_art[entity.unit_number]
  if old and old.valid then return end
  storage.ground_art[entity.unit_number] = rendering.draw_sprite{sprite = sprite, target = entity,
    surface = entity.surface, render_layer = "lower-object"}
end

-- Draw the ground art of everything that has some, as a save made before it needs.
function T.scan_all()
  local names = {}
  for buried in pairs(Vac.SURFACE) do names[#names + 1] = buried end
  for name in pairs(prototypes.entity) do
    if helpers.is_valid_sprite_path("gw-ground-" .. name) then names[#names + 1] = name end
  end
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = names}) do T.decorate(e) end
  end
end

-- Called with the unit number of what was swapped out and the entity swapped in, so that the
-- runtime can move what it keeps for one to the other (control.lua).
T.on_swap = nil

-- Put `name` in place of `entity`, keeping its place, direction, force and quality, and a pump's
-- vacuum state. Returns the new one.
local function swap(entity, name)
  local s, p, f, q, d = entity.surface, entity.position, entity.force, entity.quality, entity.direction
  local unit = entity.unit_number
  entity.destroy()
  local e = s.create_entity{name = name, position = p, direction = d, force = f, quality = q,
                            create_build_effect_smoke = false}
  if e and storage.pumps and storage.pumps[unit] then
    local ps = storage.pumps[unit]
    storage.pumps[unit] = nil
    ps.name = name
    storage.pumps[e.unit_number] = ps
  end
  if e then
    T.decorate(e)
    if T.on_swap then T.on_swap(unit, e) end
  end
  refresh_around(s, p)
  return e
end

-- Something was built: bury a tube or pump chamber on tunnel, or unbury a buried one built off
-- tunnel (from a blueprint), and carry the strips of buried tubes on beside it. Returns the
-- entity that stands there now.
function T.on_built(entity)
  if not (entity and entity.valid) then return entity end
  local name = entity.name
  if BURY[name] and all_tunnel(entity) then
    return swap(entity, BURY[name])
  elseif UNBURY[name] and not all_tunnel(entity) then
    return swap(entity, UNBURY[name])
  end
  T.decorate(entity)
  if name == T.BURIED then
    refresh_around(entity.surface, entity.position)
  elseif arm_part(name) then
    refresh_box(entity)
  end
  return entity
end

-- Part of an arm is being removed: the strips beside it may end here now.
function T.on_removed(entity)
  if entity and entity.valid and arm_part(entity.name) then refresh_box(entity, entity) end
end

-- Tiles changed under tubes and pumps: bury those now wholly on tunnel, unbury the others.
function T.on_tiles(surface, tiles)
  for _, t in pairs(tiles) do
    local area = {{t.position.x + 0.1, t.position.y + 0.1}, {t.position.x + 0.9, t.position.y + 0.9}}
    for _, e in pairs(surface.find_entities_filtered{area = area, name = NAMES}) do
      if e.valid then
        if BURY[e.name] and all_tunnel(e) then swap(e, BURY[e.name])
        elseif UNBURY[e.name] and not all_tunnel(e) then swap(e, UNBURY[e.name]) end
      end
    end
  end
end

return T
