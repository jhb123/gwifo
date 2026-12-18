-- Entities. Placeholder art: base-game sprites, tinted and rescaled.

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
-- Pipelines longer than the default extent (320 tiles) show "over-extended".
-- Arms can be 2000 tubes, and tubes never carry fluid, so lift the limit.
tube.fluid_box.max_pipeline_extent = 100000
for _, c in pairs(tube.fluid_box.pipe_connections) do
  c.connection_category = "gw-beam-tube"
end
tube.fluid_box.pipe_covers = nil
restyle(tube.pictures, {0.75, 0.85, 1.0})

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
local function chamber(name, tint, slots, size)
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
  restyle(e.picture, tint, size)
  return e
end

local vertex = chamber("gw-vertex-chamber", {0.6, 1.0, 0.7}, 6, 3)
local end_station = chamber("gw-end-station", {1.0, 0.9, 0.5}, 6, 3)
local recorder = chamber("gw-data-recorder", {0.8, 0.6, 1.0}, 16, 1)

data:extend({tube, laser, pump, vertex, end_station, recorder})
