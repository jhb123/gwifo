--[[
The starter factory of the prologue scenario (scenarios/prologue/): a small steam power
plant, a line that makes automation science packs from chests of plates, four labs, and an
iron mine whose drills feed furnaces. It is enough to research era 0 by hand, and noisy
enough that a Weber bar (scripts/weber_bars.lua) has to be built away from it.

Pumps, boilers, engines and inserters are placed by trying each position and direction
and keeping the one that connects, so the layout never depends on how a prototype
orients its pipes or its hand.
]]

local P = {}

-- Offsets from the origin. The power plant is west, the science line in the middle and
-- the mine north-east, with open ground south of them for the Weber bars.
P.AREA = {left = -42, top = -22, right = 32, bottom = 10}
P.LAKE = {left = -40, top = -4, right = -34, bottom = 2}
P.ORE = {left = 16, top = -18, right = 28, bottom = -10}

local DIRS = {defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west}
local WATER = {water = true, deepwater = true, ["water-green"] = true, ["deepwater-green"] = true,
               ["water-shallow"] = true, ["water-mud"] = true}

local function contains(box, pos)
  return pos.x > box.left_top.x and pos.x < box.right_bottom.x and pos.y > box.left_top.y and pos.y < box.right_bottom.y
end

local function ring(entity, width)
  local box = entity.bounding_box
  local out = {}
  local x0, y0 = math.floor(box.left_top.x) - width, math.floor(box.left_top.y) - width
  local x1, y1 = math.ceil(box.right_bottom.x) + width - 1, math.ceil(box.right_bottom.y) + width - 1
  for x = x0, x1 do
    for y = y0, y1 do out[#out + 1] = {x = x + 0.5, y = y + 0.5} end
  end
  return out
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

  function b.make(name, dx, dy, extra)
    local e = b.try(name, b.at(dx, dy), (extra and extra.direction) or defines.direction.north, extra)
    if not e then b.failed[#b.failed + 1] = name end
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
      local lake = x >= P.LAKE.left and x < P.LAKE.right and y >= P.LAKE.top and y < P.LAKE.bottom
      if lake then
        tiles[#tiles + 1] = {name = "water", position = p}
      elseif WATER[s.get_tile(p.x, p.y).name] then
        tiles[#tiles + 1] = {name = "grass-1", position = p}
      end
    end
  end
  s.set_tiles(tiles)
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

-- Place `name` beside `prev` so that ok(new) holds, trying every nearby position and
-- direction.
local function attach(b, prev, name, ok)
  local c = prev.position
  for dx = -6, 6 do
    for dy = -6, 6 do
      for _, dir in ipairs(DIRS) do
        local pos = {x = math.floor(c.x) + dx + 0.5, y = math.floor(c.y) + dy + 0.5}
        for _, shift in ipairs({{0, 0}, {0.5, 0}, {0, 0.5}, {0.5, 0.5}}) do
          local p = {x = pos.x + shift[1], y = pos.y + shift[2]}
          local e = b.try(name, p, dir)
          if e then
            if ok(e) then return e end
            b.undo(e)
          end
        end
      end
    end
  end
  return nil
end

-- Offshore pump, boiler and two steam engines on the lake's shore, each connected to the last.
local function power_plant(b)
  local L = P.LAKE
  for x = L.left - 1, L.right do
    for y = L.top - 1, L.bottom do
      for _, dir in ipairs(DIRS) do
        local pump = b.try("offshore-pump", b.at(x + 0.5, y + 0.5), dir)
        -- A script may place a pump on dry land, where it pumps nothing.
        if pump then
          local src = pump.get_fluid_source_tile()
          if not (src and WATER[b.surface.get_tile(src.x, src.y).name]) then
            b.undo(pump)
            pump = nil
          end
        end
        if pump then
          local boiler = attach(b, pump, "boiler", function(e) return connected(e, pump, "water") end)
          local engine1 = boiler and attach(b, boiler, "steam-engine", function(e) return connected(boiler, e, "steam") end)
          local engine2 = engine1 and attach(b, engine1, "steam-engine", function(e) return connected(engine1, e) end)
          if engine2 then return pump, boiler, {engine1, engine2} end
          for _, e in ipairs({engine1, boiler, pump}) do
            if e and e.valid then b.undo(e) end
          end
        end
      end
    end
  end
  return nil
end

-- An inserter (name) that takes from `from` and gives to `to`, on any free tile beside `to`.
local function link(b, from, to, name)
  for _, pos in ipairs(ring(to, 1)) do
    for _, dir in ipairs(DIRS) do
      local ins = b.try(name or "inserter", pos, dir)
      if ins then
        if contains(from.bounding_box, ins.pickup_position) and contains(to.bounding_box, ins.drop_position) then
          return ins
        end
        b.undo(ins)
      end
    end
  end
  b.failed[#b.failed + 1] = (name or "inserter") .. " from " .. from.name .. " to " .. to.name
  return nil
end

-- A chest that a burner inserter empties into the boiler, so the plant runs for an hour.
local function coal_feed(b, boiler, coal)
  for _, pos in ipairs(ring(boiler, 1)) do
    for _, dir in ipairs(DIRS) do
      local ins = b.try("burner-inserter", pos, dir)
      if ins then
        if contains(boiler.bounding_box, ins.drop_position) then
          local chest = b.try("wooden-chest", ins.pickup_position, defines.direction.north)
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

-- Electric drills on a patch of iron ore, each dropping into a stone furnace.
local function mine(b)
  local O = P.ORE
  for x = O.left, O.right - 1 do
    for y = O.top, O.bottom - 1 do
      local p = b.at(x + 0.5, y + 0.5)
      b.surface.create_entity{name = "iron-ore", position = p, amount = 2000}
    end
  end
  local furnaces = {}
  for _, dx in ipairs({O.left + 2.5, O.left + 6.5, O.left + 10.5}) do
    local drill = b.make("electric-mining-drill", dx, O.bottom - 2.5)
    if drill then
      local drop = drill.drop_position
      local furnace
      for cx = math.floor(drop.x) - 1, math.ceil(drop.x) + 1 do
        for cy = math.floor(drop.y) - 1, math.ceil(drop.y) + 1 do
          if not furnace then
            local f = b.try("stone-furnace", {x = cx, y = cy}, defines.direction.north)
            if f then
              if contains(f.bounding_box, drop) then furnace = f else b.undo(f) end
            end
          end
        end
      end
      if furnace then
        furnace.insert{name = "coal", count = 50}
        furnaces[#furnaces + 1] = furnace
      else
        b.failed[#b.failed + 1] = "furnace under a drill"
      end
    end
  end
  return furnaces
end

-- The science line: chests of plates, a gear assembler, a science assembler and four labs.
local function science(b, plates)
  local iron = b.make("wooden-chest", -10.5, 0.5)
  local gears = b.make("assembling-machine-2", -7.5, 0.5, {recipe = "iron-gear-wheel"})
  local packs = b.make("assembling-machine-2", -3.5, 0.5, {recipe = "automation-science-pack"})
  local copper = b.make("wooden-chest", -3.5, 3.5)
  local labs = {}
  for i = 0, 3 do labs[#labs + 1] = b.make("lab", 0.5 + 4 * i, 0.5) end
  if iron then iron.insert{name = "iron-plate", count = plates} end
  if copper then copper.insert{name = "copper-plate", count = math.floor(plates / 2)} end
  if iron and gears then link(b, iron, gears) end
  if gears and packs then link(b, gears, packs) end
  if copper and packs then link(b, copper, packs) end
  if packs and labs[1] then link(b, packs, labs[1]) end
  for i = 1, #labs - 1 do
    if labs[i] and labs[i + 1] then link(b, labs[i], labs[i + 1]) end
  end
  return {gears = gears, packs = packs, labs = labs}
end

-- Medium poles on a grid over the whole site.
local function poles(b)
  local a = P.AREA
  local n = 0
  for x = a.left + 2, a.right - 2, 6 do
    for y = a.top + 2, a.bottom - 2, 6 do
      local placed
      for _, d in ipairs({{0, 0}, {1, 0}, {0, 1}, {-1, 0}, {0, -1}, {1, 1}}) do
        if not placed then placed = b.try("medium-electric-pole", b.at(x + d[1] + 0.5, y + d[2] + 0.5)) end
      end
      if placed then n = n + 1 end
    end
  end
  return n
end

-- Build the starter factory around `origin` and return what it made: the entities the
-- scenario's checks look at, and a list of what could not be placed.
function P.build(surface, force, origin, opts)
  opts = opts or {}
  surface.request_to_generate_chunks(origin, 3)
  surface.force_generate_chunk_requests()
  local b = builder(surface, force, origin)
  clear(b)
  local pump, boiler, engines = power_plant(b)
  if not pump then b.failed[#b.failed + 1] = "power plant" end
  if boiler then coal_feed(b, boiler, opts.coal or 1000) end
  local line = science(b, opts.plates or 800)
  local furnaces = mine(b)
  local n_poles = poles(b)
  return {
    pump = pump, boiler = boiler, engines = engines or {}, gears = line.gears, packs = line.packs, labs = line.labs,
    furnaces = furnaces, poles = n_poles, failed = b.failed,
  }
end

return P
