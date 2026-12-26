--[[
Where the status lamps of scripts/detector/lamps.lua are drawn, shared with the gallery
(scripts/gallery.lua). It requires nothing of the detector, so that both may require it.
]]

local A = {}

A.OFFSETS = prototypes.mod_data["gw-lamp-offsets"].data
A.COLOURS = {green = {0.2, 1, 0.3}, red = {1, 0.15, 0.1}}

-- Where a lamp and its light go on a tube. The lamp's sprite stands on top of a beam tube; on
-- a buried tube (scripts/detector/tunnel_tubes.lua) it stands on the ground instead, as far
-- down as the light's offset is up.
function A.targets(tube, colour)
  local off = A.OFFSETS[colour] or A.OFFSETS.green
  if tube.type == "simple-entity-with-owner" then
    return {entity = tube, offset = {0, -off[2]}}, {entity = tube, offset = {off[1], 0}}
  end
  return tube, {entity = tube, offset = off}
end

return A
