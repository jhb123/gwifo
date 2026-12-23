-- The tree used to open with the kilometre detector, which gw-interferometry unlocked.
-- Forces that had researched it keep those parts: they get the prototype era's entry
-- technologies and the gate to the kilometre detectors.
for _, force in pairs(game.forces) do
  local techs = force.technologies
  if techs["gw-interferometry"].researched then
    for _, name in ipairs({"gw-interferometric-detection", "gw-argon-laser", "gw-fringe-lock",
                           "gw-pendulum-suspension", "gw-seismic-isolation-1", "gw-observatory-proposals"}) do
      techs[name].researched = true
    end
  end
  force.reset_technology_effects()
end
