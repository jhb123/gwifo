-- Tech tree. The first tech is paid in ordinary science; every later one also
-- needs strain data, which only detections produce. Each data tech improves
-- the interferometer (a "nothing" effect read by control.lua) and also gives a
-- factory-wide reward.

local RG = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}
local function with_data(n)
  return {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"gw-strain-data", n or 1}}
end

local function tech(t)
  t.type = "technology"
  t.icon_size = t.icon_size or 256
  t.unit.time = t.unit.time or 30
  return t
end

local function note(key, value)
  local desc = {"gw-effect." .. key}
  if value ~= nil then desc[2] = tostring(value) end
  return {type = "nothing", effect_description = desc}
end

local unlocks = {
  note("design"),
}
for _, r in pairs({"gw-beam-tube", "gw-vacuum-pump", "gw-laser", "gw-vertex-chamber",
                   "gw-end-station", "gw-data-recorder", "gw-seismic-isolation-stack",
                   "gw-beam-splitter", "gw-test-mass", "gw-photodetector"}) do
  table.insert(unlocks, {type = "unlock-recipe", recipe = r})
end

data:extend({
  tech{
    name = "gw-interferometry",
    icon = "__base__/graphics/technology/laser.png",
    prerequisites = {"logistic-science-pack", "steel-processing", "engine"},
    effects = unlocks,
    unit = {count = 75, ingredients = RG, time = 15},
  },

  -- Section 4 of the paper: multipass (Herriott) delay lines in each arm.
  -- Shot-noise displacement falls as 1/b, so passes only beat laser noise.
  tech{
    name = "gw-delay-lines-1",
    icon = "__base__/graphics/technology/lamp.png",
    prerequisites = {"gw-interferometry"},
    effects = {note("passes", 4), {type = "laboratory-speed", modifier = 0.1}},
    unit = {count = 30, ingredients = with_data()},
    upgrade = true,
  },
  tech{
    name = "gw-delay-lines-2",
    icon = "__base__/graphics/technology/lamp.png",
    prerequisites = {"gw-delay-lines-1"},
    effects = {note("passes", 16), {type = "laboratory-speed", modifier = 0.15}},
    unit = {count = 80, ingredients = with_data()},
    upgrade = true,
  },
  tech{
    name = "gw-delay-lines-3",
    icon = "__base__/graphics/technology/lamp.png",
    prerequisites = {"gw-delay-lines-2"},
    effects = {note("passes", 64), {type = "laboratory-speed", modifier = 0.2}},
    unit = {count = 200, ingredients = with_data()},
    upgrade = true,
  },

  -- Section 5.5: several suspensions in series; isolation factors multiply.
  tech{
    name = "gw-seismic-isolation-1",
    icon = "__base__/graphics/technology/mining-productivity.png",
    prerequisites = {"gw-interferometry"},
    effects = {note("stages", 2), {type = "mining-drill-productivity-bonus", modifier = 0.1}},
    unit = {count = 40, ingredients = with_data()},
    upgrade = true,
  },
  tech{
    name = "gw-seismic-isolation-2",
    icon = "__base__/graphics/technology/mining-productivity.png",
    prerequisites = {"gw-seismic-isolation-1"},
    effects = {note("stages", 3), {type = "mining-drill-productivity-bonus", modifier = 0.15}},
    unit = {count = 120, ingredients = with_data()},
    upgrade = true,
  },

  -- Section 5.6: residual gas. Better pumps and bakeout lower the ultimate pressure.
  tech{
    name = "gw-ultra-high-vacuum",
    icon = "__base__/graphics/technology/fluid-handling.png",
    prerequisites = {"gw-interferometry"},
    effects = {note("vacuum"), {type = "laboratory-productivity", modifier = 0.1}},
    unit = {count = 60, ingredients = with_data()},
  },

  -- Section 5.1: shot noise falls as 1/sqrt(P).
  tech{
    name = "gw-high-power-laser",
    icon = "__base__/graphics/technology/laser-turret.png",
    prerequisites = {"gw-delay-lines-1"},
    effects = {note("laser"), {type = "character-mining-speed", modifier = 0.5}},
    unit = {count = 60, ingredients = with_data()},
  },

  -- Section 6: coherent search for the Crab pulsar (NP 0532) at 60.4 Hz.
  tech{
    name = "gw-pulsar-search",
    icon = "__base__/graphics/technology/radar.png",
    prerequisites = {"gw-delay-lines-3", "gw-seismic-isolation-2", "gw-ultra-high-vacuum"},
    effects = {
      note("pulsar"),
      {type = "laboratory-productivity", modifier = 0.2},
      {type = "mining-drill-productivity-bonus", modifier = 0.2},
    },
    unit = {count = 300, ingredients = with_data(2)},
  },
})
