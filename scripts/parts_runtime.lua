--[[
Parts at run time (parts/README.md): runs a placed part's on_built hook, and lays parts out on
their own for /gw-gallery parts and /gw-gallery <part>, so that each can be looked at alone.
]]

local Parts = require("shared.parts")

local P = {}

-- Built-event filter for the parts that are placed in the world.
P.filter = {}
for _, part in ipairs(Parts.list) do
  if Parts.is_placed(part) then P.filter[#P.filter + 1] = {filter = "name", name = part.name} end
end

function P.on_built(entity)
  local part = Parts.by_name[entity.name]
  if part and part.on_built then part.on_built(entity) end
end

------------------------------------------------------------------------------
-- The gamma-ray burst monitor (2.5)
------------------------------------------------------------------------------

P.GRB_MONITOR = "gw-grb-monitor"
P.LISA_PATHFINDER = "gw-lisa-pathfinder"
P.LISA_SPACECRAFT = "gw-lisa-spacecraft"
-- LISA's three spacecraft make its constellation (3.7, M3.2).
P.LISA_CRAFT = 3

-- How many of an item a rocket carries: in the cargo pod it lifts, or, before the pod
-- leaves it, in the rocket's own hold.
local function aboard(rocket, name)
  local n = 0
  local pod = rocket and rocket.valid and rocket.attached_cargo_pod
  for _, holder in ipairs({{pod, defines.inventory.cargo_unit}, {rocket, defines.inventory.rocket_silo_rocket}}) do
    local e, id = holder[1], holder[2]
    if e and e.valid then
      local ok, inv = pcall(e.get_inventory, id)
      if ok and inv then n = n + inv.get_item_count(name) end
    end
  end
  return n
end

-- Put a force's burst monitor in orbit, which GW170817 (M2.5) waits for.
function P.put_in_orbit(force)
  storage.grb_in_orbit = storage.grb_in_orbit or {}
  if storage.grb_in_orbit[force.index] then return end
  storage.grb_in_orbit[force.index] = true
  force.print({"gw.grb-in-orbit"})
end

-- A force's LISA: whether LISA Pathfinder has flown, and how many spacecraft are up.
function P.lisa(force)
  storage.lisa = storage.lisa or {}
  storage.lisa[force.index] = storage.lisa[force.index] or {pathfinder = false, spacecraft = 0}
  return storage.lisa[force.index]
end

-- What a launch puts in orbit, by item name and count. LISA Pathfinder proves the
-- drag-free flight that LISA's spacecraft need, so they hold their constellation only once
-- it has flown (3.6, 3.7). Without Space Age the spacecraft go up from a rocket silo; all
-- three fit in one rocket, as LISA's are to share one launch.
function P.record_launch(force, counts)
  if (counts[P.GRB_MONITOR] or 0) > 0 then P.put_in_orbit(force) end
  local lisa = P.lisa(force)
  if (counts[P.LISA_PATHFINDER] or 0) > 0 and not lisa.pathfinder then
    lisa.pathfinder = true
    force.print({"gw.lisa-pathfinder"})
  end
  local craft = counts[P.LISA_SPACECRAFT] or 0
  if craft > 0 then
    local before = lisa.spacecraft
    lisa.spacecraft = lisa.spacecraft + craft
    if before < P.LISA_CRAFT and lisa.spacecraft >= P.LISA_CRAFT then
      force.print({lisa.pathfinder and "gw.lisa-constellation" or "gw.lisa-no-pathfinder"})
    else
      force.print({"gw.lisa-spacecraft", math.min(lisa.spacecraft, P.LISA_CRAFT), P.LISA_CRAFT})
    end
  end
end

-- Whether a force's LISA constellation holds lock (M3.2).
function P.lisa_locked(force)
  local lisa = P.lisa(force)
  return lisa.pathfinder and lisa.spacecraft >= P.LISA_CRAFT
end

function P.on_rocket_launched(event)
  local silo = event.rocket_silo
  if not (silo and silo.valid) then return end
  local counts = {}
  for _, name in ipairs({P.GRB_MONITOR, P.LISA_PATHFINDER, P.LISA_SPACECRAFT}) do
    counts[name] = aboard(event.rocket, name)
  end
  P.record_launch(silo.force, counts)
end

------------------------------------------------------------------------------
-- Gallery
------------------------------------------------------------------------------

-- A part by its name, with or without "gw-", or its file name.
function P.find(key)
  key = key:lower():gsub("_", "-")
  for _, part in ipairs(Parts.list) do
    if part.name == key or part.name == "gw-" .. key then return part end
  end
end

function P.clear()
  local g = storage.parts_gallery
  if not g then return 0 end
  local n = 0
  for _, e in pairs(g.entities) do
    if e.valid then e.destroy() n = n + 1 end
  end
  for _, o in pairs(g.renders) do
    if o.valid then o.destroy() end
  end
  storage.parts_gallery = nil
  return n
end

-- Lay `list` out in a row from origin, on paved ground, each part labelled. A part that is
-- not placed in the world shows as its icon. Built without raising events, so no script
-- treats them as working parts. Returns nil and the blocking entity if the player has
-- built anything in the way.
function P.build(surface, origin, force, list)
  P.clear()
  local x0, y0 = math.floor(origin.x), math.floor(origin.y)
  local width = 0
  for _, part in ipairs(list) do width = width + (part.size or 1) + 2 end
  local area = {{x0 - 1, y0 - 3}, {x0 + width + 1, y0 + 6}}
  surface.request_to_generate_chunks({x0 + width / 2, y0}, math.ceil(width / 64) + 1)
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
    if e.type ~= "character" then return nil, e end
  end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    e.destroy()
  end
  local tiles = {}
  for x = area[1][1], area[2][1] do
    for y = area[1][2], area[2][2] do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end
  end
  surface.set_tiles(tiles)

  local g = {entities = {}, renders = {}}
  storage.parts_gallery = g
  local x = x0
  for _, part in ipairs(list) do
    local size = part.size or 1
    local centre = {x = x + size / 2, y = y0 + size / 2}
    if Parts.is_placed(part) then
      local e = surface.create_entity{name = part.name, position = centre, force = force}
      if e then g.entities[#g.entities + 1] = e end
    else
      g.renders[#g.renders + 1] = rendering.draw_sprite{sprite = "item/" .. part.name, surface = surface,
        target = centre, x_scale = 1.5, y_scale = 1.5}
    end
    g.renders[#g.renders + 1] = rendering.draw_text{
      text = {"", prototypes.item[part.name].localised_name, part.status == "placeholder" and " *" or ""},
      surface = surface, target = {x = centre.x, y = y0 + size + 0.6}, color = {1, 1, 1},
      scale = 1, alignment = "center"}
    x = x + size + 2
  end
  return g
end

P.list = Parts.list
return P
