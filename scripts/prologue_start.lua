--[[
The starter factory of the prologue scenario (scenarios/prologue/): a small working base
that makes automation science from ore.

  - West, on the shore of a lake: an offshore pump, a boiler fed with coal from a chest, and
    two steam engines in a line.
  - North-east, on patches of iron and copper ore: electric drills that drop into stone
    furnaces, with inserters that put the plates on belts.
  - In the middle: the iron belt comes south, and the copper belt joins it on its other lane.
    One assembler makes gears from the iron, and the one below it makes science packs from
    the gears and the copper.
  - East: a belt carries the packs past four labs.

It is enough to research era 0 by hand, and noisy enough that a Weber bar
(scripts/weber_bars.lua) has to be built away from it, on the open ground to the south.

Everything has a fixed place, given in tiles from the origin (a tile's top-left corner).
Only directions are searched for: each pump, boiler, engine and inserter is tried each way
round and kept the way it connects, so the layout never depends on how a prototype orients
its pipes or its hand.
]]

local P = {}

P.AREA = {left = -36, top = -24, right = 38, bottom = 9}
-- The lake's centre and radii, in tiles; its shore is wobbled so that it looks dug by nature.
P.LAKE = {x = -24, y = -5, rx = 7, ry = 5.5}
-- Ore patches: centre, radii, and ore per tile at the centre.
P.IRON = {x = 19.5, y = -16, rx = 7, ry = 3.6, amount = 6000}
P.COPPER = {x = 6, y = -16, rx = 4.6, ry = 3.4, amount = 6000}

local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west
local DIRS = {N, E, S, W}
local WATER = {water = true, deepwater = true, ["water-green"] = true, ["deepwater-green"] = true,
               ["water-shallow"] = true, ["water-mud"] = true}

-- A repeatable wobble in [-1, 1] for a tile, so that the same factory is built every time.
local function wobble(x, y, seed)
  local h = math.sin(x * 12.9898 + y * 78.233 + seed * 37.719) * 43758.5453
  return (h - math.floor(h)) * 2 - 1
end

-- How far a tile lies inside an ellipse, wobbled at its edge: below 1 is inside.
local function inside(e, x, y, seed)
  local dx, dy = (x + 0.5 - e.x) / e.rx, (y + 0.5 - e.y) / e.ry
  return math.sqrt(dx * dx + dy * dy) + 0.12 * wobble(math.floor(x / 2), math.floor(y / 2), seed)
end

local function contains(box, pos)
  return pos.x > box.left_top.x and pos.x < box.right_bottom.x and pos.y > box.left_top.y and pos.y < box.right_bottom.y
end

-- Builder state for one call: the surface, the force, the origin, and what it made.
local function builder(surface, force, origin)
  local b = {surface = surface, force = force, ox = origin.x, oy = origin.y, made = {}, failed = {}}

  function b.at(dx, dy) return {x = b.ox + dx, y = b.oy + dy} end

  function b.try(name, pos, dir, extra)
    local spec = {name = name, position = pos, direction = dir, force = force}
    if not surface.can_place_entity(spec) then return nil end
    for k, v in pairs(extra or {}) do spec[k] = v end
    spec.raise_built = true
    local e = surface.create_entity(spec)
    if e then b.made[#b.made + 1] = e end
    return e
  end

  -- `name` centred at (dx, dy) from the origin.
  function b.make(name, dx, dy, extra)
    local e = b.try(name, b.at(dx, dy), (extra and extra.direction) or N, extra)
    if not e then b.failed[#b.failed + 1] = name .. string.format(" at %g, %g", dx, dy) end
    return e
  end

  function b.undo(e)
    for i = #b.made, 1, -1 do
      if b.made[i] == e then table.remove(b.made, i) break end
    end
    e.destroy()
  end

  return b
end

-- Clear the site, dig the lake, fill in any other water, and lay the ore.
local function clear(b)
  local s, a = b.surface, P.AREA
  local area = {{b.ox + a.left, b.oy + a.top}, {b.ox + a.right, b.oy + a.bottom}}
  for _, e in pairs(s.find_entities_filtered{area = area}) do
    if e.valid and e.type ~= "character" then e.destroy() end
  end
  local tiles = {}
  for x = a.left, a.right - 1 do
    for y = a.top, a.bottom - 1 do
      local p = b.at(x, y)
      local d = inside(P.LAKE, x, y, 1)
      if d < 0.55 then
        tiles[#tiles + 1] = {name = "deepwater", position = p}
      elseif d < 1 then
        tiles[#tiles + 1] = {name = "water", position = p}
      elseif WATER[s.get_tile(p.x, p.y).name] then
        tiles[#tiles + 1] = {name = "grass-1", position = p}
      end
    end
  end
  s.set_tiles(tiles)
  for i, patch in ipairs({{P.IRON, "iron-ore"}, {P.COPPER, "copper-ore"}}) do
    local e, name = patch[1], patch[2]
    for x = math.floor(e.x - e.rx - 1), math.ceil(e.x + e.rx + 1) do
      for y = math.floor(e.y - e.ry - 1), math.ceil(e.y + e.ry + 1) do
        local d = inside(e, x, y, 10 + i)
        if d < 1 then
          s.create_entity{name = name, position = b.at(x + 0.5, y + 0.5), amount = math.floor(e.amount * (1.3 - d))}
        end
      end
    end
  end
end

-- Whether `a` connects to `b` through one of its fluid boxes, and, given `fluid`, one
-- whose filter is that fluid. Boxes connect whatever their filters, so a pump can join
-- a boiler's steam outlet unless the filter is checked.
local function connected(a, b, fluid)
  for index, list in pairs(a.fluidbox_neighbours or {}) do
    for _, e in pairs(list) do
      if e == b then
        local filter = a.get_fluid_filter(index)
        if not fluid or (filter and filter.name == fluid) then return true end
      end
    end
  end
  return false
end

-- Place `name` near `prev` so that ok(new) holds, trying the positions nearest `prefer`
-- first, each in every direction, so that the plant comes out compact and in line.
local function attach(b, prev, name, ok, prefer)
  local c = prev.position
  prefer = prefer or c
  local spots = {}
  for dx = -6, 6 do
    for dy = -6, 6 do
      for _, shift in ipairs({{0, 0}, {0.5, 0}, {0, 0.5}, {0.5, 0.5}}) do
        local p = {x = math.floor(c.x) + dx + 0.5 + shift[1], y = math.floor(c.y) + dy + 0.5 + shift[2]}
        spots[#spots + 1] = {p = p, d = (p.x - prefer.x) ^ 2 + (p.y - prefer.y) ^ 2}
      end
    end
  end
  table.sort(spots, function(u, v) return u.d < v.d end)
  for _, spot in ipairs(spots) do
    for _, dir in ipairs(DIRS) do
      local e = b.try(name, spot.p, dir)
      if e then
        if ok(e) then return e end
        b.undo(e)
      end
    end
  end
  return nil
end

-- Offshore pump on the lake's east shore, the boiler east of it, and two steam engines in
-- a line from the boiler's steam outlet.
local function power_plant(b)
  local L = P.LAKE
  local shore = math.floor(L.x + L.rx) - 2
  for _, dy in ipairs({0, 1, -1, 2, -2, 3, -3}) do
    local y = math.floor(L.y) + dy
    for x = shore, shore + 4 do
      -- The pump faces its water, which is west of it on this shore.
      local pump
      for _, dir in ipairs({W, N, S, E}) do
        pump = pump or b.try("offshore-pump", b.at(x + 0.5, y + 0.5), dir)
        if pump then
          local src = pump.get_fluid_source_tile()
          if not (src and WATER[b.surface.get_tile(src.x, src.y).name]) then
            b.undo(pump)
            pump = nil
          end
        end
      end
      if pump then
        local p = pump.position
        local boiler = attach(b, pump, "boiler", function(e) return connected(e, pump, "water") end,
                              {x = p.x + 2, y = p.y})
        local engine1 = boiler and attach(b, boiler, "steam-engine",
                                          function(e) return connected(boiler, e, "steam") end)
        local engine2
        if engine1 then
          -- Carry the line on, away from the boiler.
          local q, r = boiler.position, engine1.position
          local ahead = {x = r.x + (r.x - q.x) * 2.2, y = r.y + (r.y - q.y) * 2.2}
          engine2 = attach(b, engine1, "steam-engine", function(e) return connected(engine1, e) end, ahead)
        end
        if engine2 then return pump, boiler, {engine1, engine2} end
        for _, e in ipairs({engine2, engine1, boiler, pump}) do
          if e and e.valid then b.undo(e) end
        end
      end
    end
  end
  return nil
end

-- A chest that a burner inserter empties into the boiler, so the plant runs for an hour.
-- It goes on the boiler's side away from the lake.
local function coal_feed(b, boiler, coal)
  local box = boiler.bounding_box
  local spots = {}
  for x = math.floor(box.left_top.x) - 1, math.ceil(box.right_bottom.x) do
    for y = math.floor(box.left_top.y) - 1, math.ceil(box.right_bottom.y) do
      spots[#spots + 1] = {x = x + 0.5, y = y + 0.5}
    end
  end
  table.sort(spots, function(u, v) return u.x > v.x end)
  for _, pos in ipairs(spots) do
    for _, dir in ipairs(DIRS) do
      local ins = b.try("burner-inserter", pos, dir)
      if ins then
        if contains(boiler.bounding_box, ins.drop_position) then
          local chest = b.try("wooden-chest", ins.pickup_position, N)
          if chest then
            chest.insert{name = "coal", count = coal}
            ins.insert{name = "coal", count = 5}
            return chest
          end
        end
        b.undo(ins)
      end
    end
  end
  b.failed[#b.failed + 1] = "coal feed"
  return nil
end

-- A belt along a path of tiles (x, y), each pointing at the next; the last one points
-- the way the path was going, or `last`.
local function belt(b, path, last)
  local out = {}
  for i, t in ipairs(path) do
    local nx = path[i + 1]
    local dir = last
    if nx then
      dir = (nx[1] > t[1] and E) or (nx[1] < t[1] and W) or (nx[2] > t[2] and S) or N
    elseif i > 1 then
      local pv = path[i - 1]
      dir = last or (t[1] > pv[1] and E) or (t[1] < pv[1] and W) or (t[2] > pv[2] and S) or N
    end
    out[#out + 1] = b.make("transport-belt", t[1] + 0.5, t[2] + 0.5, {direction = dir})
  end
  return out
end

-- The tiles of a path through corners (x, y), one after another in straight lines.
local function route(...)
  local corners, path = {...}, {}
  for i = 1, #corners - 1 do
    local a, c = corners[i], corners[i + 1]
    local sx = c[1] > a[1] and 1 or (c[1] < a[1] and -1 or 0)
    local sy = c[2] > a[2] and 1 or (c[2] < a[2] and -1 or 0)
    local x, y = a[1], a[2]
    if i == 1 then path[#path + 1] = {x, y} end
    while x ~= c[1] or y ~= c[2] do
      x, y = x + sx, y + sy
      path[#path + 1] = {x, y}
    end
  end
  return path
end

-- An inserter on tile (x, y), turned so that it takes from `from` and gives to `to`.
local function inserter(b, x, y, from, to, name)
  name = name or "inserter"
  if from and to then
    for _, dir in ipairs(DIRS) do
      local ins = b.try(name, b.at(x + 0.5, y + 0.5), dir)
      if ins then
        if contains(from.bounding_box, ins.pickup_position) and contains(to.bounding_box, ins.drop_position) then
          return ins
        end
        b.undo(ins)
      end
    end
  end
  b.failed[#b.failed + 1] = string.format("%s at %d, %d from %s to %s", name, x, y,
    from and from.name or "nothing", to and to.name or "nothing")
  return nil
end

-- The belt entity on tile (x, y) of a list that belt() made.
local function belt_at(b, belts, x, y)
  local p = b.at(x + 0.5, y + 0.5)
  for _, e in pairs(belts) do
    if e and e.valid and e.position.x == p.x and e.position.y == p.y then return e end
  end
end

-- A row of drills facing south (each centred on tile column cx, row cy), each dropping into
-- a stone furnace below it, whose plates an inserter puts on the belt below.
local function smelters(b, columns, cy, belts, furnaces)
  for _, cx in ipairs(columns) do
    local drill = b.make("electric-mining-drill", cx + 0.5, cy + 0.5, {direction = S})
    local furnace = b.make("stone-furnace", cx + 1, cy + 3)
    if drill and furnace and not contains(furnace.bounding_box, drill.drop_position) then
      b.failed[#b.failed + 1] = "furnace under the drill at " .. cx
    end
    if furnace then
      furnace.insert{name = "coal", count = 100}
      furnaces[#furnaces + 1] = furnace
      inserter(b, cx, cy + 4, furnace, belt_at(b, belts, cx, cy + 5))
    end
  end
end

-- The mine, the smelters, the science line and the labs, joined by belts.
local function factory(b)
  local furnaces = {}
  -- Iron: drills at columns 16, 19 and 22, their plates on a belt that runs west along row
  -- -11 and turns south down column 12, to the end of the science line.
  local iron = belt(b, route({23, -11}, {12, -11}, {12, -1}))
  smelters(b, {16, 19, 22}, -16, iron, furnaces)
  -- Copper: drills at columns 4 and 7, their belt running east and down, then joining the
  -- iron belt from the side at row -8, which puts the copper on its other lane.
  local copper = belt(b, route({3, -11}, {10, -11}, {10, -8}, {11, -8}))
  smelters(b, {4, 7}, -16, copper, furnaces)

  -- The science line, east of the iron belt: gears above, science packs below.
  local gears = b.make("assembling-machine-2", 15.5, -5.5, {recipe = "iron-gear-wheel"})
  local packs = b.make("assembling-machine-2", 15.5, -1.5, {recipe = "automation-science-pack"})
  inserter(b, 13, -6, belt_at(b, iron, 12, -6), gears)
  inserter(b, 15, -4, gears, packs)
  inserter(b, 13, -2, belt_at(b, iron, 12, -2), packs)

  -- The packs go out east onto a belt, which turns along row 1 past four labs.
  local pack_belt = belt(b, route({18, -2}, {18, 1}, {34, 1}))
  inserter(b, 17, -2, packs, belt_at(b, pack_belt, 18, -2))
  local labs = {}
  for i = 0, 3 do
    local x = 20 + 4 * i
    local lab = b.make("lab", x + 0.5, 4.5)
    if lab then
      labs[#labs + 1] = lab
      inserter(b, x, 2, belt_at(b, pack_belt, x, 1), lab)
    end
  end
  return {gears = gears, packs = packs, labs = labs, furnaces = furnaces}
end

-- Medium poles: a line from the power plant along row 2 to the factory, and one where each
-- part of the factory needs it. Then a pole beside anything still unpowered.
local SITE_POLES = {
  {11, 2}, {11, -5}, {11, -12}, {17, -4}, {6, -12}, {18, -12}, {21, -12}, {22, 2}, {26, 2}, {30, 2},
}

local function pole_near(b, x, y, r)
  for d = 0, r or 2 do
    for dx = -d, d do
      for dy = -d, d do
        if math.max(math.abs(dx), math.abs(dy)) == d then
          local pole = b.try("medium-electric-pole", b.at(x + dx + 0.5, y + dy + 0.5), N)
          if pole then return pole end
        end
      end
    end
  end
end

-- Poles evenly spaced from (x0, y0) to (x1, y1), at most 7 tiles apart, a medium pole
-- reaching 9; neither end is placed.
local function pole_run(b, x0, y0, x1, y1)
  local n = 0
  local k = math.ceil(math.max(math.abs(x1 - x0), math.abs(y1 - y0)) / 7)
  for i = 1, k - 1 do
    if pole_near(b, math.floor(x0 + (x1 - x0) * i / k + 0.5), math.floor(y0 + (y1 - y0) * i / k + 0.5)) then
      n = n + 1
    end
  end
  return n
end

local function poles(b, engines)
  local n = 0
  -- From beside the far engine to row 2, then east along it to the factory's first pole.
  local start = engines[2] or engines[1]
  local x0 = start and math.floor(start.position.x - b.ox) + 3 or -36
  local y0 = start and math.floor(start.position.y - b.oy) or 2
  if pole_near(b, x0, y0, 3) then n = n + 1 end
  if y0 ~= 2 then
    n = n + pole_run(b, x0, y0, x0, 2)
    if pole_near(b, x0, 2) then n = n + 1 end
  end
  n = n + pole_run(b, x0, 2, SITE_POLES[1][1], SITE_POLES[1][2])
  for _, p in ipairs(SITE_POLES) do if pole_near(b, p[1], p[2]) then n = n + 1 end end
  -- Anything that still has no power gets a pole beside it.
  for _, e in ipairs(b.made) do
    if e.valid and e.prototype.electric_energy_source_prototype and not e.is_connected_to_electric_network() then
      local c = e.position
      if pole_near(b, math.floor(c.x - b.ox), math.floor(c.y - b.oy), 3) then n = n + 1 end
      if not e.is_connected_to_electric_network() then b.failed[#b.failed + 1] = "power for " .. e.name end
    end
  end
  return n
end

-- Build the starter factory around `origin` and return what it made: the entities the
-- scenario's checks look at, and a list of what could not be placed.
function P.build(surface, force, origin, opts)
  opts = opts or {}
  surface.request_to_generate_chunks(origin, 4)
  surface.force_generate_chunk_requests()
  local b = builder(surface, force, origin)
  clear(b)
  local pump, boiler, engines = power_plant(b)
  if not pump then b.failed[#b.failed + 1] = "power plant" end
  if boiler then coal_feed(b, boiler, opts.coal or 1000) end
  local line = factory(b)
  local n_poles = poles(b, engines or {})
  return {
    pump = pump, boiler = boiler, engines = engines or {}, gears = line.gears, packs = line.packs, labs = line.labs,
    furnaces = line.furnaces, poles = n_poles, failed = b.failed,
  }
end

-- The site helpers, for the other demo factories (scripts/mirror_factory.lua).
P.builder, P.route, P.belt, P.inserter, P.belt_at = builder, route, belt, inserter, belt_at

return P
