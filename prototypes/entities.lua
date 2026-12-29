-- Entities, with sprites rendered in Blender: the beam tubes, the chambers, the pumps and the
-- prototype's parts in art/ham-chamber, the lasers in art/laser, and the data recorder in
-- art/parts. Each is built on a base-game prototype, whose sprites it replaces.

local sprite_data = require("prototypes.sprite_data")
sprite_data["pump-chamber"] = require("prototypes.pump_sprite_data")
local bench_data = require("prototypes.bench_sprite_data")
sprite_data.laser = require("prototypes.laser_sprite_data")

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
-- So that scripts can find a tube from its unit number (the vacuum_info remote).
tube.flags = tube.flags or {}
table.insert(tube.flags, "get-by-unit-number")
tube.max_health = 200
-- The tube runs about 3 m up on its supports, so characters can walk under it: the
-- pipe's mask without the player and is_object layers, which are how characters (and
-- biters) collide. The car layer keeps vehicles out, as the base game's walkable
-- pipe-to-ground does, and object still stops anything being built on a tube tile.
-- Pump chambers keep the default, solid mask.
tube.collision_mask = {layers = {item = true, meltable = true, object = true, water_tile = true,
                                 is_lower_object = true, car = true}}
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
-- Its picture is set by the caller from its rendered sprite: the base prototype's is dropped.
local function consumer(name, usage)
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
  e.picture, e.pictures, e.animation, e.animations = nil, nil, nil, nil
  return e
end

-- The laser is 2x2, the size of the Mephisto art (art/laser/laser.py). The 3x3 era 3
-- laser is rendered too, for when that era has its own laser.
local laser = consumer("gw-laser", "500kW")
laser.light = {intensity = 0.6, size = 6, color = {1, 0.2, 0.2}}
laser.picture = rendered(assert(sprite_data.laser.mephisto, "the Mephisto laser is not rendered: just render-lasers"))
-- The laser's bay (scripts/detector/laser_bay.lua): a hidden chest at the laser that holds
-- what goes in it, such as the squeezer. Clicking the laser shows it.
local laser_bay = copy_of("container", "steel-chest")
laser_bay.name = "gw-laser-bay"
laser_bay.icons = laser.icons
laser_bay.icon = nil
laser_bay.localised_name = {"gw.laser-bay"}
laser_bay.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable",
                   "not-upgradable", "no-copy-paste", "hide-alt-info"}
laser_bay.hidden = true
laser_bay.selectable_in_game = false
laser_bay.minable = nil
laser_bay.collision_mask = {layers = {}}
laser_bay.collision_box = {{-0.4, -0.4}, {0.4, 0.4}}
laser_bay.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
laser_bay.inventory_size = 6
laser_bay.picture = empty
laser_bay.circuit_connector = nil
laser_bay.circuit_wire_max_distance = 0

-- The era 3 laser as a plain sprite, so that /gw-gallery can show it.
local laser_art = {}
for _, kind in pairs({"amplified"}) do
  local d = sprite_data.laser[kind]
  if d then
    local art = rendered(d)
    art.type = "sprite"
    art.name = "gw-laser-art-" .. kind
    art.flags = {"no-crop"}
    table.insert(laser_art, art)
  end
end

------------------------------------------------------------------------------
-- Pump chambers: a pump tee in series with the beam tube, 2 tiles along the beam
-- and 3 across, with the tube through the middle (as on LIGO's beam tube, LIGO-M890001
-- IV.C.2.iv). Facing north, the beam runs north-south. Rotatable; all types share a
-- fast-replace group, so one can be swapped for another, which vents its tiles.
-- Pump physics is in scripts/vacuum.lua.
------------------------------------------------------------------------------
local Vac = require("scripts.vacuum")
local PUMP_UPGRADE = {
  ["gw-pump-turbo"] = "gw-pump-ion", ["gw-pump-ion"] = "gw-pump-tsp", ["gw-pump-tsp"] = "gw-pump-neg",
}
local pumps = {}
for _, name in ipairs(Vac.PUMP_ORDER) do
  local def = Vac.PUMPS[name]
  local peak = math.max(def.kw, def.regen_kw or 0)
  local e = consumer(name, def.kw .. "kW")
  e.energy_source.buffer_capacity = peak .. "kJ"
  e.energy_source.input_flow_limit = (2 * peak) .. "kW"
  e.collision_box = {{-1.35, -0.85}, {1.35, 0.85}}
  e.selection_box = {{-1.5, -1}, {1.5, 1}}
  e.fast_replaceable_group = "gw-pump-chamber"
  e.flags = e.flags or {}
  table.insert(e.flags, "get-by-unit-number")
  e.next_upgrade = PUMP_UPGRADE[name]
  e.max_health = 400
  local art = assert(sprite_data["pump-chamber"][name], name .. " is not rendered: just render-pumps")
  e.pictures = {north = rendered(art.vertical), east = rendered(art.horizontal),
                south = rendered(art.vertical), west = rendered(art.horizontal)}
  pumps[#pumps + 1] = e
end

-- The buried twin of each pump chamber, for a pump on tunnel (scripts/detector/tunnel_tubes.lua):
-- the same pump, which the player walks over, with no picture of its own. The script draws its
-- access hatch on the ground instead (art/parts/tunnel_pumps.py), as the buried tubes are drawn.
local empty = {filename = "__core__/graphics/empty.png", size = 1}
for i = 1, #Vac.PUMP_ORDER do
  local name = Vac.PUMP_ORDER[i]
  local e = table.deepcopy(pumps[i])
  e.name = Vac.BURIED[name]
  e.localised_name = {"entity-name.gw-buried-pump", {"entity-name." .. name}}
  e.localised_description = {"entity-description.gw-buried-pump"}
  e.minable = {mining_time = 0.5, result = name}
  e.placeable_by = {item = name, count = 1}
  e.next_upgrade = PUMP_UPGRADE[name] and Vac.BURIED[PUMP_UPGRADE[name]]
  e.collision_mask = {layers = {item = true, meltable = true, object = true, water_tile = true, is_lower_object = true}}
  e.pictures = {north = empty, east = empty, south = empty, west = empty}
  e.map_color = {0.45, 0.43, 0.38}
  pumps[#pumps + 1] = e
  local kind = name:match("^gw%-pump%-(.+)$")
  for _, way in ipairs({"north-south", "east-west"}) do
    local tall = way == "north-south"
    pumps[#pumps + 1] = {type = "sprite", name = "gw-buried-pump-" .. kind .. "-" .. way,
                         filename = "__gwifo__/graphics/entity/tunnel-tube/pump-" .. kind .. "-" .. way .. ".png",
                         size = tall and {248, 128} or {128, 248}, scale = 0.5}
  end
end

------------------------------------------------------------------------------
-- Chambers: 3x3 containers. Their contents (isolation stacks, optics) are what
-- the script checks for.
------------------------------------------------------------------------------
local function chamber(name, slots, size, art)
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
  e.picture = rendered(assert(art, name .. " is not rendered"))
  return e
end

-- 5x5: the size the art is rendered for (CHAMBER_SIZE in art/ham-chamber/ham_chamber.py).
-- 14 slots: the isolation stacks, the beamsplitter, the photodetectors, the input test masses,
-- the recycling mirrors, the mode cleaners, the filter cavity and a Type-A tower.
local vertex = chamber("gw-vertex-chamber", 14, 5, sprite_data["vertex-chamber"])
local end_station = chamber("gw-end-station", 8, 5, sprite_data["end-station"])
-- The cryogenic stations (scripts/detector/cryogenics.lua): the same, with room for a cryostat
-- and two cryocoolers, drawn as cryostat vessels (just render-cryo). They replace the others in
-- place, keeping what they hold.
local cryo_data = require("prototypes.cryo_sprite_data")
local cryo_vertex = chamber("gw-cryogenic-vertex-chamber", 18, 5, cryo_data["cryogenic-vertex-chamber"])
local cryo_end = chamber("gw-cryogenic-end-station", 12, 5, cryo_data["cryogenic-end-station"])
for _, pair in ipairs({{vertex, cryo_vertex}, {end_station, cryo_end}}) do
  pair[1].fast_replaceable_group = pair[1].name
  pair[2].fast_replaceable_group = pair[1].name
  pair[1].next_upgrade = pair[2].name
end

-- A cryogenic station's plant: the hidden companion that draws its cryocoolers' power,
-- made and removed with it by script. Two cryocoolers of 100 kW, a second of buffer each.
local cryo_plant = copy_of("electric-energy-interface", "electric-energy-interface")
cryo_plant.name = "gw-cryo-plant"
cryo_plant.icons = data.raw.item["gw-cryogenic-vertex-chamber"].icons
cryo_plant.icon = nil
cryo_plant.hidden = true
cryo_plant.minable = nil
cryo_plant.flags = {"not-on-map", "not-blueprintable", "not-deconstructable", "not-flammable", "placeable-off-grid",
                    "no-automated-item-removal", "no-automated-item-insertion", "not-selectable-in-game"}
cryo_plant.selectable_in_game = false
cryo_plant.collision_mask = {layers = {}}
cryo_plant.collision_box = {{-2.35, -2.35}, {2.35, 2.35}}
cryo_plant.selection_box = nil
cryo_plant.gui_mode = "none"
cryo_plant.allow_copy_paste = false
cryo_plant.energy_production = "0kW"
cryo_plant.energy_usage = "0kW"
cryo_plant.energy_source = {type = "electric", usage_priority = "secondary-input",
                            buffer_capacity = "200kJ", input_flow_limit = "400kW"}
cryo_plant.picture, cryo_plant.pictures, cryo_plant.animation, cryo_plant.animations = nil, nil, nil, nil
cryo_plant.picture = {filename = "__core__/graphics/empty.png", size = 1}

-- A beam tube on tunnel is buried (scripts/detector/tunnel_tubes.lua): it becomes this, drawn
-- on the ground as a ridge of crushed stone over the tunnel (art/parts/tunnel_tube.py), which
-- the player walks over. Its three pictures are the strip east-west, north-south, and a mound
-- alone, chosen by script. Mining it gives back the beam tube.
local tunnel_tube = {
  type = "simple-entity-with-owner",
  name = "gw-tunnel-tube",
  icons = data.raw.item["gw-beam-tube"].icons,
  flags = {"placeable-neutral", "player-creation", "get-by-unit-number", "not-rotatable"},
  minable = {mining_time = 0.2, result = "gw-beam-tube"},
  placeable_by = {item = "gw-beam-tube", count = 1},
  max_health = 400,
  collision_box = {{-0.4, -0.4}, {0.4, 0.4}},
  selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
  selection_priority = 45,
  -- Not the player or car layers: it is the ground over the tube, not a wall.
  collision_mask = {layers = {item = true, meltable = true, object = true, water_tile = true, is_lower_object = true}},
  render_layer = "decorative",
  random_variation_on_create = false,
  pictures = {},
  map_color = {0.45, 0.43, 0.38},
}
for _, name in ipairs({"east-west", "north-south", "alone"}) do
  table.insert(tunnel_tube.pictures, {filename = "__gwifo__/graphics/entity/tunnel-tube/" .. name .. ".png",
                                      size = name == "east-west" and {64, 120} or name == "north-south" and {120, 64} or 120,
                                      scale = 0.5, priority = "extra-high"})
end
-- The data recorder's model is in art/parts/data_recorder.py: just render-parts data_recorder.
local recorder = chamber("gw-data-recorder", 16, 1, require("prototypes.part_sprites.data_recorder"))

------------------------------------------------------------------------------
-- Prototype detector: 1x1 parts, a bench-top version of the above.
------------------------------------------------------------------------------
local bench = {}
do
  local t = copy_of("pipe", "pipe")
  t.name = "gw-prototype-beam-tube"
  t.icons = data.raw.item[t.name].icons
  t.icon = nil
  t.minable = {mining_time = 0.1, result = t.name}
  t.flags = t.flags or {}
  table.insert(t.flags, "get-by-unit-number")
  t.fluid_box.max_pipeline_extent = 100000
  for _, c in pairs(t.fluid_box.pipe_connections) do c.connection_category = t.name end
  t.fluid_box.pipe_covers = nil
  for key, d in pairs(bench_data["beam-tube"]) do t.pictures[key] = rendered(d) end
  t.pictures.straight_vertical_window = t.pictures.straight_vertical
  t.pictures.straight_horizontal_window = t.pictures.straight_horizontal
  t.pictures.horizontal_window_background = empty
  t.pictures.vertical_window_background = empty
  bench[#bench + 1] = t

  -- 12 slots: room for everything its window has a slot for (scripts/gui/slots.lua).
  bench[#bench + 1] = chamber("gw-prototype-vertex-chamber", 12, 1, bench_data["vertex-chamber"])
  bench[#bench + 1] = chamber("gw-prototype-end-chamber", 6, 1, bench_data["end-chamber"])
  bench[#bench + 1] = chamber("gw-prototype-data-box", 8, 1, bench_data["data-box"])

  -- Electric parts, 1x1. An argon-ion laser turns a fraction of a percent of its input
  -- into light, so 0.5 W needs tens of kilowatts; the script lowers its draw once the
  -- Nd:YAG laser (1.17) is researched (scripts/detector/fittings.lua).
  local function small(name, usage)
    local e = consumer(name, usage)
    e.collision_box = {{-0.35, -0.35}, {0.35, 0.35}}
    e.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
    e.max_health = 100
    table.insert(e.flags, "get-by-unit-number")
    e.picture = rendered(bench_data[(name:gsub("^gw%-prototype%-", ""))])
    bench[#bench + 1] = e
    return e
  end
  small("gw-prototype-laser", "60kW").light = {intensity = 0.4, size = 3, color = {0.3, 1, 0.4}}
  small("gw-prototype-turbo-pump", "2kW")
  small("gw-prototype-ion-pump", "1kW")
end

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

data:extend({tube, laser, laser_bay, vertex, end_station, cryo_vertex, cryo_end, cryo_plant, tunnel_tube, recorder})
data:extend(pumps)
data:extend(bench)
data:extend(lamps)
data:extend(laser_art)
