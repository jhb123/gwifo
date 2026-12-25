--[[
Parts that technologies unlock beyond the detector's own: one file each under parts/, listed
in parts/index.lua (parts/README.md describes the fields). Shared by the data stage, which
makes their prototypes (prototypes/parts.lua), and the control stage, which runs their hooks
(scripts/parts_runtime.lua) and lays them out in /gw-gallery.
]]

local P = {list = {}, by_name = {}}

for _, module in ipairs(require("parts.index")) do
  local part = require(module)
  part.module = module
  part.todo = part.todo or {}
  part.done = part.done or {}
  P.list[#P.list + 1] = part
  P.by_name[part.name] = part
end

-- Whether a part is placed in the world, and so has an entity.
function P.is_placed(part)
  return part.kind == "building" or part.kind == "machine" or part.kind == "tube" or part.kind == "powered"
end

return P
