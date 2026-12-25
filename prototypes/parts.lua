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

-- The rendered sprite sizes of a part with art, or nil.
local function sprites_of(part)
  if not part.graphics then return nil end
  return require("prototypes.part_sprites." .. part.module:gsub("^parts%.", ""))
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
  restyle(e.picture, part.placeholder.tint, part.size)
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
  if not part.graphics then restyle(e.pictures, part.placeholder.tint) end
  return e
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
  }
  local ingredients = {}
  for _, ing in ipairs(part.recipe.ingredients) do
    ingredients[#ingredients + 1] = {type = "item", name = ing[1], amount = ing[2]}
  end
  out[#out + 1] = {
    type = "recipe", name = part.name, enabled = false, energy_required = part.recipe.time,
    ingredients = ingredients, results = {{type = "item", name = part.name, amount = part.recipe.count or 1}},
  }
  if part.kind == "tube" then
    out[#out + 1] = beam_tube(part)
  elseif part.kind == "machine" then
    for _, p in ipairs(machine(part)) do out[#out + 1] = p end
  elseif part.kind == "building" then
    out[#out + 1] = placeholder_building(part)
  end
end
data:extend(out)
