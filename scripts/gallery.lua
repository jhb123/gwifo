--[[
The art gallery: /gw-gallery lays out every entity that has its own Blender art, in
each orientation it can take, on a paved and powered patch of ground beside the
player, so that the art can be judged in the game.

  Row 1  the vertex chamber, the end station, the Mephisto laser, and the era 3 laser
         (which has no entity yet, so it is drawn as a sprite)
  Row 2  beam tubes: straight runs with the arm lamps lit green, red and off, and a
         single tube; and the prototype's parts, with straight runs of its tube
  Row 3+ each pump chamber facing north, south, east and west, in line with tubes
  Last   every part with art of its own (parts/, `graphics`), such as the Weber bar, so
         that a part joins the gallery as soon as its art is in

The gallery's entities are built without raising built events, so the detector,
vacuum and environment scripts ignore them.
/gw-gallery clear removes the gallery. Daylight is left alone: /gw-gallery night holds
the surface at midnight to show the glows, and /gw-gallery day lets time run again.
]]

local Parts = require("shared.parts")
local TunnelTubes = require("scripts.detector.tunnel_tubes")
local LampArt = require("scripts.detector.lamp_art")

local G = {}

local LAMP_COLOURS = LampArt.COLOURS
local PUMPS = {"gw-pump-turbo", "gw-pump-ion", "gw-pump-cryo", "gw-pump-tsp", "gw-pump-neg"}

-- The layout, in tiles from the gallery's top-left corner. Content sits in two blocks,
-- x 0 to 13 and x 16 to 29, so that substations in the gutters at x -2, 14 and 30
-- power all of it without standing on anything.
local WIDTH, HEIGHT = 30, 69
local GUTTERS = {-2, 14, 30}
local SUBSTATION_ROWS = {0, 16, 32, 48, 60, 68}
local PARTS_ROW = 62

local function is_gallery(entity)
  return storage.gallery and storage.gallery.units and storage.gallery.units[entity.unit_number] or false
end
G.is_gallery = is_gallery

function G.clear()
  local g = storage.gallery
  if not g then return 0 end
  local n = 0
  for _, e in pairs(g.entities or {}) do
    if e.valid then
      e.destroy()
      n = n + 1
    end
  end
  for _, o in pairs(g.renders or {}) do
    if o.valid then o.destroy() end
  end
  storage.gallery = nil
  return n
end

-- Build the gallery with its top-left corner at origin. Returns nil and the blocking
-- entity if the player has built anything in the way.
function G.build(surface, origin, force)
  G.clear()
  local ox, oy = math.floor(origin.x), math.floor(origin.y)
  local area = {{ox - 6, oy - 3}, {ox + WIDTH + 3, oy + HEIGHT + 1}}
  for x = math.floor(area[1][1] / 32), math.floor(area[2][1] / 32) do
    for y = math.floor(area[1][2] / 32), math.floor(area[2][2] / 32) do
      if not surface.is_chunk_generated({x, y}) then
        surface.request_to_generate_chunks({x * 32 + 16, y * 32 + 16}, 0)
      end
    end
  end
  surface.force_generate_chunk_requests()
  for _, e in pairs(surface.find_entities_filtered{area = area, force = force}) do
    if e.type ~= "character" then return nil, e end
  end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    e.destroy()
  end
  local tiles = {}
  for x = area[1][1], area[2][1] do
    for y = area[1][2], area[2][2] do
      tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}}
    end
  end
  surface.set_tiles(tiles)

  local g = {entities = {}, units = {}, renders = {}, failed = {}, names = {}}
  storage.gallery = g

  -- Place an entity w by h tiles (as built, after rotation) with its top-left tile at
  -- (tx, ty) from the origin.
  local function place(name, tx, ty, w, h, direction)
    local e = surface.create_entity{name = name, position = {ox + tx + w / 2, oy + ty + h / 2}, force = force,
                                    direction = direction, create_build_effect_smoke = false}
    if e then
      table.insert(g.entities, e)
      g.names[name] = true
      if e.unit_number then g.units[e.unit_number] = true end
    else
      table.insert(g.failed, name .. " at " .. tx .. "," .. ty)
    end
    return e
  end
  local function label(text, x, y, scale)
    table.insert(g.renders, rendering.draw_text{text = text, surface = surface, target = {ox + x, oy + y},
                                               color = {1, 1, 1}, scale = scale or 1.2, alignment = "center"})
  end
  local function sprite(name, x, y)
    table.insert(g.renders, rendering.draw_sprite{sprite = name, surface = surface, target = {ox + x, oy + y},
                                                 render_layer = "object"})
  end
  local function lamp(tube, colour)
    local lit = colour ~= "off"
    local at, light_at = LampArt.targets(tube, colour)
    table.insert(g.renders, rendering.draw_sprite{sprite = "gw-arm-lamp-" .. colour, target = at,
                                                 surface = surface, render_layer = "higher-object-under"})
    if lit then
      table.insert(g.renders, rendering.draw_light{sprite = "utility/light_small",
        target = light_at, surface = surface, color = LAMP_COLOURS[colour],
        intensity = 0.9, scale = 0.7, minimum_darkness = 0.2})
    end
  end
  local function tube(tx, ty) return place("gw-beam-tube", tx, ty, 1, 1) end

  -- Power: an infinite source and a grid of substations in the gutters.
  place("electric-energy-interface", -5, 0, 2, 2)
  local grid = {}
  for c, gx in ipairs(GUTTERS) do
    grid[c] = {}
    for r, gy in ipairs(SUBSTATION_ROWS) do
      grid[c][r] = place("substation", gx, gy, 2, 2)
    end
  end
  local function wire(a, b)
    if a and b then
      a.get_wire_connector(defines.wire_connector_id.pole_copper, true)
        .connect_to(b.get_wire_connector(defines.wire_connector_id.pole_copper, true), false)
    end
  end
  for c = 1, #GUTTERS do
    for r = 1, #SUBSTATION_ROWS do
      if r > 1 then wire(grid[c][r - 1], grid[c][r]) end
      if c > 1 then wire(grid[c - 1][r], grid[c][r]) end
    end
  end

  -- Row 1: chambers and lasers.
  place("gw-vertex-chamber", 0, 0, 5, 5)
  label("vertex chamber", 2.5, 5.6)
  place("gw-end-station", 7, 0, 5, 5)
  label("end station", 9.5, 5.6)
  place("gw-data-recorder", 15, 3, 1, 1)
  label("data recorder", 15.5, 5.6, 0.9)
  place("gw-laser", 19, 3, 2, 2)
  label("Nd:YAG, Mephisto (gw-laser)", 20, 5.6, 0.9)
  sprite("gw-laser-art-amplified", 25.5, 3.5)
  label("high-power laser (era 3, sprite)", 25.5, 5.6, 0.9)

  -- Row 2: beam tubes, a straight run each way with lamps and a single tube. Players
  -- cannot build corners or T-junctions, so the gallery shows none.
  local colours = {"green", "red", "off"}
  for i = 0, 5 do
    local t = tube(i, 11)
    if i % 2 == 1 then lamp(t, colours[(i + 1) / 2]) end
  end
  label("straight, lamps green, red, off", 3, 13.2, 0.9)
  for i = 0, 5 do
    local t = tube(8, 9 + i)
    if i % 2 == 1 then lamp(t, colours[(i + 1) / 2]) end
  end
  tube(11, 11)
  label("single", 11.5, 13.2, 0.9)

  -- The prototype's parts, all 1x1, and its tube in a straight run each way.
  label("prototype", 22.5, 7.6, 1.2)
  local parts = {{"gw-prototype-vertex-chamber", "vertex"}, {"gw-prototype-end-chamber", "end"},
                 {"gw-prototype-data-box", "data box"}, {"gw-prototype-laser", "laser"},
                 {"gw-prototype-turbo-pump", "turbo"}, {"gw-prototype-ion-pump", "ion"}}
  for i, part in ipairs(parts) do
    local x = 16 + 2 * (i - 1)
    place(part[1], x, 9, 1, 1)
    label(part[2], x + 0.5, 10.3 + (i % 2) * 0.5, 0.7)
  end
  for x = 16, 21 do place("gw-prototype-beam-tube", x, 14, 1, 1) end
  label("tube", 18.5, 15.2, 0.8)
  for y = 12, 15 do place("gw-prototype-beam-tube", 26, y, 1, 1) end

  -- Rows 3 to 7: each pump chamber in line with tubes, facing each way.
  local N, E, S, W = defines.direction.north, defines.direction.east, defines.direction.south,
    defines.direction.west
  for i, name in ipairs(PUMPS) do
    local y = 18 + 7 * (i - 1)
    for k, spec in ipairs({{N, 0}, {S, 4}}) do
      local x = spec[2]
      place(name, x, y + 2, 3, 2, spec[1])
      for _, ty in pairs({y, y + 1, y + 4, y + 5}) do tube(x + 1, ty) end
      label(k == 1 and "north" or "south", x + 1.5, y + 6.3, 0.8)
    end
    for k, spec in ipairs({{E, 8}, {W, 16}}) do
      local x = spec[2]
      place(name, x + 2, y + 1, 2, 3, spec[1])
      for _, tx in pairs({x, x + 1, x + 4, x + 5}) do tube(tx, y + 2) end
      label(k == 1 and "east" or "west", x + 3, y + 4.3, 0.8)
    end
    label(name, 26, y + 2.5, 1.2)
  end

  -- Row 8: the KAGRA-type detector's own: the cryogenic stations, and on a patch of tunnel the
  -- buried tubes, a straight run each way with lamps and one alone (scripts/detector/tunnel_tubes.lua).
  place("gw-cryogenic-vertex-chamber", 0, 54, 5, 5)
  label("cryogenic vertex chamber", 2.5, 59.6, 0.9)
  place("gw-cryogenic-end-station", 7, 54, 5, 5)
  label("cryogenic end station", 9.5, 59.6, 0.9)
  local rock = {}
  for x = 13, 27 do
    for y = 53, 60 do rock[#rock + 1] = {name = "gw-tunnel", position = {ox + x, oy + y}} end
  end
  surface.set_tiles(rock)
  local function buried(tx, ty) return place("gw-tunnel-tube", tx, ty, 1, 1) end
  for i = 0, 5 do
    local t = buried(14 + i, 55)
    if t and i % 2 == 1 then lamp(t, colours[(i + 1) / 2]) end
  end
  for i = 0, 5 do buried(24, 54 + i) end
  buried(15, 58)
  -- A buried turbo pump in line with the east-west run, and a drainage pump's grate.
  place("gw-pump-turbo-buried", 20, 54, 2, 3, defines.direction.east)
  place("gw-drainage-pump", 18, 58, 1, 1)
  for _, e in pairs(g.entities) do
    if e.valid and e.name == "gw-tunnel-tube" then TunnelTubes.refresh(e) end
  end
  label("buried tubes and pumps on tunnel", 19, 59.8, 0.9)

  -- Last row: the parts with art of their own, in the order of parts/index.lua.
  local x = 0
  for _, part in ipairs(Parts.list) do
    if part.graphics and Parts.is_placed(part) then
      local size = part.size or 1
      place(part.name, x, PARTS_ROW, size, size)
      label({"", prototypes.item[part.name].localised_name}, x + size / 2, PARTS_ROW + size + 0.6)
      x = x + size + 2
    end
  end
  -- What stands below ground has its picture drawn on the ground (scripts/detector/tunnel_tubes.lua).
  for _, e in pairs(g.entities) do TunnelTubes.decorate(e) end
  return g
end

-- Hold the surface at midnight, or let time run again.
function G.set_night(surface, night)
  if night then
    surface.daytime = 0.5
    surface.freeze_daytime = true
  else
    surface.freeze_daytime = false
  end
end

return G
