-- Prototypes for the parts in parts/ (shared/parts.lua): an item and a recipe for each, and an
-- entity for each part that is placed in the world.
--
-- Every part's art is rendered (art/parts/, just render-parts): its `graphics` names the folder
-- that holds its icon.png and sprites, and its sprite sizes are in
-- prototypes/part_sprites/<file>.lua, named after its file in parts/. A beam tube's sprites
-- there are its 16 tube variants; a tile's ground is graphics/parts/<name>/ground.png
-- (art/parts/tunnel_ground.py).

local Parts = require("shared.parts")

data:extend({
  {type = "item-subgroup", name = "gw-parts", group = "gwifo", order = "b"},
})

local function icons_of(part)
  assert(part.graphics, part.name .. " has no art: model it in art/parts/ (parts/README.md)")
  return {{icon = "__gwifo__/" .. part.graphics .. "icon.png", icon_size = 64}}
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

-- The rendered sprite sizes of a placed part.
local function sprites_of(part)
  local file = part.module:gsub("^parts%.", "")
  local ok, d = pcall(require, "prototypes.part_sprites." .. file)
  assert(ok, part.name .. " has no sprites: run just render-parts " .. file)
  return d
end

-- A rendered sprite of several layers: the part, its shadow, and anything that glows.
local function rendered(d)
  local layers = {layer(d.main)}
  for _, kind in pairs({"shadow", "glow"}) do
    if d[kind] then layers[#layers + 1] = layer(d[kind], kind) end
  end
  return {layers = layers}
end

-- A still picture of a rendered part: the part, its shadow, and anything that glows.
local function picture_of(d)
  local layers = {layer(d.main), layer(d.shadow, "shadow")}
  if d.glow then layers[#layers + 1] = layer(d.glow, "glow") end
  return {layers = layers}
end

-- A part's description, from locale/en/parts.cfg.
local function description(part, kind)
  return {kind .. "-description." .. part.name}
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

-- A building that holds nothing and runs nothing, made from a chest of the part's size.
local function building(part)
  local e = table.deepcopy(data.raw.container["steel-chest"])
  strip(e)
  e.name = part.name
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.5, result = part.name}
  e.inventory_size = 1
  e.max_health = 200 * part.size
  boxes(e, part.size)
  e.picture = picture_of(sprites_of(part))
  if part.radius then
    e.radius_visualisation_specification = {
      sprite = {filename = "__gwifo__/graphics/parts/radius-circle.png", size = 512}, distance = part.radius,
    }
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
  -- A machine with a fixed recipe, such as the Weber bar, runs only that; one without, such as
  -- the optical grinding mill, runs any recipe of its category, chosen by the player.
  e.fixed_recipe = m.recipe
  e.energy_usage = m.energy
  e.crafting_speed = m.speed or 1
  e.module_slots = 0
  e.allowed_effects = nil
  -- The rendered machine stands still; its glowing parts light up while it works.
  local d = sprites_of(part)
  e.graphics_set = {animation = {layers = {layer(d.main), layer(d.shadow, "shadow")}}}
  if d.glow then
    e.graphics_set.working_visualisations = {{fadeout = true, animation = layer(d.glow, "glow")}}
  end
  local out = {e, {type = "recipe-category", name = m.category}}
  if m.recipe then
    out[#out + 1] = {
      type = "recipe", name = m.recipe, categories = {m.category}, enabled = false,
      energy_required = m.seconds, ingredients = {}, results = {{type = "item", name = m.result, amount = 1}},
      hide_from_player_crafting = true, allow_productivity = true,
    }
  end
  return out
end

-- A beam tube that joins the detector's own (`tube_of`): the same pipe, with its own name,
-- in the same connection category, so that the two mix in one arm.
local function beam_tube(part)
  local e = table.deepcopy(data.raw.pipe[part.tube_of])
  e.name = part.name
  e.icons = icons_of(part)
  e.localised_description = description(part, "entity")
  e.minable = {mining_time = 0.2, result = part.name}
  -- Its own 16 tube variants, rendered in its own style (the tubes view of art/parts/_kit.py).
  for key, d in pairs(sprites_of(part).tubes) do e.pictures[key] = rendered(d) end
  e.pictures.straight_vertical_window = e.pictures.straight_vertical
  e.pictures.straight_horizontal_window = e.pictures.straight_horizontal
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
  e.picture = picture_of(sprites_of(part))
  e.max_health = 200 * part.size
  boxes(e, part.size)
  if not part.buried then return e end
  -- A buried part, such as the drainage pump, stands below ground: the player walks over it, and
  -- the script draws its picture on the ground (scripts/detector/tunnel_tubes.lua), from this sprite.
  local ground = {type = "sprite", name = "gw-ground-" .. part.name, layers = e.picture.layers}
  e.picture = {filename = "__core__/graphics/empty.png", size = 1}
  e.collision_mask = {layers = {item = true, meltable = true, object = true, water_tile = true, is_lower_object = true}}
  return e, ground
end

-- A floor tile laid from its item: concrete's edges and sounds, with its own floor, 8
-- variants of 8 by 8 tiles as concrete's are.
-- A tile is natural ground, such as the rock over a tunnel: it takes landfill's soft edges where
-- it meets other ground, and its texture from art/parts/<name>_ground.py.
local function tile(part)
  local t = table.deepcopy(data.raw.tile["landfill"])
  t.name = part.name
  t.minable = {mining_time = 0.2, result = part.name}
  t.tint = nil
  t.is_foundation = nil
  t.variants.material_background = {picture = "__gwifo__/" .. part.graphics .. "ground.png", count = 8, scale = 0.5}
  t.map_color = part.map_color or {0.3, 0.28, 0.25}
  t.walking_speed_modifier = 1
  t.localised_name = {"item-name." .. part.name}
  t.localised_description = description(part, "item")
  t.subgroup, t.order = "gw-parts", "z"
  return t
end

-- What a part's recipe makes: the part, and any by-products, such as the stone dug out
-- for a tunnel.
-- A yield below 1 is the chance that a craft makes the part at all, as when a polished substrate
-- comes off the lap scratched.
local function results_of(part)
  local list = {{type = "item", name = part.name, amount = part.recipe.count or 1,
                 independent_probability = part.recipe.yield}}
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
  -- An ingredient is {name, amount}, or {name, amount, "fluid"} for a fluid. A recipe with a
  -- category, such as gw-polishing, is made only in a machine of that category.
  local ingredients = {}
  for _, ing in ipairs(part.recipe.ingredients) do
    ingredients[#ingredients + 1] = {type = ing[3] or "item", name = ing[1], amount = ing[2]}
  end
  out[#out + 1] = {
    type = "recipe", name = part.name, enabled = false, energy_required = part.recipe.time,
    ingredients = ingredients, results = results_of(part), main_product = part.name,
    categories = part.recipe.category and {part.recipe.category} or nil,
  }
  if part.kind == "tube" then
    out[#out + 1] = beam_tube(part)
  elseif part.kind == "powered" then
    local e, ground = powered(part)
    out[#out + 1] = e
    out[#out + 1] = ground
  elseif part.kind == "tile" then
    out[#out + 1] = tile(part)
  elseif part.kind == "machine" then
    for _, p in ipairs(machine(part)) do out[#out + 1] = p end
  elseif part.kind == "building" then
    out[#out + 1] = building(part)
  end
end
data:extend(out)
