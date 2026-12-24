-- 0.3.0 gives the tree a prologue (era 0, from general relativity to Weber's bars) before
-- the prototypes, adds technologies between the old ones, and moves the kilometre detector's
-- parts from the LIGO and Virgo proposals to the kilometre beam tube (2.1) and initial LIGO
-- (2.2). A force keeps what it had:
--   - a force that had started the tree gets the prologue and interferometric detection;
--   - a force that had the proposals gets 2.1 and 2.2, so it keeps the kilometre parts;
--   - every technology it had researched gets the new technologies before it, so that the
--     tree has no gaps. The old Advanced LIGO milestone and pulsar search are gone, and
--     Factorio forgets their state before this runs; their place is taken by Advanced LIGO
--     (2.29), which any A+ technology now needs, and initial LIGO (2.2), which gives the
--     pulsar search.
-- Reveals follow in on_configuration_changed (scripts/tech_runtime.lua).
local function research_with_prerequisites(tech)
  if not tech then return end
  for _, pre in pairs(tech.prerequisites) do
    if pre.name:find("^gw%-") and not pre.researched then research_with_prerequisites(pre) end
  end
  tech.researched = true
end

for _, force in pairs(game.forces) do
  local techs = force.technologies
  local started = false
  for name, tech in pairs(techs) do
    if name:find("^gw%-") and tech.researched then started = true end
  end
  if started then
    if techs["gw-observatory-proposals"].researched then
      research_with_prerequisites(techs["gw-kilometre-beam-tube"])
      research_with_prerequisites(techs["gw-initial-ligo"])
    end
    research_with_prerequisites(techs["gw-interferometric-detection"])
    local researched = {}
    for name, tech in pairs(techs) do
      if name:find("^gw%-") and tech.researched then researched[#researched + 1] = tech end
    end
    for _, tech in ipairs(researched) do research_with_prerequisites(tech) end
  end
  force.reset_technology_effects()
end
