-- What the mod's windows draw with (scripts/gui/facility.lua): the laser beam between the
-- slots of a chamber, and the wire its test mass hangs on. Each is a white square, tinted,
-- which the image style stretches to whatever size the script asks for.
local function bar(name, tint)
  return {type = "sprite", name = name, filename = "__core__/graphics/white-square.png", size = 10, tint = tint,
          flags = {"gui-icon"}}
end

data:extend({
  bar("gw-gui-beam", {1, 0.25, 0.2}),
  bar("gw-gui-squeezed-beam", {0.45, 0.6, 1}),
  bar("gw-gui-wire", {0.55, 0.55, 0.55}),
})

-- The survey's colours, for its legend (scripts/survey.lua).
for i, band in ipairs(require("shared.survey_bands")) do data:extend({bar("gw-gui-survey-" .. i, band.colour)}) end

data.raw["gui-style"].default.gw_stretched_image = {type = "image_style", stretch_image_to_widget_size = true}
