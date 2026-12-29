-- The geophone comes with the Weiss report (1.2) instead of Newtonian noise subtraction (2.33), as
-- the seismic survey now needs geophones. Forces past 1.2 get its recipe.
for _, force in pairs(game.forces) do
  local tech = force.technologies["gw-interferometry"]
  if tech and tech.researched then force.reset_technology_effects() end
end
