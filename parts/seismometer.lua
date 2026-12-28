--[[
gw-seismometer, shown in the game as the geophone: unlocked by 1.2 The Weiss report
(tech/era1/weiss_report.lua). The name stays gw-seismometer, which saves use.
A sensor that measures the ground's motion. The seismic survey (scripts/survey.lua) shows only the
ground within its radius, and 2.33 Newtonian noise subtraction takes the ground's changing gravity
out of the data with four round each test mass (scripts/detector/fittings.lua).
Fields and hooks: parts/README.md. Name and description: locale/en/parts.cfg.
]]

return {
  name = "gw-seismometer",
  kind = "building",  -- building, machine, component or item (parts/README.md)
  size = 1,
  radius = 64,        -- tiles it hears round it, for the survey
  recipe = {ingredients = {{"steel-plate", 2}, {"electronic-circuit", 5}}, time = 2},
  -- Modelled in art/parts/seismometer.py: just render-parts seismometer.
  graphics = "graphics/parts/seismometer/",
}
