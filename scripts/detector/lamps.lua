--[[
Status lamps on top of the kilometre detector's beam tubes.
]]

local G = require("scripts.detector.geometry")
local S = require("scripts.detector.state")
local DT, DIRS, DIR_NAMES = S.DT, S.DIRS, S.DIR_NAMES
local class_of, gps, gps_of, gps_pos = S.class_of, S.gps, S.gps, S.gps_pos
local power_fraction, count_item = S.power_fraction, S.count_item
local UPDATE_TICKS = S.UPDATE_TICKS
local arm_tile_position = G.arm_tile_position

local M = {}

-- Status lamps on top of the beam tubes: steady green while the detector is locked,
-- flashing red while it is not. One every LAMP_SPACING tubes, and on the first and
-- last tube of each arm.
local LAMP_SPACING = 10
local LAMP_OFFSETS = prototypes.mod_data["gw-lamp-offsets"].data
local LAMP_COLOURS = {green = {0.2, 1, 0.3}, red = {1, 0.15, 0.1}}

-- Each entry of v.lamps.objects is a {lamp, light} pair. Saves from before the off
-- lamp hold the render objects themselves. Test with object_name: indexing a render
-- object with a key it lacks, such as lamp, is an error.
local function is_render_object(obj)
  return obj.object_name == "LuaRenderObject"
end

local function clear_lamps(v)
  for _, obj in pairs(v.lamps and v.lamps.objects or {}) do
    for _, o in pairs(is_render_object(obj) and {obj} or {obj.lamp, obj.light}) do
      if o.valid then o.destroy() end
    end
  end
  v.lamps = nil
end

local function update_lamps(v, ev)
  local vertex = v.entity
  local class = class_of(v)
  if not class.lamps then return end
  local colour = v.locked and "green" or "red"
  local key = colour
  for _, arm in pairs(ev.arms) do key = key .. ";" .. arm.dir .. ":" .. arm.tubes end
  local stale = v.lamps and v.lamps.objects[1] and is_render_object(v.lamps.objects[1])
  if stale or not (v.lamps and v.lamps.key == key) then
    clear_lamps(v)
    local objects = {}
    for _, arm in pairs(ev.arms) do
      for k = 0, arm.tubes - 1 do
        if k == 0 or k == arm.tubes - 1 or k % LAMP_SPACING == math.floor(LAMP_SPACING / 2) then
          local tube = vertex.surface.find_entities_filtered{
            position = arm_tile_position(vertex, class, arm.dir, k + 1), name = class.tubes, limit = 1}[1]
          if tube then
            table.insert(objects, {
              lamp = rendering.draw_sprite{
                sprite = "gw-arm-lamp-" .. colour, target = tube, surface = vertex.surface,
                render_layer = "higher-object-under"},
              light = rendering.draw_light{
                sprite = "utility/light_small", target = {entity = tube, offset = LAMP_OFFSETS[colour]},
                surface = vertex.surface, color = LAMP_COLOURS[colour], intensity = 0.9, scale = 0.7,
                minimum_darkness = 0.2}})
          end
        end
      end
    end
    v.lamps = {key = key, objects = objects}
  end
  -- Red lamps flash, a second on and a second off. Between flashes the lamp shows
  -- unlit rather than vanishing.
  local on = colour == "green" or math.floor(game.tick / UPDATE_TICKS) % 2 == 0
  local sprite = on and "gw-arm-lamp-" .. colour or "gw-arm-lamp-off"
  for _, obj in pairs(v.lamps.objects) do
    if obj.lamp.valid then obj.lamp.sprite = sprite end
    if obj.light.valid then obj.light.visible = on end
  end
end


M.clear = clear_lamps
M.update = update_lamps
return M
