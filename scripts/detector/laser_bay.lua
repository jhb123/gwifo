--[[
The laser's bay: what goes in the kilometre laser, such as the squeezer (2.26), whose
optical parametric oscillator is pumped by light split from the main beam.

The laser is an electric-energy interface, which has no inventory, so each laser has a
hidden container, gw-laser-bay (prototypes/entities.lua), made when the laser is built and
removed with it. Clicking the laser opens the bay (control.lua, gw-open-vacuum-panel's
click). The bay is found by the laser's unit number, so it goes wherever the laser does.
]]

local B = {}

B.BAY = "gw-laser-bay"
B.LASERS = {"gw-laser"}
local IS_LASER = {}
for _, name in ipairs(B.LASERS) do IS_LASER[name] = true end

function B.is_laser(entity)
  return entity and entity.valid and IS_LASER[entity.name] or false
end

-- A laser's bay, made if it has none.
function B.bay(laser)
  if not B.is_laser(laser) then return nil end
  storage.laser_bays = storage.laser_bays or {}
  local bay = storage.laser_bays[laser.unit_number]
  if bay and bay.valid then return bay end
  bay = laser.surface.create_entity{name = B.BAY, position = laser.position, force = laser.force}
  storage.laser_bays[laser.unit_number] = bay
  return bay
end

-- How many of an item a laser's bay holds.
function B.count(laser, name)
  local bay = B.bay(laser)
  return bay and bay.get_item_count(name) or 0
end

function B.on_built(entity)
  if B.is_laser(entity) then B.bay(entity) end
end

-- A laser is going: its bay's contents go to whoever mined it (buffer), or onto the ground.
function B.on_removed(entity, buffer)
  if not B.is_laser(entity) then return end
  local bay = storage.laser_bays and storage.laser_bays[entity.unit_number]
  if not (bay and bay.valid) then return end
  local inv = bay.get_inventory(defines.inventory.chest)
  for i = 1, #inv do
    local stack = inv[i]
    if stack.valid_for_read then
      local moved = buffer and buffer.valid and buffer.insert(stack) or 0
      if moved < stack.count then
        entity.surface.spill_item_stack{position = entity.position, stack = {name = stack.name, count = stack.count - moved,
                                        quality = stack.quality}, enable_looted = true, force = entity.force}
      end
    end
  end
  bay.destroy()
  storage.laser_bays[entity.unit_number] = nil
end

-- Open a laser's bay for a player.
function B.open(player, laser)
  local bay = B.bay(laser)
  if bay then player.opened = bay end
end

-- Give every laser a bay: for saves made before the bay, and after a migration.
function B.scan_all()
  for _, surface in pairs(game.surfaces) do
    for _, e in pairs(surface.find_entities_filtered{name = B.LASERS}) do B.bay(e) end
  end
end

return B
