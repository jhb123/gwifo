-- Delay lines (1.12) used to need no mirror in the main chamber, and now need two. Prototypes
-- whose force had researched them, and that have no arm cavities, get the mirrors they were
-- taken to have, so that they keep their sensitivity.
for _, force in pairs(game.forces) do
  local tech = force.technologies["gw-delay-lines-1"]
  if tech and tech.researched then
    force.reset_technology_effects()   -- unlocks the mirror's recipe
    for _, surface in pairs(game.surfaces) do
      for _, chamber in pairs(surface.find_entities_filtered{name = "gw-prototype-vertex-chamber", force = force}) do
        if chamber.get_item_count("gw-input-test-mass") < 2 then
          chamber.insert{name = "gw-delay-line-mirror", count = 2}
        end
      end
    end
  end
end
