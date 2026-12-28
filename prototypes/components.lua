-- Names the category of each component in its tooltip (shared/components.lua).

for key, items in pairs(require("shared.components")) do
  for _, name in ipairs(items) do
    data.raw.item[name].custom_tooltip_fields = {
      {name = {"gw.component-category"}, value = {"gw-category." .. key}, order = 0},
    }
  end
end
