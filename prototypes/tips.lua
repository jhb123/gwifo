--[[
Tips and Tricks entries that a technology unlocks when it is researched: the
technologies with `tip = true` (tech/README.md). Each entry shows the technology's
Factoriopedia text, so the two never disagree. The first, General relativity, heads
the mod's category, and the rest sit under it in research order.
]]

local T = require("shared.techtree")

local items = {{type = "tips-and-tricks-item-category", name = "gwifo", order = "z-[gwifo]"}}
local first = true
for i, t in ipairs(T.techs) do
  if t.tip then
    assert(t.factoriopedia, t.name .. ": a tip shows the Factoriopedia text, so it needs `factoriopedia = true`")
    local key = t.locale_key or t.name
    items[#items + 1] = {
      type = "tips-and-tricks-item",
      name = t.name,
      localised_name = {"technology-name." .. key},
      localised_description = {"gw-factoriopedia." .. key},
      category = "gwifo",
      -- The technology's own icon (art/icons/icons.py), or the base-game one it borrows.
      icons = {{icon = t.icon and ("__base__/graphics/technology/" .. t.icon .. ".png")
                  or ("__gwifo__/graphics/technology/" .. t.name:gsub("^gw%-", "") .. ".png"), icon_size = 256}},
      order = string.format("%03d", i),
      is_title = first,
      indent = first and 0 or 1,
      trigger = {type = "research", technology = t.name},
      image = t.tip_image and ("__gwifo__/" .. t.tip_image) or nil,
    }
    first = false
  end
end
data:extend(items)
