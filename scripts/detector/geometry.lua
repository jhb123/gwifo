--[[
Finding a detector's arms: walking out from the vertex chamber over beam tubes and pump
chambers to an end station.
]]

local Vac = require("scripts.vacuum")
local S = require("scripts.detector.state")

local G = {}

G.GATE_VALVE = "gw-gate-valve"

function G.tile_area(p, r)
  r = r or 0.3
  return {{p.x - r, p.y - r}, {p.x + r, p.y + r}}
end

-- The pump chamber at a tile, if any.
function G.pump_at(surface, p)
  for _, e in pairs(surface.find_entities_filtered{position = p, type = "electric-energy-interface", limit = 2}) do
    if Vac.PUMPS[e.name] and not Vac.PUMPS[e.name].bench then return e end
  end
end

-- Walk outward from the vertex along one direction over beam tubes and pump chambers,
-- and look for an end station centred on the axis just past the last tile. A pump
-- chamber counts if the beam runs through it: turned along the arm and centred on
-- it, entered at its near face. Returns the arm with its tiles, or nil.
function G.scan_arm(vertex, class, d)
  local REACH = class.reach
  local surface = vertex.surface
  local p = {x = vertex.position.x + REACH * d.x, y = vertex.position.y + REACH * d.y}
  local tiles = {}
  local blocked
  while #tiles < class.max_arm do
    local tube = surface.find_entities_filtered{position = p, name = class.tubes, limit = 1}[1]
    local valve = not tube and surface.find_entity(G.GATE_VALVE, p)
    if tube then
      tiles[#tiles + 1] = {kind = "tube", unit = tube.unit_number}
      p = {x = p.x + d.x, y = p.y + d.y}
    elseif valve then
      -- A gate valve (2.10) sits in line like a tube, and can close the arm off.
      tiles[#tiles + 1] = {kind = "valve", unit = valve.unit_number}
      p = {x = p.x + d.x, y = p.y + d.y}
    else
      local pump = G.pump_at(surface, p)
      if not pump then break end
      local dir = pump.direction
      local along_y = dir == defines.direction.north or dir == defines.direction.south
      local centre = {x = p.x + d.x / 2, y = p.y + d.y / 2}
      local aligned = (along_y == (d.y ~= 0)) and math.abs(pump.position.x - centre.x) < 0.1
        and math.abs(pump.position.y - centre.y) < 0.1
      if not aligned then
        blocked = pump
        break
      end
      for _ = 1, 2 do
        tiles[#tiles + 1] = {kind = "pump", unit = pump.unit_number, pump = pump.unit_number, entity = pump}
      end
      p = {x = p.x + 2 * d.x, y = p.y + 2 * d.y}
    end
  end
  if #tiles == 0 then return blocked and {tubes = 0, tiles = tiles, blocked = blocked} or nil end

  local n = #tiles
  local arm = {tubes = n, tiles = tiles, blocked = blocked}
  -- p is one past the last tile; the end station's centre is REACH past the last tile.
  local centre = {x = p.x + (REACH - 1) * d.x, y = p.y + (REACH - 1) * d.y}
  for _, es in pairs(surface.find_entities_filtered{name = class.end_stations, area = G.tile_area(centre)}) do
    if math.abs(es.position.x - centre.x) < 0.1 and math.abs(es.position.y - centre.y) < 0.1 then
      arm.end_station = es
    end
  end
  arm.length = n + 2 * REACH - 1  -- centre of vertex to centre of end station, in tiles
  if not arm.end_station then arm.break_k = n + 1 end  -- the first tile that is missing
  return arm
end

-- An arm that ends in no station but has a gate valve: closed, the valve seals the arm
-- from the vertex out to it, and that part holds its vacuum. Returns that part, or nil.
function G.valved_part(arm)
  if arm.end_station then return nil end
  local last
  for k, t in ipairs(arm.tiles) do if t.kind == "valve" then last = k end end
  if not last then return nil end
  local part = {dir = arm.dir, tubes = last, valved = true, break_k = arm.break_k, tiles = {}}
  for k = 1, last do part.tiles[k] = arm.tiles[k] end
  return part
end

-- Position of the k-th tile of arm `dir` from the vertex.
function G.arm_tile_position(vertex, class, dir, k)
  local d = S.DIRS[dir]
  local r = class.reach + k - 1
  return {x = vertex.position.x + r * d.x, y = vertex.position.y + r * d.y}
end

return G
