-- Entities. The beam tube and the chambers use sprites rendered in Blender
-- (art/ham-chamber); the rest are placeholders, base-game sprites tinted and rescaled.

local sprite_data = require("prototypes.sprite_data")

-- One layer of a rendered sprite, from prototypes/sprite_data.lua. kind is nil for the
-- picture, or "shadow", "glow" (lit parts, bright at night) or "light" (the light they
-- throw on the ground).
local function layer(l, kind)
  return {
    filename = "__gwifo__/" .. l.filename,
    priority = "extra-high",
    width = l.width,
    height = l.height,
    scale = 0.5,
    shift = l.shift,
    draw_as_shadow = kind == "shadow" or nil,
    draw_as_glow = kind == "glow" or nil,
    blend_mode = kind == "glow" and "additive" or nil,
    draw_as_light = kind == "light" or nil
  }
end

-- A rendered sprite with whichever of its shadow, glow and light layers it has.
local function rendered(d)
  local layers = {layer(d.main)}
  for _, kind in pairs({"shadow", "glow", "light"}) do
    if d[kind] then table.insert(layers, layer(d[kind], kind)) end
  end
  return {layers = layers}
end

-- Walk a sprite definition and tint (and optionally rescale) every layer.
local function restyle(sprite, tint, scale_by)
  if type(sprite) ~= "table" then return end
  if sprite.filename or sprite.filenames or sprite.stripes then
    if tint and not sprite.draw_as_shadow then sprite.tint = tint end
    if scale_by then
      sprite.scale = (sprite.scale or 1) * scale_by
      if sprite.shift then
        sprite.shift = {sprite.shift[1] * scale_by, sprite.shift[2] * scale_by}
      end
    end
  end
  for _, v in pairs(sprite) do
    if type(v) == "table" then restyle(v, tint, scale_by) end
  end
end

local function copy_of(type_name, name)
  local e = table.deepcopy(data.raw[type_name][name])
  e.localised_name = nil
  e.localised_description = nil
  e.factoriopedia_simulation = nil
  e.fast_replaceable_group = nil
  e.next_upgrade = nil
  e.hidden = nil
  e.corpse = nil
  e.dying_explosion = nil
  return e
end

------------------------------------------------------------------------------
-- Beam tube: a pipe that only connects to other beam tubes (its own
-- connection category), so it never joins the water/oil network.
------------------------------------------------------------------------------
local tube = copy_of("pipe", "pipe")
tube.name = "gw-beam-tube"
tube.icons = data.raw.item["gw-beam-tube"].icons
tube.icon = nil
tube.minable = {mining_time = 0.2, result = "gw-beam-tube"}
tube.max_health = 200
-- The tube is drawn about 3 m up, so on screen it sits 1 to 1.75 tiles north of its
-- tile. Stretch the selection box north over it, so that clicking the tube selects it.
-- A lower priority lets anything else whose box overlaps, such as a pump beside the
-- arm or the chamber at its end, win there.
tube.selection_box = {{-0.5, -1.75}, {0.5, 0.5}}
tube.selection_priority = 49
-- Pipelines longer than the default extent (320 tiles) show "over-extended".
-- Arms can be 2000 tubes, and tubes never carry fluid, so lift the limit.
tube.fluid_box.max_pipeline_extent = 100000
for _, c in pairs(tube.fluid_box.pipe_connections) do
  c.connection_category = "gw-beam-tube"
end
tube.fluid_box.pipe_covers = nil
for key, d in pairs(sprite_data["beam-tube"]) do
  tube.pictures[key] = rendered(d)
end
-- The tube has no windows: the window variants are the plain straights.
tube.pictures.straight_vertical_window = tube.pictures.straight_vertical
tube.pictures.straight_horizontal_window = tube.pictures.straight_horizontal
local empty = {filename = "__core__/graphics/empty.png", size = 1, priority = "extra-high"}
tube.pictures.horizontal_window_background = empty
tube.pictures.vertical_window_background = empty

------------------------------------------------------------------------------
-- Laser and vacuum pump: electric consumers. Script reads their buffered energy
-- to tell whether they are powered.
------------------------------------------------------------------------------
local function consumer(name, tint, usage)
  local e = copy_of("electric-energy-interface", "electric-energy-interface")
  e.name = name
  e.icons = data.raw.item[name].icons
  e.icon = nil
  e.flags = {"placeable-neutral", "placeable-player", "player-creation"}
  e.minable = {mining_time = 0.3, result = name}
  e.subgroup = "gw-interferometer"
  e.gui_mode = "none"
  e.allow_copy_paste = false
  e.energy_production = "0kW"
  e.energy_usage = usage
  local kw = tonumber(usage:match("%d+"))
  e.energy_source = {
    type = "electric",
    usage_priority = "secondary-input",
    buffer_capacity = kw .. "kJ",          -- one second of running
    input_flow_limit = (kw * 2) .. "kW"    -- refills faster than it drains
  }
  restyle(e.picture, tint)
  restyle(e.pictures, tint)
  restyle(e.animation, tint)
  restyle(e.animations, tint)
  return e
end

local laser = consumer("gw-laser", {1.0, 0.35, 0.3}, "500kW")
laser.light = {intensity = 0.6, size = 6, color = {1, 0.2, 0.2}}
local pump = consumer("gw-vacuum-pump", {0.4, 0.6, 1.0}, "150kW")

------------------------------------------------------------------------------
-- Chambers: 3x3 containers. Their contents (isolation stacks, optics) are what
-- the script checks for.
------------------------------------------------------------------------------
local function chamber(name, tint, slots, size, art)
  local e = copy_of("container", "steel-chest")
  e.name = name
  e.icons = data.raw.item[name].icons
  e.icon = nil
  e.minable = {mining_time = 0.5, result = name}
  e.max_health = 500
  e.inventory_size = slots
  e.quality_affects_inventory_size = false
  local h = size / 2
  e.collision_box = {{-h + 0.15, -h + 0.15}, {h - 0.15, h - 0.15}}
  e.selection_box = {{-h, -h}, {h, h}}
  e.icon_draw_specification = {scale = size * 0.6}
  if art then
    e.picture = rendered(art)
  else
    restyle(e.picture, tint, size)
  end
  return e
end

-- 5x5: the size the art is rendered for (CHAMBER_SIZE in art/ham-chamber/ham_chamber.py).
local vertex = chamber("gw-vertex-chamber", nil, 6, 5, sprite_data["vertex-chamber"])
local end_station = chamber("gw-end-station", nil, 6, 5, sprite_data["end-station"])
local recorder = chamber("gw-data-recorder", {0.8, 0.6, 1.0}, 16, 1)

-- Arm status lamps, drawn by script on top of the beam tubes. Shifts put them on the
-- tube's top; the light offsets put the glow on the glass.
local lamps = {}
local lamp_offsets = {}
-- The off lamp is what a flashing red lamp shows between flashes; it does not glow.
for _, colour in pairs({"green", "red", "off"}) do
  local d = sprite_data.lamps["lamp_" .. colour]
  table.insert(lamps, {
    type = "sprite",
    name = "gw-arm-lamp-" .. colour,
    layers = d.glow and {layer(d.main), layer(d.glow, "glow")} or {layer(d.main)},
    flags = {"no-crop"}
  })
  lamp_offsets[colour] = d.light_offset
end
table.insert(lamps, {type = "mod-data", name = "gw-lamp-offsets", data = lamp_offsets})

data:extend({tube, laser, pump, vertex, end_station, recorder})
data:extend(lamps)
