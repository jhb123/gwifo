-- The pre-stabilised laser (2.23) used to give 125 W in one technology, and is now three
-- levels of 10, 35 and 125 W. Forces that had researched it keep their full power.
for _, force in pairs(game.forces) do
  local techs = force.technologies
  if techs["gw-prestabilised-laser"] and techs["gw-prestabilised-laser"].researched then
    for _, name in ipairs({"gw-prestabilised-laser-2", "gw-prestabilised-laser-3"}) do
      if techs[name] then techs[name].researched = true end
    end
    force.reset_technology_effects()
  end
end
