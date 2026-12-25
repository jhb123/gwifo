-- Prototypes for the parts in parts/ (shared/parts.lua): an item and a recipe for each, and an
-- entity for each part that is placed in the world.
--
-- A part without art of its own borrows a base-game sprite, tinted, and a placeholder
-- building is a chest scaled to its size, so that each part can be built, seen and picked up
-- before it does anything. A part whose art is rendered (art/parts/, just render-parts) sets
-- its `graphics` to the folder that holds its icon.png and sprites, and its sprite sizes are
-- in prototypes/part_sprites/<file>.lua, named after its file in parts/.

local Parts = require("shared.parts")

data:extend({
  {type = "item-subgroup", name = "gw-parts", group = "gwifo", order = "b"},
})

local function base_icon(name, tint)
  return {{icon = "__base__/graphics/icons/" .. name .. ".png", icon_size = 64, tint = tint}}
end

local function icons_of(part)
  if part.graphics then return {{icon = "__gwifo__/" .. part.graphics .. "icon.png", icon_size = 64}} end
  return base_icon(part.placeholder.icon, part.placeholder.tint)
end

-- One layer of a rendered sprite. kind is nil for the picture, or "shadow" or "glow".
local function layer(l, kind)
  return {
    filename = "__gwifo__/" .. l.filename, priority = "extra-high",
    width = l.width, height = l.height, scale = 0.5, shift = l.shift,
    draw_as_shadow = kind == "shadow" or nil,
    draw_as_glow = kind == "glow" or nil,
    blend_mode = kind == "glow" and "additive" or nil,
  }
end

-- The rendered sprite sizes of a part with art, or nil. A beam tube keeps its detector's
-- tube sprites, and a tile is drawn as concrete, so only their icons are rendered.
local function sprites_of(part)
  if not part.graphics or part.kind == "tube" or part.kind == "tile" then return nil end
  return require("prototypes.part_sprites." .. part.module:gsub("^parts%.", ""))
end

-- A still picture of a rendered part: the part, its shadow, and anything that glows.
local function picture_of(d)
  local layers = {layer(d.main), layer(d.shadow, "shadow")}
  if d.glow then layers[#layers + 1] = layer(d.glow, "glow") end
  return {layers = layers}
end

-- A placeholder part says so in its description.
local function description(part, kind)
  local own = {kind .. "-description." .. part.name}
  if part.status ~= "placeholder" then return own end
  return {"", own, "\n", {"gw-part.placeholder"}}
end

-- Tint and scale every layer of a sprite definition.
local function restyle(sprite, tint, scale_by)
  if type(sprite) ~= "table" then return end
  if sprite.filename or sprite.filenames or sprite.stripes then
    if tint and not sprite.draw_as_shadow then sprite.tint = tint end
    if scale_by then
      sprite.scale = (sprite.scale or 1) * scale_by
      if sprite.shift then sprite.shift = {sprite.shift[1] * scale_by, sprite.shift[2] * scale_by} end
    end
  end
  for _, v in pairs(sprite) do
    if type(v) == "table" then restyle(v, tint, scale_by) end
  end
end

local function boxes(e, size)
  local h = size / 2
  e.collision_box = {{-h + 0.15, -h + 0.15}, {h - 0.15, h - 0.15}}
  e.selection_box = {{-h, -h}, {h, h}}
end

local function strip(e)
  e.localised_name, e.factoriopedia_simulation = nil, nil
  e.fast_replaceable_group, e.next_upgrade, e.corpse, e.dying_explosion = nil, nil, nil, nil
  e.icon = nil
end

-- A building that does nothing yet: a chest of the part's size.
local function placeholder_building(part)
  local e = table.deepcopy(data.raw.container["steel-chest"])
  strip(e)
  e.name = part.name
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.5, result = part.name}
  e.inventory_size = 1
  e.max_health = 200 * part.size
  boxes(e, part.size)
  local d = sprites_of(part)
  if d then
    e.picture = picture_of(d)
  else
    restyle(e.picture, part.placeholder.tint, part.size)
  end
  return e
end

-- A machine that runs one fixed recipe, made from an assembling machine.
local function machine(part)
  local m = part.machine
  local e = table.deepcopy(data.raw["assembling-machine"]["assembling-machine-1"])
  strip(e)
  e.name = part.name
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.5, result = part.name}
  e.crafting_categories = {m.category}
  e.fixed_recipe = m.recipe
  e.energy_usage = m.energy
  e.crafting_speed = 1
  e.module_slots = 0
  e.allowed_effects = nil
  local d = sprites_of(part)
  if d then
    -- The rendered machine stands still; its glowing parts light up while it works.
    e.graphics_set = {animation = {layers = {layer(d.main), layer(d.shadow, "shadow")}}}
    if d.glow then
      e.graphics_set.working_visualisations = {{fadeout = true, animation = layer(d.glow, "glow")}}
    end
  else
    restyle(e.graphics_set, part.placeholder.tint)
  end
  return {
    e,
    {type = "recipe-category", name = m.category},
    {
      type = "recipe", name = m.recipe, categories = {m.category}, enabled = false,
      energy_required = m.seconds, ingredients = {}, results = {{type = "item", name = m.result, amount = 1}},
      hide_from_player_crafting = true, allow_productivity = true,
    },
  }
end

-- A beam tube that joins the detector's own (`tube_of`): the same pipe, with its own name,
-- in the same connection category, so that the two mix in one arm.
local function beam_tube(part)
  local e = table.deepcopy(data.raw.pipe[part.tube_of])
  e.name = part.name
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.2, result = part.name}
  -- It keeps the tube's sprites, tinted so that it can be told apart.
  restyle(e.pictures, part.placeholder.tint)
  return e
end

-- A building that draws power, made from an electric energy interface that holds a
-- second of it, as the lasers do. Scripts read the buffer to tell whether it runs.
local function powered(part)
  local e = table.deepcopy(data.raw["electric-energy-interface"]["electric-energy-interface"])
  strip(e)
  e.name = part.name
  e.hidden = nil
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.5, result = part.name}
  e.flags = {"placeable-neutral", "placeable-player", "player-creation", "get-by-unit-number"}
  e.gui_mode = "none"
  e.allow_copy_paste = false
  e.energy_production = "0kW"
  e.energy_usage = part.power
  local kw = tonumber(part.power:match("%d+"))
  e.energy_source = {type = "electric", usage_priority = "secondary-input",
                     buffer_capacity = kw .. "kJ", input_flow_limit = (kw * 2) .. "kW"}
  e.pictures, e.animation, e.animations = nil, nil, nil
  local d = sprites_of(part)
  if d then
    e.picture = picture_of(d)
  else
    e.picture = table.deepcopy(data.raw.container["steel-chest"].picture)
    restyle(e.picture, part.placeholder.tint, part.size)
  end
  e.max_health = 200 * part.size
  boxes(e, part.size)
  return e
end

-- A floor tile laid from its item, copied from concrete and tinted.
local function tile(part)
  local t = table.deepcopy(data.raw.tile["concrete"])
  t.name = part.name
  t.minable = {mining_time = 0.2, result = part.name}
  t.tint = part.placeholder.tint
  t.map_color = part.map_color or {0.3, 0.28, 0.25}
  t.walking_speed_modifier = 1
  t.localised_name = {"item-name." .. part.name}
  t.localised_description = description(part, "item")
  t.subgroup, t.order = "gw-parts", "z"
  return t
end

-- What a part's recipe makes: the part, and any by-products, such as the stone dug out
-- for a tunnel.
local function results_of(part)
  local list = {{type = "item", name = part.name, amount = part.recipe.count or 1}}
  for _, extra in ipairs(part.recipe.extra or {}) do
    list[#list + 1] = {type = "item", name = extra[1], amount = extra[2]}
  end
  return list
end

local out = {}
for i, part in ipairs(Parts.list) do
  local placed = Parts.is_placed(part)
  out[#out + 1] = {
    type = "item", name = part.name, icons = icons_of(part),
    localised_description = description(part, "item"),
    subgroup = "gw-parts", order = string.format("%02d", i),
    place_result = placed and part.name or nil, stack_size = part.stack_size or (part.kind == "tube" and 100 or 10),
    send_to_orbit_mode = part.send_to_orbit_mode,
    place_as_tile = part.kind == "tile"
      and {result = part.name, condition_size = 1, condition = {layers = {water_tile = true}}} or nil,
  }
  local ingredients = {}
  for _, ing in ipairs(part.recipe.ingredients) do
    ingredients[#ingredients + 1] = {type = "item", name = ing[1], amount = ing[2]}
  end
  out[#out + 1] = {
    type = "recipe", name = part.name, enabled = false, energy_required = part.recipe.time,
    ingredients = ingredients, results = results_of(part), main_product = part.name,
  }
  if part.kind == "tube" then
    out[#out + 1] = beam_tube(part)
  elseif part.kind == "powered" then
    out[#out + 1] = powered(part)
  elseif part.kind == "tile" then
    out[#out + 1] = tile(part)
  elseif part.kind == "machine" then
    for _, p in ipairs(machine(part)) do out[#out + 1] = p end
  elseif part.kind == "building" then
    out[#out + 1] = placeholder_building(part)
  end
end
data:extend(out)
