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

The swap neither raises events nor vents the arm: a tube built just now holds no vacuum,
and one under new tunnel keeps its arm's.
]]

local Detectors = require("shared.detectors")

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
local function swap(entity, name)
  local s, p, f, q = entity.surface, entity.position, entity.force, entity.quality
  entity.destroy()
  local e = s.create_entity{name = name, position = p, force = f, quality = q, create_build_effect_smoke = false}
  refresh_around(s, p)
  return e
end

-- A tube was built: bury it on tunnel, or unbury a buried one built off tunnel (from a
-- blueprint). Returns the entity that stands there now.
function T.on_built(entity)
  if not (entity and entity.valid) then return entity end
  if entity.name == T.TUBE and on_tunnel(entity.surface, entity.position) then
    return swap(entity, T.BURIED)
  elseif entity.name == T.BURIED then
    if not on_tunnel(entity.surface, entity.position) then return swap(entity, T.TUBE) end
    refresh_around(entity.surface, entity.position)
  elseif arm_part(entity.name) then
    -- A chamber or tube beside a buried tube carries its strip on.
    refresh_box(entity)
  end
  return entity
end

-- Part of an arm is being removed: the strips beside it may end here now.
function T.on_removed(entity)
  if entity and entity.valid and arm_part(entity.name) then refresh_box(entity, entity) end
end

-- Tiles changed under tubes: bury the tubes now on tunnel, unbury those taken off it.
function T.on_tiles(surface, tiles)
  for _, t in pairs(tiles) do
    local p = {x = t.position.x + 0.5, y = t.position.y + 0.5}
    local tunnel = on_tunnel(surface, p)
    for _, e in pairs(surface.find_entities_filtered{position = p, name = {T.TUBE, T.BURIED}}) do
      if tunnel and e.name == T.TUBE then swap(e, T.BURIED)
      elseif not tunnel and e.name == T.BURIED then swap(e, T.TUBE) end
    end
  end
end

return T
