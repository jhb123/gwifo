--[[
Beam tubes may only run in straight lines, and through tunnel only once underground arms
(K.7) or underground siting (3.2) is researched. A tube (or tube ghost) is refused if it would join
tubes on both axes, or turn a neighbouring tube into a corner or T. The detector's arm walk is
straight anyway, so this only stops players building arms that look connected but can never
work.
]]

local Detectors = require("shared.detectors")
local Underground = require("scripts.detector.underground")

local M = {}

local AXES = {{{x = 1, y = 0}, {x = -1, y = 0}}, {{x = 0, y = 1}, {x = 0, y = -1}}}

-- A tube, or tube ghost, at p of any of the names that join the tube `name`.
local function tube_at(surface, p, name)
  local names = Detectors.classes[Detectors.by_tube[name]].tubes
  return surface.find_entities_filtered{position = p, name = names, limit = 1}[1]
    or surface.find_entities_filtered{position = p, ghost_name = names, limit = 1}[1]
end

-- Which axes (1 = east-west, 2 = north-south) have a tube `name` beside position p.
local function tube_axes(surface, p, name)
  local axes = {}
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      if tube_at(surface, {x = p.x + d.x, y = p.y + d.y}, name) then axes[a] = true end
    end
  end
  return axes
end

-- The beam tube a built entity is, or is a ghost of, if any.
local function tube_name(entity)
  local name = entity.type == "entity-ghost" and entity.ghost_name or entity.name
  return Detectors.by_tube[name] and name
end

local function makes_kink(entity, name)
  local surface, p = entity.surface, entity.position
  local axes = tube_axes(surface, p, name)
  if axes[1] and axes[2] then return true end
  for a, dirs in ipairs(AXES) do
    for _, d in ipairs(dirs) do
      local q = {x = p.x + d.x, y = p.y + d.y}
      if tube_at(surface, q, name) and tube_axes(surface, q, name)[3 - a] then return true end
    end
  end
  return false
end

-- Undo a kinked tube: give the item back to whoever placed it, or spill it.
local function refuse_tube(event, entity, name, why)
  why = why or "kink"
  local surface, position, force = entity.surface, entity.position, entity.force
  local ghost = entity.type == "entity-ghost"
  local stack = {name = name, count = 1, quality = entity.quality.name}
  local player = event.player_index and game.get_player(event.player_index)
  entity.destroy()
  if player then
    player.create_local_flying_text{text = {"gw.tube-" .. why}, create_at_cursor = true}
    player.play_sound{path = "utility/cannot_build"}
  elseif not ghost then
    force.print({"gw.tube-" .. why .. "-robot", string.format("[gps=%d,%d,%s]", position.x, position.y, surface.name)})
  end
  if ghost then return end
  local inserted = 0
  if player then
    inserted = player.insert(stack)
  elseif event.robot and event.robot.valid then
    local cargo = event.robot.get_inventory(defines.inventory.robot_cargo)
    inserted = cargo and cargo.insert(stack) or 0
  end
  if inserted == 0 then
    surface.spill_item_stack{position = position, stack = stack, force = force, allow_belts = false}
  end
end

-- Refuse a built tube or tube ghost that makes a kink. Returns whether the entity is a
-- beam tube at all, so that the caller can stop there.
function M.check(event, entity)
  local tube = tube_name(entity)
  if not tube then return false end
  if makes_kink(entity, tube) then
    refuse_tube(event, entity, tube)
  elseif not Underground.tube_allowed(entity) then
    -- Tunnel takes a tube only once arms can run underground (K.7, 3.2).
    refuse_tube(event, entity, tube, "tunnel")
  end
  return true
end

return M
